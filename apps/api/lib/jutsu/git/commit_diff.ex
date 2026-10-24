defmodule Jutsu.Git.CommitDiff do
  alias Jutsu.Git.Storage

  @spec hunks(String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def hunks(url, commit_sha) do
    path = Storage.repo_path(url)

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
end
