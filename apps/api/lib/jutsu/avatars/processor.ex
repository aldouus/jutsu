defmodule Jutsu.Avatars.Processor do
  @moduledoc """
  Image processing using the Image library (libvips).
  """

  require Logger

  @doc """
  Process uploaded image into multiple sizes.

  Returns {:ok, [{size, temp_file_path}]} or {:error, reason}
  """
  def process(%Plug.Upload{path: source_path}) do
    sizes = Application.get_env(:jutsu, :avatars)[:sizes]

    with {:ok, image} <- Image.open(source_path) do
      processed =
        sizes
        |> Enum.map(fn size -> process_size(image, size) end)
        |> Enum.filter(fn
          {:ok, _} -> true
          _ -> false
        end)
        |> Enum.map(fn {:ok, result} -> result end)

      if length(processed) == length(sizes) do
        {:ok, processed}
      else
        {:error, "Failed to process all image sizes"}
      end
    else
      {:error, reason} ->
        Logger.error("Failed to load image: #{inspect(reason)}")
        {:error, "Invalid image file"}
    end
  end

  defp process_size(image, size) do
    with {:ok, thumbnail} <- Image.thumbnail(image, size, height: size, crop: :center),
         temp_path <- generate_temp_path(size),
         {:ok, _} <- Image.write(thumbnail, temp_path, quality: 85) do
      {:ok, {size, temp_path}}
    else
      {:error, reason} ->
        Logger.error("Failed to process size #{size}: #{inspect(reason)}")
        {:error, reason}
    end
  end

  defp generate_temp_path(size) do
    random = :crypto.strong_rand_bytes(16) |> Base.encode16(case: :lower)
    Path.join(System.tmp_dir!(), "avatar_#{size}_#{random}.webp")
  end
end
