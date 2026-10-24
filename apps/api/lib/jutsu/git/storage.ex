defmodule Jutsu.Git.Storage do
  @moduledoc """
  Git storage helpers.
  """

  @typep merge_strategy :: :merge | :rebase | :squash

  @spec repos_root() :: String.t()
  def repos_root do
    jj_cfg = Application.get_env(:jutsu, :jj) || []

    case jj_cfg[:repos_root] do
      nil ->
        Path.join([project_root(), "priv", "jj", "repos"])

      path when is_binary(path) ->
        if Path.type(path) == :absolute do
          path
        else
          Path.expand(path, project_root())
        end
    end
  end

  defp project_root do
    case :code.priv_dir(:jutsu) do
      {:error, _} ->
        Path.expand("../../..", __DIR__)

      priv_dir ->
        priv_path = to_string(priv_dir)

        if String.contains?(priv_path, "_build") do
          # In dev: _build/dev/lib/jutsu/priv -> project root
          Path.expand("../../../../..", priv_dir)
        else
          # In prod: use priv_dir directly
          priv_dir
        end
    end
  end

  @spec repo_path(String.t()) :: String.t()
  def repo_path(url) do
    Path.join(repos_root(), url <> ".git")
  end

  @spec ensure_owner_dir(String.t()) :: :ok | {:error, term()}
  def ensure_owner_dir(url) do
    [owner | _] = String.split(url, "/", parts: 2)
    dir = Path.join(repos_root(), owner)
    File.mkdir_p(dir)
  end

  @spec init_bare(String.t()) :: :ok | {:error, term()}
  def init_bare(url) do
    with :ok <- ensure_owner_dir(url) do
      path = repo_path(url)

      case File.dir?(path) do
        true ->
          install_hooks(path)
          :ok

        false ->
          with {_, 0} <- System.cmd("git", ["init", "--bare", path]),
               :ok <- configure_repo(path) do
            install_hooks(path)
            :ok
          else
            {out, code} -> {:error, {:git_init_failed, code, out}}
          end
      end
    end
  end

  defp configure_repo(path) do
    configs = [
      {"receive.denyCurrentBranch", "ignore"},
      {"pack.windowMemory", System.get_env("GIT_PACK_WINDOW_MEMORY", "1g")},
      {"core.bigFileThreshold", System.get_env("GIT_BIG_FILE_THRESHOLD", "50m")},
      {"pack.deltaCacheSize", System.get_env("GIT_PACK_DELTA_CACHE_SIZE", "256m")},
      {"repack.writeBitmaps", "true"}
    ]

    Enum.reduce_while(configs, :ok, fn {key, value}, :ok ->
      case System.cmd("git", ["config", key, value], cd: path) do
        {_, 0} -> {:cont, :ok}
        {out, code} -> {:halt, {out, code}}
      end
    end)
  end

  @spec clone_mirror(String.t(), String.t(), String.t() | nil) ::
          {:ok, String.t()} | {:error, term()}
  def clone_mirror(source_url, repo_url, token \\ nil) do
    with :ok <- ensure_owner_dir(repo_url) do
      path = repo_path(repo_url)

      if File.dir?(path) do
        {:error, :already_exists}
      else
        clone_url =
          if token do
            uri = URI.parse(source_url)
            %{uri | userinfo: "x-access-token:#{token}"} |> URI.to_string()
          else
            source_url
          end

        case System.cmd("git", ["clone", "--mirror", clone_url, path],
               stderr_to_stdout: true,
               env: [{"GIT_TERMINAL_PROMPT", "0"}]
             ) do
          {_, 0} ->
            configure_repo(path)
            install_hooks(path)
            {:ok, path}

          {out, code} ->
            {:error, {:clone_failed, code, out}}
        end
      end
    end
  end

  @spec delete_repo(String.t()) :: :ok | {:error, term()}
  def delete_repo(url) do
    path = repo_path(url)

    if File.dir?(path) do
      File.rm_rf!(path)
      :ok
    else
      :ok
    end
  end

  @spec repo_disk_size(String.t()) :: {:ok, non_neg_integer()} | {:error, term()}
  def repo_disk_size(url) do
    path = repo_path(url)

    case System.cmd("du", ["-sk", path], stderr_to_stdout: true) do
      {output, 0} ->
        [size_kb_str | _] = String.split(output)
        {:ok, String.to_integer(size_kb_str) * 1024}

      {err, _code} ->
        {:error, {:disk_size_failed, err}}
    end
  end

  @spec install_hooks(String.t()) :: :ok
  def install_hooks(repo_path) do
    hooks_dir = Path.join(repo_path, "hooks")
    File.mkdir_p!(hooks_dir)

    max_size = get_max_repo_size()
    max_size_gb = Float.round(max_size / (1024 * 1024 * 1024), 1)
    max_size_kb = div(max_size, 1024)

    pre_receive = """
    #!/bin/sh
    # Jutsu pre-receive hook: enforce repository size limit
    MAX_SIZE_KB=#{max_size_kb}
    MAX_SIZE_DISPLAY="#{max_size_gb} GB"

    REPO_DIR="$(git rev-parse --git-dir 2>/dev/null || echo ".")"

    # Git places incoming objects in GIT_QUARANTINE_PATH during pre-receive.
    # The quarantine dir is inside the repo dir, so du on the repo dir
    # includes it — subtract it to avoid double-counting.
    TOTAL_DU=$(du -sk "$REPO_DIR" 2>/dev/null | cut -f1)
    TOTAL_DU=${TOTAL_DU:-0}

    INCOMING_KB=0
    if [ -n "$GIT_QUARANTINE_PATH" ] && [ -d "$GIT_QUARANTINE_PATH" ]; then
      INCOMING_KB=$(du -sk "$GIT_QUARANTINE_PATH" 2>/dev/null | cut -f1)
      INCOMING_KB=${INCOMING_KB:-0}
    fi

    REPO_SIZE_KB=$((TOTAL_DU - INCOMING_KB))
    TOTAL_KB=$((REPO_SIZE_KB + INCOMING_KB))

    if [ "$TOTAL_KB" -gt "$MAX_SIZE_KB" ]; then
      echo "" >&2
      echo "ERROR: Repository size limit exceeded." >&2
      echo "Maximum allowed size: $MAX_SIZE_DISPLAY" >&2
      echo "Current repository size: $((REPO_SIZE_KB / 1024)) MB" >&2
      echo "Incoming push size: $((INCOMING_KB / 1024)) MB" >&2
      echo "" >&2
      exit 1
    fi
    """

    hook_path = Path.join(hooks_dir, "pre-receive")
    File.write!(hook_path, pre_receive)
    File.chmod!(hook_path, 0o755)
    :ok
  end

  defp get_max_repo_size do
    jj_config = Application.get_env(:jutsu, :jj, [])
    Keyword.get(jj_config, :max_repo_size, 10_737_418_240)
  end

  @spec clean_tmp_packs(String.t()) :: :ok
  def clean_tmp_packs(url) do
    pack_dir = Path.join(repo_path(url), "objects/pack")

    case File.ls(pack_dir) do
      {:ok, files} ->
        files
        |> Enum.filter(&String.starts_with?(&1, "tmp_"))
        |> Enum.each(fn file ->
          File.rm(Path.join(pack_dir, file))
        end)

      _ ->
        :ok
    end
  end

  @spec get_blob_content(String.t(), String.t()) :: {:ok, String.t()} | {:error, term()}
  def get_blob_content(url, blob_sha) do
    path = repo_path(url)

    case System.cmd("git", ["cat-file", "-p", blob_sha], cd: path, stderr_to_stdout: true) do
      {content, 0} -> {:ok, content}
      {err, _code} -> {:error, {:blob_not_found, err}}
    end
  end

  @spec count_commits(String.t(), String.t()) :: {:ok, non_neg_integer()} | {:error, term()}
  def count_commits(url, ref) do
    path = repo_path(url)

    case System.cmd("git", ["rev-list", "--count", ref], cd: path, stderr_to_stdout: true) do
      {output, 0} -> {:ok, output |> String.trim() |> String.to_integer()}
      {err, _code} -> {:error, {:rev_list_count_failed, err}}
    end
  end

  @spec get_file_at_commit(String.t(), String.t(), String.t()) ::
          {:ok, String.t()} | {:error, term()}
  def get_file_at_commit(url, commit_sha, file_path) do
    path = repo_path(url)

    case System.cmd("git", ["show", "#{commit_sha}:#{file_path}"],
           cd: path,
           stderr_to_stdout: true
         ) do
      {content, 0} -> {:ok, content}
      {_err, _code} -> {:error, :file_not_found}
    end
  end

  @spec get_file_size(String.t(), String.t(), String.t()) ::
          {:ok, non_neg_integer()} | {:error, term()}
  def get_file_size(url, commit_sha, file_path) do
    path = repo_path(url)

    case System.cmd("git", ["cat-file", "-s", "#{commit_sha}:#{file_path}"],
           cd: path,
           stderr_to_stdout: true
         ) do
      {output, 0} -> {:ok, output |> String.trim() |> String.to_integer()}
      {_err, _code} -> {:error, :file_not_found}
    end
  end

  @spec get_file_at_commit_truncated(String.t(), String.t(), String.t(), non_neg_integer()) ::
          {:ok, String.t()} | {:error, term()}
  def get_file_at_commit_truncated(url, commit_sha, file_path, max_bytes) do
    path = repo_path(url)
    git = System.find_executable("git") || "git"

    port =
      Port.open({:spawn_executable, git}, [
        :binary,
        :exit_status,
        :stderr_to_stdout,
        args: ["show", "#{commit_sha}:#{file_path}"],
        cd: path
      ])

    collect_port_data(port, max_bytes, <<>>)
  end

  @spec get_file_at_commit_range(
          String.t(),
          String.t(),
          String.t(),
          non_neg_integer(),
          non_neg_integer()
        ) ::
          {:ok, String.t()} | {:error, term()}
  def get_file_at_commit_range(url, commit_sha, file_path, offset, length) do
    path = repo_path(url)
    git = System.find_executable("git") || "git"

    port =
      Port.open({:spawn_executable, git}, [
        :binary,
        :exit_status,
        :stderr_to_stdout,
        args: ["show", "#{commit_sha}:#{file_path}"],
        cd: path
      ])

    collect_port_data_range(port, offset, length, 0, <<>>)
  end

  @spec get_blob_content_truncated(String.t(), String.t(), non_neg_integer()) ::
          {:ok, String.t()} | {:error, term()}
  def get_blob_content_truncated(url, blob_sha, max_bytes) do
    path = repo_path(url)
    git = System.find_executable("git") || "git"

    port =
      Port.open({:spawn_executable, git}, [
        :binary,
        :exit_status,
        :stderr_to_stdout,
        args: ["cat-file", "-p", blob_sha],
        cd: path
      ])

    collect_port_data(port, max_bytes, <<>>)
  end

  @spec get_blob_content_range(String.t(), String.t(), non_neg_integer(), non_neg_integer()) ::
          {:ok, String.t()} | {:error, term()}
  def get_blob_content_range(url, blob_sha, offset, length) do
    path = repo_path(url)
    git = System.find_executable("git") || "git"

    port =
      Port.open({:spawn_executable, git}, [
        :binary,
        :exit_status,
        :stderr_to_stdout,
        args: ["cat-file", "-p", blob_sha],
        cd: path
      ])

    collect_port_data_range(port, offset, length, 0, <<>>)
  end

  @spec get_blob_size(String.t(), String.t()) :: {:ok, non_neg_integer()} | {:error, term()}
  def get_blob_size(url, blob_sha) do
    path = repo_path(url)

    case System.cmd("git", ["cat-file", "-s", blob_sha], cd: path, stderr_to_stdout: true) do
      {output, 0} -> {:ok, output |> String.trim() |> String.to_integer()}
      {_err, _code} -> {:error, :blob_not_found}
    end
  end

  defp collect_port_data(port, max_bytes, acc) do
    receive do
      {^port, {:data, chunk}} ->
        combined = <<acc::binary, chunk::binary>>

        if byte_size(combined) >= max_bytes do
          Port.close(port)
          {:ok, binary_part(combined, 0, max_bytes)}
        else
          collect_port_data(port, max_bytes, combined)
        end

      {^port, {:exit_status, 0}} ->
        {:ok, acc}

      {^port, {:exit_status, _code}} ->
        {:error, :file_not_found}
    after
      30_000 ->
        Port.close(port)
        {:error, :timeout}
    end
  end

  defp collect_port_data_range(port, offset, length, skipped, acc) do
    receive do
      {^port, {:data, chunk}} ->
        chunk_size = byte_size(chunk)
        remaining_to_skip = offset - skipped

        if remaining_to_skip >= chunk_size do
          collect_port_data_range(port, offset, length, skipped + chunk_size, acc)
        else
          useful =
            if remaining_to_skip > 0 do
              binary_part(chunk, remaining_to_skip, chunk_size - remaining_to_skip)
            else
              chunk
            end

          combined = <<acc::binary, useful::binary>>

          if byte_size(combined) >= length do
            Port.close(port)
            {:ok, binary_part(combined, 0, length)}
          else
            collect_port_data_range(port, offset, length, skipped + chunk_size, combined)
          end
        end

      {^port, {:exit_status, 0}} ->
        {:ok, acc}

      {^port, {:exit_status, _code}} ->
        {:error, :file_not_found}
    after
      30_000 ->
        Port.close(port)
        {:error, :timeout}
    end
  end

  @spec get_commit_parent(String.t(), String.t()) :: {:ok, String.t() | nil} | {:error, term()}
  def get_commit_parent(url, commit_sha) do
    path = repo_path(url)

    case System.cmd("git", ["rev-parse", "#{commit_sha}^"], cd: path, stderr_to_stdout: true) do
      {parent, 0} -> {:ok, String.trim(parent)}
      {_err, _code} -> {:ok, nil}
    end
  end

  @spec list_changed_files(String.t(), String.t()) :: {:ok, list(map())} | {:error, term()}
  def list_changed_files(url, commit_sha) do
    path = repo_path(url)

    # For merge commits, diff-tree with just a SHA produces a combined diff that
    # is empty when there are no conflicts. Diff against the first parent instead.
    args =
      case System.cmd("git", ["rev-parse", "--verify", "#{commit_sha}^"],
             cd: path,
             stderr_to_stdout: true
           ) do
        {_parent, 0} ->
          ["diff-tree", "--no-commit-id", "-r", "--name-status", "#{commit_sha}^", commit_sha]

        _ ->
          ["diff-tree", "--root", "--no-commit-id", "-r", "--name-status", commit_sha]
      end

    case System.cmd(
           "git",
           args,
           cd: path,
           stderr_to_stdout: true
         ) do
      {output, 0} ->
        files =
          output
          |> String.trim()
          |> String.split("\n", trim: true)
          |> Enum.map(fn line ->
            case String.split(line, "\t", parts: 2) do
              [status, file_path] ->
                %{
                  path: file_path,
                  status: parse_git_status(status)
                }

              _ ->
                nil
            end
          end)
          |> Enum.reject(&is_nil/1)

        {:ok, files}

      {_err, _code} ->
        {:error, :diff_failed}
    end
  end

  defp parse_git_status("A"), do: "added"
  defp parse_git_status("M"), do: "modified"
  defp parse_git_status("D"), do: "deleted"
  defp parse_git_status("R" <> _), do: "renamed"
  defp parse_git_status(_), do: "modified"

  @spec merge_branches(String.t(), String.t(), String.t(), String.t(), merge_strategy()) ::
          {:ok, String.t()} | {:error, term()}
  def merge_branches(url, source_ref, target_ref, message, strategy \\ :merge)

  def merge_branches(url, source_ref, target_ref, message, :merge) do
    path = repo_path(url)

    case System.cmd("git", ["merge-base", source_ref, target_ref],
           cd: path,
           stderr_to_stdout: true
         ) do
      {_, 0} ->
        case System.cmd(
               "git",
               ["merge-tree", "--write-tree", target_ref, source_ref],
               cd: path,
               stderr_to_stdout: true
             ) do
          {tree_sha, 0} ->
            tree = String.trim(tree_sha)

            case System.cmd(
                   "git",
                   ["commit-tree", tree, "-p", target_ref, "-p", source_ref, "-m", message],
                   cd: path,
                   stderr_to_stdout: true
                 ) do
              {commit_sha, 0} -> {:ok, String.trim(commit_sha)}
              {err, _code} -> {:error, {:commit_failed, err}}
            end

          {err, _code} ->
            {:error, {:merge_conflict, err}}
        end

      {err, _code} ->
        {:error, {:no_common_ancestor, err}}
    end
  end

  def merge_branches(url, source_ref, target_ref, message, :rebase) do
    path = repo_path(url)

    case System.cmd("git", ["merge-base", target_ref, source_ref],
           cd: path,
           stderr_to_stdout: true
         ) do
      {merge_base, 0} ->
        merge_base = String.trim(merge_base)

        case System.cmd(
               "git",
               ["rev-list", "--reverse", "#{merge_base}..#{source_ref}"],
               cd: path,
               stderr_to_stdout: true
             ) do
          {commits_output, 0} ->
            commits =
              commits_output
              |> String.trim()
              |> String.split("\n", trim: true)

            if Enum.empty?(commits) do
              {:ok, target_ref}
            else
              replay_commits(path, commits, target_ref, message)
            end

          {err, _code} ->
            {:error, {:rev_list_failed, err}}
        end

      {err, _code} ->
        {:error, {:no_common_ancestor, err}}
    end
  end

  def merge_branches(url, source_ref, target_ref, message, :squash) do
    path = repo_path(url)

    case System.cmd("git", ["merge-base", source_ref, target_ref],
           cd: path,
           stderr_to_stdout: true
         ) do
      {_, 0} ->
        case System.cmd(
               "git",
               ["merge-tree", "--write-tree", target_ref, source_ref],
               cd: path,
               stderr_to_stdout: true
             ) do
          {tree_sha, 0} ->
            tree = String.trim(tree_sha)

            case System.cmd(
                   "git",
                   ["commit-tree", tree, "-p", target_ref, "-m", message],
                   cd: path,
                   stderr_to_stdout: true
                 ) do
              {commit_sha, 0} -> {:ok, String.trim(commit_sha)}
              {err, _code} -> {:error, {:commit_failed, err}}
            end

          {err, _code} ->
            {:error, {:merge_conflict, err}}
        end

      {err, _code} ->
        {:error, {:no_common_ancestor, err}}
    end
  end

  defp replay_commits(path, commits, onto, _final_message) do
    Enum.reduce_while(commits, {:ok, onto}, fn commit_sha, {:ok, current_base} ->
      case cherry_pick_commit(path, commit_sha, current_base) do
        {:ok, new_commit} -> {:cont, {:ok, new_commit}}
        {:error, _} = err -> {:halt, err}
      end
    end)
  end

  defp cherry_pick_commit(path, commit_sha, onto) do
    case System.cmd("git", ["rev-parse", "#{commit_sha}^"], cd: path, stderr_to_stdout: true) do
      {parent, 0} ->
        parent = String.trim(parent)

        case System.cmd(
               "git",
               ["merge-tree", "--write-tree", "--merge-base=#{parent}", onto, commit_sha],
               cd: path,
               stderr_to_stdout: true
             ) do
          {tree_sha, 0} ->
            tree = String.trim(tree_sha)

            case System.cmd(
                   "git",
                   ["log", "-1", "--format=%s", commit_sha],
                   cd: path,
                   stderr_to_stdout: true
                 ) do
              {msg, 0} ->
                msg = String.trim(msg)

                case System.cmd(
                       "git",
                       ["commit-tree", tree, "-p", onto, "-m", msg],
                       cd: path,
                       stderr_to_stdout: true
                     ) do
                  {new_commit, 0} -> {:ok, String.trim(new_commit)}
                  {err, _code} -> {:error, {:commit_failed, err}}
                end

              {err, _code} ->
                {:error, {:log_failed, err}}
            end

          {err, _code} ->
            {:error, {:cherry_pick_conflict, err}}
        end

      {_err, _code} ->
        case System.cmd("git", ["rev-parse", "#{commit_sha}^{tree}"],
               cd: path,
               stderr_to_stdout: true
             ) do
          {tree_sha, 0} ->
            tree = String.trim(tree_sha)

            case System.cmd(
                   "git",
                   ["log", "-1", "--format=%s", commit_sha],
                   cd: path,
                   stderr_to_stdout: true
                 ) do
              {msg, 0} ->
                msg = String.trim(msg)

                case System.cmd(
                       "git",
                       ["commit-tree", tree, "-p", onto, "-m", msg],
                       cd: path,
                       stderr_to_stdout: true
                     ) do
                  {new_commit, 0} -> {:ok, String.trim(new_commit)}
                  {err, _code} -> {:error, {:commit_failed, err}}
                end

              {err, _code} ->
                {:error, {:log_failed, err}}
            end

          {err, _code} ->
            {:error, {:tree_parse_failed, err}}
        end
    end
  end

  @spec update_ref(String.t(), String.t(), String.t()) :: :ok | {:error, term()}
  def update_ref(url, ref, commit_sha) do
    path = repo_path(url)

    case System.cmd("git", ["update-ref", ref, commit_sha], cd: path, stderr_to_stdout: true) do
      {_, 0} -> :ok
      {err, code} -> {:error, {:update_ref_failed, code, err}}
    end
  end

  @spec list_commits_between(String.t(), String.t(), String.t()) ::
          {:ok, list(map())} | {:error, term()}
  def list_commits_between(url, base_ref, head_ref) do
    path = repo_path(url)

    case System.cmd("git", ["merge-base", base_ref, head_ref], cd: path, stderr_to_stdout: true) do
      {merge_base, 0} ->
        merge_base = String.trim(merge_base)

        case System.cmd(
               "git",
               ["log", "--reverse", "--format=%H|%s|%an|%ae|%aI", "#{merge_base}..#{head_ref}"],
               cd: path,
               stderr_to_stdout: true
             ) do
          {output, 0} ->
            commits =
              output
              |> String.trim()
              |> String.split("\n", trim: true)
              |> Enum.map(fn line ->
                case String.split(line, "|", parts: 5) do
                  [sha, subject, author_name, author_email, date] ->
                    %{
                      sha: sha,
                      message: subject,
                      author_name: author_name,
                      author_email: author_email,
                      authored_at: date
                    }

                  _ ->
                    nil
                end
              end)
              |> Enum.reject(&is_nil/1)

            shas = Enum.map(commits, & &1.sha)
            change_ids = batch_get_change_ids(path, shas)

            commits_with_change_ids =
              Enum.map(commits, fn commit ->
                Map.put(commit, :change_id, Map.get(change_ids, commit.sha))
              end)

            {:ok, commits_with_change_ids}

          {err, _code} ->
            {:error, {:log_failed, err}}
        end

      {err, _code} ->
        {:error, {:no_common_ancestor, err}}
    end
  end

  defp batch_get_change_ids(_repo_path, []), do: %{}

  defp batch_get_change_ids(repo_path, shas) do
    # Query each commit individually using git log to get trailers
    Enum.reduce(shas, %{}, fn sha, acc ->
      change_id = get_change_id_for_commit(repo_path, sha)
      Map.put(acc, sha, change_id)
    end)
  end

  defp get_change_id_for_commit(repo_path, sha) do
    case System.cmd("git", ["log", "-1", "--format=%(trailers:key=change-id,valueonly)", sha],
           cd: repo_path,
           stderr_to_stdout: true
         ) do
      {output, 0} ->
        case String.trim(output) do
          "" -> nil
          change_id -> change_id
        end

      _ ->
        nil
    end
  end

  @spec diff_between(String.t(), String.t(), String.t()) :: {:ok, list(map())} | {:error, term()}
  def diff_between(url, base_ref, head_ref) do
    path = repo_path(url)

    case System.cmd(
           "git",
           ["diff", "--name-status", base_ref, head_ref],
           cd: path,
           stderr_to_stdout: true
         ) do
      {output, 0} ->
        files =
          output
          |> String.trim()
          |> String.split("\n", trim: true)
          |> Enum.map(fn line ->
            case String.split(line, "\t", parts: 2) do
              [status, file_path] ->
                %{path: file_path, status: parse_git_status(status)}

              _ ->
                nil
            end
          end)
          |> Enum.reject(&is_nil/1)

        {:ok, files}

      {err, _code} ->
        {:error, {:diff_failed, err}}
    end
  end

  @spec commit_diff_hunks(String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def commit_diff_hunks(url, commit_sha) do
    path = repo_path(url)

    case System.cmd("git", ["show", "--format=", "-U3", commit_sha],
           cd: path,
           stderr_to_stdout: true
         ) do
      {output, 0} -> {:ok, %{files: parse_unified_diff(output)}}
      {_err, _code} -> {:error, :diff_failed}
    end
  end

  defp parse_unified_diff(output) do
    output
    |> String.split(~r/^diff --git /m, trim: true)
    |> Enum.map(&parse_unified_file/1)
    |> Enum.reject(&is_nil/1)
  end

  defp parse_unified_file(chunk) do
    lines = String.split(chunk, "\n")

    path =
      case Enum.find(lines, &String.starts_with?(&1, "+++ ")) do
        "+++ /dev/null" ->
          case Enum.find(lines, &String.starts_with?(&1, "--- ")) do
            "--- a/" <> old_path -> old_path
            "--- " <> old_path -> String.trim_leading(old_path, "a/")
            _ -> nil
          end

        "+++ b/" <> new_path ->
          new_path

        "+++ " <> new_path ->
          String.trim_leading(new_path, "b/")

        _ ->
          nil
      end

    status =
      cond do
        Enum.any?(lines, &String.starts_with?(&1, "new file")) -> "added"
        Enum.any?(lines, &String.starts_with?(&1, "deleted file")) -> "deleted"
        Enum.any?(lines, &String.starts_with?(&1, "rename from")) -> "renamed"
        true -> "modified"
      end

    {hunks, current} =
      Enum.reduce(lines, {[], nil}, fn
        "@@" <> _ = header, {acc, nil} ->
          {acc, %{header: header, lines: []}}

        "@@" <> _ = header, {acc, hunk} ->
          {acc ++ [hunk], %{header: header, lines: []}}

        line, {acc, %{lines: hunk_lines} = hunk} ->
          if String.starts_with?(line, ["+", "-", " ", "\\"]) do
            {acc, %{hunk | lines: hunk_lines ++ [line]}}
          else
            {acc, hunk}
          end

        _line, {acc, nil} ->
          {acc, nil}
      end)

    hunks = if current, do: hunks ++ [current], else: hunks

    if path do
      %{path: path, status: status, hunks: hunks}
    end
  end

  @spec get_file_diff(String.t(), String.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, term()}
  def get_file_diff(url, base_ref, head_ref, file_path) do
    repo = repo_path(url)

    old_content =
      case System.cmd("git", ["show", "#{base_ref}:#{file_path}"],
             cd: repo,
             stderr_to_stdout: true
           ) do
        {content, 0} -> content
        _ -> nil
      end

    new_content =
      case System.cmd("git", ["show", "#{head_ref}:#{file_path}"],
             cd: repo,
             stderr_to_stdout: true
           ) do
        {content, 0} -> content
        _ -> nil
      end

    {:ok, %{path: file_path, old_content: old_content, new_content: new_content}}
  end

  @spec list_refs(String.t()) :: {:ok, list(map())} | {:error, term()}
  def list_refs(url) do
    path = repo_path(url)

    case System.cmd(
           "git",
           ["for-each-ref", "--format=%(refname:short) %(objectname)", "refs/heads"],
           cd: path,
           stderr_to_stdout: true
         ) do
      {output, 0} ->
        refs =
          output
          |> String.trim()
          |> String.split("\n", trim: true)
          |> Enum.map(fn line ->
            case String.split(line, " ", parts: 2) do
              [name, sha] -> %{name: name, sha: String.trim(sha)}
              _ -> nil
            end
          end)
          |> Enum.reject(&is_nil/1)

        {:ok, refs}

      {err, _code} ->
        {:error, {:list_refs_failed, err}}
    end
  end

  @spec list_commits_for_ref(String.t(), String.t()) :: {:ok, list(map())} | {:error, term()}
  def list_commits_for_ref(url, ref) do
    path = repo_path(url)

    case System.cmd(
           "git",
           ["log", "--format=%H|%P|%s|%an|%ae|%aI", ref],
           cd: path,
           stderr_to_stdout: true
         ) do
      {output, 0} ->
        commits =
          output
          |> String.trim()
          |> String.split("\n", trim: true)
          |> Enum.map(fn line ->
            case String.split(line, "|", parts: 6) do
              [sha, parents, subject, author_name, author_email, date] ->
                parent_shas =
                  parents
                  |> String.split(" ", trim: true)

                %{
                  sha: sha,
                  parent_shas: parent_shas,
                  message: subject,
                  author_name: author_name,
                  author_email: author_email,
                  authored_at: date
                }

              _ ->
                nil
            end
          end)
          |> Enum.reject(&is_nil/1)

        shas = Enum.map(commits, & &1.sha)
        change_ids = batch_get_change_ids(path, shas)

        commits_with_change_ids =
          Enum.map(commits, fn commit ->
            Map.put(commit, :change_id, Map.get(change_ids, commit.sha))
          end)

        {:ok, commits_with_change_ids}

      {err, _code} ->
        {:error, {:log_failed, err}}
    end
  end

  @spec list_files_at_ref(String.t(), String.t()) :: {:ok, list(String.t())} | {:error, term()}
  def list_files_at_ref(url, ref) do
    path = repo_path(url)

    case System.cmd("git", ["ls-tree", "-r", "--name-only", ref],
           cd: path,
           stderr_to_stdout: true
         ) do
      {output, 0} ->
        files =
          output
          |> String.trim()
          |> String.split("\n", trim: true)

        {:ok, files}

      {err, _code} ->
        {:error, {:ls_tree_failed, err}}
    end
  end

  @spec list_tree_at_path(String.t(), String.t(), String.t()) ::
          {:ok, list(map())} | {:error, term()}
  def list_tree_at_path(url, ref, tree_path \\ "") do
    repo = repo_path(url)

    args =
      if tree_path == "" do
        ["ls-tree", ref]
      else
        normalized = String.trim_trailing(tree_path, "/") <> "/"
        ["ls-tree", ref, normalized]
      end

    case System.cmd("git", args, cd: repo, stderr_to_stdout: true) do
      {output, 0} ->
        entries =
          output
          |> String.trim()
          |> String.split("\n", trim: true)
          |> Enum.map(&parse_ls_tree_entry/1)
          |> Enum.reject(&is_nil/1)

        {:ok, entries}

      {err, _code} ->
        {:error, {:ls_tree_failed, err}}
    end
  end

  defp parse_ls_tree_entry(line) do
    case Regex.run(~r/^(\d+)\s+(blob|tree|commit)\s+([0-9a-f]+)\t(.+)$/, line) do
      [_, _mode, type, _object_hash, name] ->
        %{name: Path.basename(name), path: String.trim_trailing(name, "/"), type: type}

      _ ->
        nil
    end
  end
end
