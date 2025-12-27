defmodule Jutsu.Avatars do
  @moduledoc """
  Avatar upload, processing, and management for users and teams.
  """

  require Logger
  alias Jutsu.Avatars.{Processor, Storage}

  @type entity_type :: :user | :team
  @type entity_id :: String.t()
  @type upload :: %Plug.Upload{}

  @doc """
  Upload and process avatar for an entity (user or team).

  Returns {:ok, avatar_urls} or {:error, reason}
  """
  @spec upload_avatar(entity_type(), entity_id(), upload()) ::
          {:ok, map()} | {:error, atom() | String.t()}
  def upload_avatar(entity_type, entity_id, %Plug.Upload{} = upload) do
    with :ok <- validate_upload(upload),
         {:ok, processed_images} <- Processor.process(upload),
         {:ok, _uploaded} <- Storage.upload_all(entity_type, entity_id, processed_images),
         :ok <- cleanup_temp_files(processed_images) do
      {:ok, generate_urls(entity_type, entity_id)}
    else
      {:error, reason} = error ->
        Logger.error("Avatar upload failed for #{entity_type}/#{entity_id}: #{inspect(reason)}")
        error
    end
  end

  @doc """
  Delete all avatar sizes for an entity.
  """
  @spec delete_avatar(entity_type(), entity_id()) :: :ok | {:error, any()}
  def delete_avatar(entity_type, entity_id) do
    Storage.delete_all(entity_type, entity_id)
  end

  @doc """
  Generate avatar URLs for all sizes.
  """
  @spec generate_urls(entity_type(), entity_id()) :: map()
  def generate_urls(entity_type, entity_id) do
    type_string = Atom.to_string(entity_type) <> "s"
    base_url = Application.get_env(:jutsu, :avatars)[:public_url_base]
    sizes = Application.get_env(:jutsu, :avatars)[:sizes]

    sizes
    |> Enum.map(fn size ->
      {size, "#{base_url}/avatars/#{type_string}/#{entity_id}/#{size}.webp"}
    end)
    |> Map.new()
  end

  defp validate_upload(%Plug.Upload{} = upload) do
    config = Application.get_env(:jutsu, :avatars)

    with :ok <- validate_file_size(upload, config[:max_file_size]),
         :ok <- validate_mime_type(upload, config[:allowed_mime_types]) do
      :ok
    end
  end

  defp validate_file_size(%{path: path}, max_size) do
    case File.stat(path) do
      {:ok, %{size: size}} when size <= max_size -> :ok
      {:ok, %{size: size}} -> {:error, "File too large: #{size} bytes (max: #{max_size})"}
      {:error, reason} -> {:error, reason}
    end
  end

  defp validate_mime_type(%{content_type: content_type}, allowed_types) do
    if content_type in allowed_types do
      :ok
    else
      {:error, "Invalid file type: #{content_type}"}
    end
  end

  defp cleanup_temp_files(processed_images) do
    Enum.each(processed_images, fn {_size, path} ->
      File.rm(path)
    end)

    :ok
  end
end
