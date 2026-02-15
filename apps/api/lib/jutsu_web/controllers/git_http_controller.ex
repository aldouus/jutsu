defmodule JutsuWeb.GitHTTPController do
  @moduledoc """
  Git HTTP Smart Protocol controller using git-http-backend.
  Proxies all Git HTTP requests to git-http-backend.
  Authentication and authorization are handled before invoking git-http-backend.
  """
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Git.Storage
  alias Jutsu.Git.Sync

  require Logger

  @doc """
  Main handler for all Git HTTP requests.
  Routes requests to git-http-backend after authentication and authorization.
  """
  def handle(conn, %{"owner" => owner, "repo_path" => repo_path, "path" => path_info}) do
    with :ok <- validate_segments(owner, repo_path),
         url <- normalize_url(owner, repo_path),
         repository <- get_repo_by_url!(url),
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
    end
  end

  defp serve_git_http_backend(conn, repository, path_info, operation) do
    _repo_path = Storage.repo_path(repository.url)

    # Read request body if present
    body =
      case conn.method do
        "POST" ->
          git_timeout = get_git_timeout()

          {:ok, body_data, _conn} =
            Plug.Conn.read_body(conn,
              length: 50_000_000,
              read_length: 1_000_000,
              read_timeout: git_timeout
            )

          body_data

        _ ->
          ""
      end

    # Build CGI environment variables
    cgi_env = build_cgi_env(conn, repository, path_info)

    Logger.debug("Git HTTP: #{conn.method} #{Enum.join(path_info, "/")} for #{repository.url}")

    # Create a temporary file for the request body to work around Port stdin limitations
    temp_file =
      Path.join(System.tmp_dir!(), "jutsu-git-#{:erlang.unique_integer([:positive])}.tmp")

    File.write!(temp_file, body)

    # Invoke git-http-backend with input redirection
    # We use a shell command to properly close stdin after sending data
    shell_cmd = "cat #{temp_file} | git http-backend"

    port =
      Port.open(
        {:spawn, shell_cmd},
        [
          :binary,
          :exit_status,
          {:env, cgi_env},
          :stderr_to_stdout
        ]
      )

    # Receive output from git-http-backend
    {response_conn, success} =
      case receive_cgi_response(port) do
        {headers, response_body} when headers != [] ->
          # Parse CGI headers and send response
          status = extract_status(headers)
          {send_cgi_response(conn, headers, response_body), status >= 200 and status < 300}

        {[], response_body} ->
          # No CGI headers found, git-http-backend might have written directly to stdout
          Logger.warning("No CGI headers found, treating as raw output")

          Logger.debug(
            "Response body first 200 bytes: #{inspect(binary_part(response_body, 0, min(200, byte_size(response_body))))}"
          )

          # For git-http-backend, if no headers, it's likely an error or direct output
          # Try to parse as if it has Status header
          result =
            conn
            |> put_resp_header("content-type", "text/plain")
            |> send_resp(500, response_body)

          {result, false}

        {:error, reason} ->
          Logger.error("Git HTTP backend error: #{inspect(reason)}")
          {send_resp(conn, 500, "Internal Server Error"), false}
      end

    # Sync database after successful push
    if success and operation == :push do
      pusher = conn.assigns[:current_user]

      Task.start(fn ->
        Sync.sync_repository(repository, pusher)
      end)
    end

    # Clean up temporary file
    File.rm(temp_file)

    response_conn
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

  defp build_cgi_env(conn, repository, path_info) do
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
      {~c"GIT_HTTP_EXPORT_ALL", ~c"1"},
      {~c"REMOTE_USER", String.to_charlist(remote_user)},
      {~c"REMOTE_ADDR", String.to_charlist(remote_addr)},
      {~c"PATH_TRANSLATED", String.to_charlist(Path.join(git_project_root, repo_relative_path))}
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

  defp receive_cgi_response(port) do
    receive_cgi_response(port, [], <<>>)
  end

  defp receive_cgi_response(port, headers, body) do
    timeout = get_port_timeout()

    receive do
      {^port, {:data, data}} ->
        # Check if we're still reading headers or body
        case headers do
          [] ->
            # Still reading headers, look for header/body separator
            combined = body <> data

            case :binary.split(combined, "\r\n\r\n") do
              [header_data, body_data] ->
                parsed_headers = parse_cgi_headers(header_data)
                Logger.debug("Parsed CGI headers: #{inspect(parsed_headers)}")
                receive_cgi_response(port, parsed_headers, body_data)

              [_partial] ->
                # Headers not complete yet, keep accumulating
                receive_cgi_response(port, [], combined)
            end

          _ ->
            # Already have headers, accumulate body
            receive_cgi_response(port, headers, body <> data)
        end

      {^port, {:exit_status, status}} ->
        # Process exited, return what we have
        Logger.debug(
          "Git HTTP backend exited with status #{status}, body size: #{byte_size(body)}"
        )

        final_headers = if headers == [], do: parse_cgi_headers(body), else: headers
        final_body = if headers == [], do: <<>>, else: body

        {final_headers, final_body}
    after
      timeout ->
        Logger.error("Git HTTP backend timeout after #{timeout}ms")
        {[{"Status", "500 Internal Server Error"}], "Git operation timed out"}
    end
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
        if current_user && can_write_repo?(current_user.id, repository.id) do
          :ok
        else
          {:error, if(current_user, do: :forbidden, else: :unauthorized)}
        end

      _ ->
        :ok
    end
  end

  defp determine_operation(conn) do
    path = conn.path_info |> List.last() || ""

    cond do
      String.contains?(path, "git-upload-pack") or String.contains?(path, "upload-pack") ->
        :fetch

      String.contains?(path, "git-receive-pack") or String.contains?(path, "receive-pack") ->
        :push

      true ->
        # info/refs endpoint - check service parameter
        case conn.params["service"] do
          "git-upload-pack" -> :fetch
          "git-receive-pack" -> :push
          _ -> :other
        end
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

  defp get_repo_by_url!(url) do
    case :erlang.function_exported(Repos, :get_repository_by_url!, 1) do
      true ->
        apply(Repos, :get_repository_by_url!, [url])

      false ->
        alias Jutsu.Repos.Repository
        alias Jutsu.Repo
        Repo.get_by!(Repository, url: url)
    end
  end

  defp validate_segments(owner, repo_path) do
    valid =
      String.match?(owner, ~r/^[-A-Za-z0-9_\.]+$/) and
        String.match?(repo_path, ~r/^[-A-Za-z0-9_\.]+(\\.git)?$/)

    if valid, do: :ok, else: {:error, :bad_request}
  end

  defp allow_unauthenticated_fetch? do
    jj = Application.get_env(:jutsu, :jj) || []
    jj[:allow_unauthenticated_fetch] == true
  end

  defp can_read_repo?(user_id, repo_id) do
    Jutsu.RBAC.user_has_any_repo_role?(user_id, repo_id) or
      Jutsu.RBAC.user_is_repo_collaborator?(user_id, repo_id)
  end

  defp can_write_repo?(user_id, repo_id) do
    Jutsu.RBAC.user_has_permission?(user_id, "repo:write", "repo", repo_id) or
      Jutsu.RBAC.user_has_role?(user_id, "admin", "system", nil)
  end

  defp get_git_timeout do
    jj_config = Application.get_env(:jutsu, :jj, [])
    Keyword.get(jj_config, :git_timeout, 120_000)
  end

  defp get_port_timeout do
    jj_config = Application.get_env(:jutsu, :jj, [])
    Keyword.get(jj_config, :port_receive_timeout, 10_000)
  end
end
