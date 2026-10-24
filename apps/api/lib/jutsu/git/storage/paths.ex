defmodule Jutsu.Git.Storage.Paths do
  @moduledoc false

  @spec validate_repo_url(term()) :: :ok | {:error, :invalid_url}
  def validate_repo_url(url) when is_binary(url) do
    if valid_repo_url?(url), do: :ok, else: {:error, :invalid_url}
  end

  def validate_repo_url(_), do: {:error, :invalid_url}

  @spec valid_repo_name?(term()) :: boolean()
  def valid_repo_name?(name) when is_binary(name), do: valid_segment?(name)
  def valid_repo_name?(_), do: false

  @spec safe_repo_path(term(), String.t()) ::
          {:ok, String.t()} | {:error, :invalid_url | :path_escape}
  def safe_repo_path(url, root) do
    with :ok <- validate_repo_url(url) do
      root_real = resolve_real(Path.expand(root))
      expanded = Path.expand(Path.join(root_real, url <> ".git"))
      parent_real = resolve_real(Path.dirname(expanded))

      if path_inside_root?(parent_real, root_real) do
        {:ok, Path.join(parent_real, Path.basename(expanded))}
      else
        {:error, :path_escape}
      end
    end
  end

  defp valid_repo_url?(url) do
    not String.contains?(url, [<<0>>, "\\"]) and valid_url_segments?(String.split(url, "/"))
  end

  defp valid_url_segments?([owner, name]), do: valid_segment?(owner) and valid_segment?(name)
  defp valid_url_segments?([name]), do: valid_segment?(name)
  defp valid_url_segments?(_), do: false

  defp valid_segment?(seg) when is_binary(seg) do
    seg != "" and seg != "." and seg != ".." and
      not String.contains?(seg, ["/", "\\", <<0>>, ".."])
  end

  defp valid_segment?(_), do: false

  defp path_inside_root?(path, root) do
    root = String.trim_trailing(root, "/")
    path == root or String.starts_with?(path, root <> "/")
  end

  defp resolve_real(path), do: resolve_real(Path.expand(path), MapSet.new())

  defp resolve_real(abs, seen) do
    if MapSet.member?(seen, abs) do
      abs
    else
      seen = MapSet.put(seen, abs)

      case :file.read_link(String.to_charlist(abs)) do
        {:ok, target} ->
          target = IO.chardata_to_string(target)

          next =
            if Path.type(target) == :absolute do
              Path.expand(target)
            else
              Path.expand(target, Path.dirname(abs))
            end

          resolve_real(next, seen)

        {:error, _} ->
          parent = Path.dirname(abs)

          if parent == abs do
            abs
          else
            Path.join(resolve_real(parent, seen), Path.basename(abs))
          end
      end
    end
  end
end
