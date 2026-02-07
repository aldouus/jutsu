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
          :ok

        false ->
          with {_, 0} <- System.cmd("git", ["init", "--bare", path]),
               {_, 0} <- System.cmd("git", ["config", "receive.denyCurrentBranch", "ignore"], cd: path) do
            :ok
          else
            {out, code} -> {:error, {:git_init_failed, code, out}}
          end
      end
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

  @spec get_file_at_commit(String.t(), String.t(), String.t()) :: {:ok, String.t()} | {:error, term()}
  def get_file_at_commit(url, commit_sha, file_path) do
    path = repo_path(url)

    case System.cmd("git", ["show", "#{commit_sha}:#{file_path}"], cd: path, stderr_to_stdout: true) do
      {content, 0} -> {:ok, content}
      {_err, _code} -> {:error, :file_not_found}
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

    case System.cmd(
           "git",
           ["diff-tree", "--root", "--no-commit-id", "-r", "--name-status", commit_sha],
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

    case System.cmd("git", ["merge-base", source_ref, target_ref], cd: path, stderr_to_stdout: true) do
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

    case System.cmd("git", ["merge-base", target_ref, source_ref], cd: path, stderr_to_stdout: true) do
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

    case System.cmd("git", ["merge-base", source_ref, target_ref], cd: path, stderr_to_stdout: true) do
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

  defp replay_commits(path, commits, onto, final_message) do
    result =
      Enum.reduce_while(commits, {:ok, onto}, fn commit_sha, {:ok, current_base} ->
        case cherry_pick_commit(path, commit_sha, current_base) do
          {:ok, new_commit} -> {:cont, {:ok, new_commit}}
          {:error, _} = err -> {:halt, err}
        end
      end)

    case result do
      {:ok, final_commit} ->
        case System.cmd(
               "git",
               ["commit-tree", "#{final_commit}^{tree}", "-p", final_commit, "-m", final_message],
               cd: path,
               stderr_to_stdout: true
             ) do
          {commit_sha, 0} -> {:ok, String.trim(commit_sha)}
          _ -> {:ok, final_commit}
        end

      error ->
        error
    end
  end

  defp cherry_pick_commit(path, commit_sha, onto) do
    case System.cmd("git", ["rev-parse", "#{commit_sha}^"], cd: path, stderr_to_stdout: true) do
      {parent, 0} ->
        parent = String.trim(parent)

        case System.cmd(
               "git",
               ["merge-tree", "--write-tree", onto, commit_sha, parent],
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
        case System.cmd("git", ["rev-parse", "#{commit_sha}^{tree}"], cd: path, stderr_to_stdout: true) do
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

  @spec list_commits_between(String.t(), String.t(), String.t()) :: {:ok, list(map())} | {:error, term()}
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

  @spec get_file_diff(String.t(), String.t(), String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def get_file_diff(url, base_ref, head_ref, file_path) do
    repo = repo_path(url)

    old_content =
      case System.cmd("git", ["show", "#{base_ref}:#{file_path}"], cd: repo, stderr_to_stdout: true) do
        {content, 0} -> content
        _ -> nil
      end

    new_content =
      case System.cmd("git", ["show", "#{head_ref}:#{file_path}"], cd: repo, stderr_to_stdout: true) do
        {content, 0} -> content
        _ -> nil
      end

    {:ok, %{path: file_path, old_content: old_content, new_content: new_content}}
  end

  @spec list_refs(String.t()) :: {:ok, list(map())} | {:error, term()}
  def list_refs(url) do
    path = repo_path(url)

    case System.cmd("git", ["for-each-ref", "--format=%(refname:short) %(objectname)", "refs/heads"],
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

    case System.cmd("git", ["ls-tree", "-r", "--name-only", ref], cd: path, stderr_to_stdout: true) do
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
end
