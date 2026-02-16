defmodule Jutsu.Avatars.Storage do
  @moduledoc """
  Cloudflare R2 storage operations for avatars.
  """

  require Logger

  @doc """
  Upload all processed avatar sizes to R2.
  """
  def upload_all(entity_type, entity_id, processed_images) do
    bucket = Application.get_env(:jutsu, :avatars)[:bucket_name]
    type_string = Atom.to_string(entity_type) <> "s"

    results =
      Enum.map(processed_images, fn {size, temp_path} ->
        key = "avatars/#{type_string}/#{entity_id}/#{size}.webp"
        upload_to_r2(bucket, key, temp_path)
      end)

    if Enum.all?(results, &match?(:ok, &1)) do
      {:ok, :uploaded}
    else
      {:error, "Failed to upload some files to R2"}
    end
  end

  @doc """
  Delete all avatar sizes from R2.
  """
  def delete_all(entity_type, entity_id) do
    bucket = Application.get_env(:jutsu, :avatars)[:bucket_name]
    type_string = Atom.to_string(entity_type) <> "s"
    sizes = Application.get_env(:jutsu, :avatars)[:sizes]

    Enum.each(sizes, fn size ->
      key = "avatars/#{type_string}/#{entity_id}/#{size}.webp"
      delete_from_r2(bucket, key)
    end)

    :ok
  end

  defp upload_to_r2(bucket, key, file_path) do
    with {:ok, file_binary} <- File.read(file_path),
         {:ok, _response} <-
           ExAws.S3.put_object(bucket, key, file_binary,
             content_type: "image/webp",
             acl: :public_read
           )
           |> ExAws.request() do
      Logger.info("Uploaded avatar to R2: #{key}")
      :ok
    else
      {:error, reason} = error ->
        Logger.error("Failed to upload to R2: #{key}, reason: #{inspect(reason)}")
        error
    end
  end

  defp delete_from_r2(bucket, key) do
    case ExAws.S3.delete_object(bucket, key) |> ExAws.request() do
      {:ok, _} ->
        Logger.info("Deleted avatar from R2: #{key}")
        :ok

      {:error, reason} ->
        Logger.warning("Failed to delete from R2: #{key}, reason: #{inspect(reason)}")
        {:error, reason}
    end
  end
end
