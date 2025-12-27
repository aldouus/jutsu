defmodule Jutsu.Git.Storage do
  @moduledoc """
  Git storage helpers.
  """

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

    case System.cmd("git", ["diff-tree", "--no-commit-id", "-r", "--name-status", commit_sha],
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
end
