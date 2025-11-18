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
          case System.cmd("git", ["init", "--bare", path]) do
            {_, 0} -> :ok
            {out, code} -> {:error, {:jj_init_failed, code, out}}
          end
      end
    end
  end
end
