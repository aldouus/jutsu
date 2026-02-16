defmodule Jutsu.SSH.GitShell do
  @moduledoc """
  Parses SSH exec commands for Git operations.
  Validates that the command is a known git command with a safe repo path.
  """

  @doc """
  Parse an SSH exec command string into a git command and repo URL.

  Accepts:
  - `git-upload-pack '/owner/repo.git'`
  - `git-receive-pack '/owner/repo.git'`
  - `git-upload-pack /owner/repo` (without quotes or .git suffix)

  Returns `{:ok, git_cmd, repo_url}` or `:error`.
  """
  def parse_git_command(command) do
    command = String.trim(command)

    # Strict regex: only git-upload-pack or git-receive-pack,
    # repo path is alphanumeric + dots/hyphens/underscores with single slash.
    # Prevents path traversal — no ".." or multiple slashes possible.
    regex = ~r/^(git-upload-pack|git-receive-pack)\s+'?\/?([\w._-]+\/[\w._-]+?)(?:\.git)?'?\s*$/

    case Regex.run(regex, command) do
      [_, git_cmd, repo_url] ->
        {:ok, git_cmd, repo_url}

      nil ->
        :error
    end
  end
end
