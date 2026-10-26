defmodule JutsuWeb.GitHTTPController do
  @moduledoc """
  Git HTTP Smart Protocol controller using git-http-backend.
  Proxies all Git HTTP requests to git-http-backend.
  Authentication and authorization are handled before invoking git-http-backend.
  """
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.Repository
  alias Jutsu.Git.Storage

  require Logger

  @doc """
  Main handler for all Git HTTP requests.
  Routes requests to git-http-backend after authentication and authorization.
  """
  def handle(conn, %{"owner" => owner, "repo_path" => repo_path, "path" => path_info}) do
    with :ok <- validate_segments(owner, repo_path),
         :ok <- validate_path_info(path_info),
         url <- normalize_url(owner, repo_path),
         {:ok, repository} <- fetch_repo(url),
         :ok <- authorize_request(conn, repository) do
      operation = determine_operation(conn)
      serve_git_http_backend(conn, repository, path_info, operation)
    else
      {:error, :unauthorized} ->
        conn
        |> put_resp_header("www-authenticate", "Basic realm=\"jutsu\"")
        |> send_resp(401, "Unauthorized")

      {:error, :forbidden} ->
        send_resp(conn, 403, "Forbidden")

      {:error, :bad_request} ->
        send_resp(conn, 400, "Bad Request")

      {:error, :not_found} ->
        send_resp(conn, 404, "Not Found")
    end
  end

  defp serve_git_http_backend(conn, repository, path_info, operation) do
    # For push operations, check repo size before accepting data
    if operation == :push do
      case check_repo_size(repository) do
        :ok -> do_serve_git_http_backend(conn, repository, path_info, operation)
        {:error, message} -> send_resp(conn, 422, message)
      end
    else
      do_serve_git_http_backend(conn, repository, path_info, operation)
    end
  end

  defp do_serve_git_http_backend(conn, repository, path_info, operation) do
    case Storage.safe_repo_path(repository.url) do
      {:ok, path} -> Storage.ensure_export_ok(path)
      {:error, _} -> :ok
    end

    Logger.debug("Git HTTP: #{conn.method} #{Enum.join(path_info, "/")} for #{repository.url}")

    content_type = Plug.Conn.get_req_header(conn, "content-type") |> List.first("")
    content_length = Plug.Conn.get_req_header(conn, "content-length") |> List.first("unknown")
    transfer_encoding = Plug.Conn.get_req_header(conn, "transfer-encoding") |> List.first("none")

    Logger.debug(
      "Git HTTP request: content-type=#{content_type}, content-length=#{content_length}, " <>
        "transfer-encoding=#{transfer_encoding}, body_read=#{conn.body_params != %Plug.Conn.Unfetched{aspect: :body_params}}"
    )

    # Stream request body to a temp file to avoid buffering large pushes in memory
    temp_file =
      Path.join(System.tmp_dir!(), "jutsu-git-#{:erlang.unique_integer([:positive])}.tmp")

    {conn, body_size} =
      case conn.method do
        "POST" ->
          case stream_body_to_file(conn, temp_file) do
            {:ok, conn, size} ->
              Logger.debug("Git HTTP: streamed #{size} bytes of request body to #{temp_file}")
              {conn, size}

            {:error, reason} ->
              Logger.error("Failed to read request body: #{inspect(reason)}")
              File.rm(temp_file)
              throw({:body_error, conn})
          end

        _ ->
          File.write!(temp_file, "")
          {conn, 0}
      end

    # Build CGI environment variables (include content length for git-http-backend)
    cgi_env = build_cgi_env(conn, repository, path_info, body_size)

    idle_timeout = get_idle_timeout()
    max_deadline = System.monotonic_time(:millisecond) + get_max_timeout()

    git = System.find_executable("git") || "git"

    port =
      Port.open(
        {:spawn_executable, git},
        [
          :binary,
          :exit_status,
          :use_stdio,
          :stderr_to_stdout,
          {:args, ["http-backend"]},
          {:env, isolated_cgi_env(cgi_env)}
        ]
      )

    stream_request_body(port, temp_file, body_size)

    {response_conn, success} =
      case receive_cgi_response(port, idle_timeout, max_deadline) do
        {headers, response_body} when headers != [] ->
          status = extract_status(headers)
          {send_cgi_response(conn, headers, response_body), status >= 200 and status < 300}

        {[], response_body} ->
          Logger.warning("No CGI headers found, treating as raw output")

          Logger.debug(
            "Response body first 200 bytes: #{inspect(binary_part(response_body, 0, min(200, byte_size(response_body))))}"
          )

          result =
            conn
            |> put_resp_header("content-type", "text/plain")
            |> send_resp(500, response_body)

          {result, false}

        {:error, reason} ->
          Logger.error("Git HTTP backend error: #{inspect(reason)}")
          {send_resp(conn, 500, "Internal Server Error"), false}
      end

    # Enqueue background sync after successful push.
    # Only sync when actual pack data was received (body_size > 100).
    # The Git HTTP stateless protocol sends two POSTs for push:
    # 1. A tiny negotiation packet (~4 bytes) — no data to sync yet
    # 2. The actual pack data (can be GBs) — this is when refs are updated
    if operation == :push and body_size > 100 do
      if success do
        pusher = conn.assigns[:current_user]

        %{repository_id: repository.id, pusher_id: pusher && pusher.id}
        |> Jutsu.Git.RepoSyncWorker.new()
        |> Oban.insert()
      else
        Jutsu.Git.Storage.clean_tmp_packs(repository.url)
      end
    end

    File.rm(temp_file)

    response_conn
  catch
    {:body_error, conn} -> send_resp(conn, 400, "Failed to read request body")
  end

  defp stream_body_to_file(conn, file_path) do
    case File.open(file_path, [:write, :binary]) do
      {:ok, file} ->
        result = do_stream_body(conn, file, 0)
        File.close(file)
        result

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp do_stream_body(conn, file, size) do
    case Plug.Conn.read_body(conn,
           length: 8_000_000,
           read_length: 1_000_000,
           read_timeout: get_idle_timeout()
         ) do
      {:ok, data, conn} ->
        IO.binwrite(file, data)
        {:ok, conn, size + byte_size(data)}

      {:more, data, conn} ->
        IO.binwrite(file, data)
        do_stream_body(conn, file, size + byte_size(data))

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp check_repo_size(repository) do
    max_size = get_max_repo_size()

    case Storage.repo_disk_size(repository.url) do
      {:ok, current_size} when current_size >= max_size ->
        max_gb = Float.round(max_size / (1024 * 1024 * 1024), 1)
        current_gb = Float.round(current_size / (1024 * 1024 * 1024), 2)

        {:error,
         "Repository size limit exceeded. " <>
           "Maximum allowed: #{max_gb} GB, current size: #{current_gb} GB. " <>
           "Please reduce the repository size before pushing."}

      {:ok, _} ->
        :ok

      {:error, reason} ->
        Logger.warning("Could not check repo size: #{inspect(reason)}")
        :ok
    end
  end

  defp extract_status(headers) do
    case List.keyfind(headers, "Status", 0) do
      {"Status", status_line} ->
        [code | _] = String.split(status_line, " ")
        String.to_integer(code)

      nil ->
        200
    end
  end

  defp build_cgi_env(conn, repository, path_info, body_size) do
    # Git-specific variables
    git_project_root = Storage.repos_root()
    repo_relative_path = repository.url <> ".git"

    # PATH_INFO for git-http-backend: /<repo-path>/<git-command>
    # e.g., /bob/hello-world.git/info/refs
    path_info_str = "/" <> repo_relative_path <> "/" <> Enum.join(path_info, "/")

    # Core CGI variables
    query_string = conn.query_string || ""
    content_type = get_req_header_value(conn, "content-type") || ""

    # Git protocol support (v2)
    git_protocol = get_req_header_value(conn, "git-protocol") || ""

    # Remote user for audit trail
    remote_user =
      case conn.assigns[:current_user] do
        %{username: username} -> username
        _ -> "anonymous"
      end

    # Remote address
    remote_addr =
      case conn.remote_ip do
        {a, b, c, d} -> "#{a}.#{b}.#{c}.#{d}"
        _ -> "0.0.0.0"
      end

    # Build environment as charlist key-value pairs for Port
    env = [
      {~c"REQUEST_METHOD", String.to_charlist(conn.method)},
      {~c"PATH_INFO", String.to_charlist(path_info_str)},
      {~c"QUERY_STRING", String.to_charlist(query_string)},
      {~c"CONTENT_TYPE", String.to_charlist(content_type)},
      {~c"GIT_PROJECT_ROOT", String.to_charlist(git_project_root)},
      {~c"PATH", String.to_charlist(System.get_env("PATH", "/usr/bin:/bin"))},
      {~c"HOME", String.to_charlist(System.tmp_dir!())},
      {~c"REMOTE_USER", String.to_charlist(remote_user)},
      {~c"REMOTE_ADDR", String.to_charlist(remote_addr)},
      {~c"PATH_TRANSLATED", String.to_charlist(Path.join(git_project_root, repo_relative_path))},
      {~c"CONTENT_LENGTH", String.to_charlist(Integer.to_string(body_size))}
    ]

    # Add Git protocol if present
    env =
      if git_protocol != "" do
        [{~c"GIT_PROTOCOL", String.to_charlist(git_protocol)} | env]
      else
        env
      end

    # Add HTTP_GIT_PROTOCOL (standard CGI header mapping)
    env =
      if git_protocol != "" do
        [{~c"HTTP_GIT_PROTOCOL", String.to_charlist(git_protocol)} | env]
      else
        env
      end

    env
  end

  defp stream_request_body(_port, _temp_file, size) when size <= 0, do: :ok

  defp stream_request_body(port, temp_file, _size) do
    parent = self()

    spawn(fn ->
      try do
        temp_file
        |> File.stream!(65_536)
        |> Enum.each(fn chunk ->
          true = Port.command(port, chunk)
        end)

        send(parent, {port, :stdin_done})
      catch
        kind, reason ->
          send(parent, {port, {:stdin_error, kind, reason}})
      end
    end)
  end

  defp isolated_cgi_env(cgi_env) do
    keep =
      cgi_env
      |> Enum.map(fn {key, _} -> List.to_string(key) end)
      |> MapSet.new()

    unset =
      for {key, _} <- System.get_env(),
          not MapSet.member?(keep, key),
          do: {String.to_charlist(key), false}

    unset ++ cgi_env
  end

  defp receive_cgi_response(port, idle_timeout, max_deadline) do
    idle_deadline = start_deadline(idle_timeout)
    receive_cgi_response(port, idle_timeout, max_deadline, [], <<>>, idle_deadline)
  end

  defp receive_cgi_response(port, idle_timeout, max_deadline, headers, body, idle_deadline) do
    now = System.monotonic_time(:millisecond)
    remaining = min(idle_deadline - now, max_deadline - now) |> max(0)

    receive do
      {^port, {:data, data}} ->
        new_idle_deadline = start_deadline(idle_timeout)

        case headers do
          [] ->
            combined = body <> data

            case :binary.split(combined, "\r\n\r\n") do
              [header_data, body_data] ->
                parsed_headers = parse_cgi_headers(header_data)
                Logger.debug("Parsed CGI headers: #{inspect(parsed_headers)}")

                receive_cgi_response(
                  port,
                  idle_timeout,
                  max_deadline,
                  parsed_headers,
                  body_data,
                  new_idle_deadline
                )

              [_partial] ->
                receive_cgi_response(
                  port,
                  idle_timeout,
                  max_deadline,
                  [],
                  combined,
                  new_idle_deadline
                )
            end

          _ ->
            receive_cgi_response(
              port,
              idle_timeout,
              max_deadline,
              headers,
              body <> data,
              new_idle_deadline
            )
        end

      {^port, :stdin_done} ->
        receive_cgi_response(port, idle_timeout, max_deadline, headers, body, idle_deadline)

      {^port, {:stdin_error, kind, reason}} ->
        Logger.error("Git HTTP backend stdin write failed: #{inspect({kind, reason})}")
        Port.close(port)
        {:error, :stdin_write_failed}

      {^port, {:exit_status, status}} ->
        Logger.debug(
          "Git HTTP backend exited with status #{status}, body size: #{byte_size(body)}"
        )

        final_headers = if headers == [], do: parse_cgi_headers(body), else: headers
        final_body = if headers == [], do: <<>>, else: body

        {final_headers, final_body}
    after
      remaining ->
        now = System.monotonic_time(:millisecond)
        reason = if now >= max_deadline, do: "maximum duration exceeded", else: "no data received"
        Logger.error("Git HTTP backend timeout: #{reason}")
        Port.close(port)
        {[{"Status", "500 Internal Server Error"}], "Git operation timed out (#{reason})"}
    end
  end

  defp start_deadline(idle_timeout) do
    System.monotonic_time(:millisecond) + idle_timeout
  end

  defp parse_cgi_headers(header_data) when is_binary(header_data) do
    header_data
    |> String.split("\r\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.map(fn line ->
      case String.split(line, ":", parts: 2) do
        [key, value] -> {String.trim(key), String.trim(value)}
        _ -> nil
      end
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp send_cgi_response(conn, headers, body) do
    # Extract status code
    status =
      case List.keyfind(headers, "Status", 0) do
        {"Status", status_line} ->
          [code | _] = String.split(status_line, " ")
          String.to_integer(code)

        nil ->
          200
      end

    # Set response headers
    conn =
      Enum.reduce(headers, conn, fn {key, value}, acc ->
        case String.downcase(key) do
          "status" -> acc
          "content-type" -> put_resp_header(acc, "content-type", value)
          "content-length" -> acc
          "cache-control" -> put_resp_header(acc, "cache-control", value)
          "expires" -> put_resp_header(acc, "expires", value)
          "pragma" -> put_resp_header(acc, "pragma", value)
          _ -> put_resp_header(acc, String.downcase(key), value)
        end
      end)

    send_resp(conn, status, body)
  end

  defp get_req_header_value(conn, header) do
    case Plug.Conn.get_req_header(conn, header) do
      [value | _] -> value
      _ -> nil
    end
  end

  defp authorize_request(conn, repository) do
    current_user = conn.assigns[:current_user]

    # Determine operation type from path
    operation = determine_operation(conn)

    Logger.debug(
      "Authorizing #{operation} for repo #{repository.url}, visibility: #{repository.visibility}, user: #{inspect(current_user)}"
    )

    case operation do
      :fetch ->
        # Allow fetch if:
        # 1. Public repo AND unauthenticated fetch is allowed, OR
        # 2. Authenticated user with read access
        cond do
          repository.visibility == :public and allow_unauthenticated_fetch?() ->
            Logger.debug("Allowing unauthenticated fetch for public repo")
            :ok

          current_user && can_read_repo?(current_user.id, repository.id) ->
            Logger.debug("Allowing authenticated user with read access")
            :ok

          true ->
            Logger.debug("Denying access: not public or no read permission")
            {:error, if(current_user, do: :forbidden, else: :unauthorized)}
        end

      :push ->
        # Require authentication and write access
        if current_user && can_write_repo?(current_user, repository) do
          :ok
        else
          {:error, if(current_user, do: :forbidden, else: :unauthorized)}
        end
    end
  end

  defp determine_operation(conn) do
    path = conn.path_info |> List.last() || ""
    service = conn.params["service"]

    if String.contains?(path, "receive-pack") or service == "git-receive-pack" do
      :push
    else
      :fetch
    end
  end

  defp normalize_url(owner, repo_path) do
    # Strip optional .git suffix
    repo =
      case String.ends_with?(repo_path, ".git") do
        true -> String.trim_trailing(repo_path, ".git")
        false -> repo_path
      end

    owner <> "/" <> repo
  end

  defp fetch_repo(url) do
    case Repos.get_repository_by_url(url) do
      %Repository{deletion_status: status} when is_binary(status) ->
        {:error, :not_found}

      %Repository{} = repository ->
        {:ok, repository}

      nil ->
        {:error, :not_found}
    end
  end

  defp validate_segments(owner, repo_path) do
    repo =
      if String.ends_with?(repo_path, ".git") do
        String.trim_trailing(repo_path, ".git")
      else
        repo_path
      end

    if Storage.valid_repo_name?(owner) and Storage.valid_repo_name?(repo) do
      :ok
    else
      {:error, :bad_request}
    end
  end

  defp validate_path_info(path_info) when is_list(path_info) and path_info != [] do
    if Enum.all?(path_info, &valid_path_segment?/1) do
      :ok
    else
      {:error, :bad_request}
    end
  end

  defp validate_path_info(_), do: {:error, :bad_request}

  defp valid_path_segment?(seg) when is_binary(seg) do
    seg != "" and seg != "." and seg != ".." and
      not String.contains?(seg, ["\0", "/", "\\"])
  end

  defp valid_path_segment?(_), do: false

  defp allow_unauthenticated_fetch? do
    jj = Application.get_env(:jutsu, :jj) || []
    jj[:allow_unauthenticated_fetch] == true
  end

  defp can_read_repo?(user_id, repo_id) do
    Jutsu.RBAC.user_has_any_repo_role?(user_id, repo_id) or
      Jutsu.RBAC.user_is_repo_collaborator?(user_id, repo_id)
  end

  defp can_write_repo?(user, repository) do
    Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) or
      user.id == repository.owner_user_id or
      Jutsu.RBAC.user_can_write_repo?(user.id, repository.id)
  end

  defp get_idle_timeout do
    jj_config = Application.get_env(:jutsu, :jj, [])
    Keyword.get(jj_config, :git_idle_timeout, 1_800_000)
  end

  defp get_max_timeout do
    jj_config = Application.get_env(:jutsu, :jj, [])
    Keyword.get(jj_config, :git_max_timeout, 21_600_000)
  end

  defp get_max_repo_size do
    jj_config = Application.get_env(:jutsu, :jj, [])
    Keyword.get(jj_config, :max_repo_size, 10_737_418_240)
  end
end
