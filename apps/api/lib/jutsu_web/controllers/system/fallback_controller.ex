defmodule JutsuWeb.FallbackController do
  @moduledoc """
  Translates controller action results into valid `Plug.Conn` responses.

  See `Phoenix.Controller.action_fallback/1` for more details.
  """
  use JutsuWeb, :controller

  def call(_conn, {:halt, %Plug.Conn{} = halted}), do: halted

  # This clause handles errors returned by Ecto's insert/update/delete.
  def call(conn, {:error, %Ecto.Changeset{} = changeset}) do
    conn
    |> put_status(:unprocessable_entity)
    |> put_view(json: JutsuWeb.ChangesetJSON)
    |> render(:error, changeset: changeset)
  end

  # This clause is an example of how to handle resources that cannot be found.
  def call(conn, {:error, :not_found}) do
    conn
    |> put_status(:not_found)
    |> put_view(json: JutsuWeb.ErrorJSON)
    |> render(:"404")
  end

  def call(conn, {:error, :forbidden}) do
    conn
    |> put_status(:forbidden)
    |> put_view(json: JutsuWeb.ErrorJSON)
    |> render(:"403")
  end

  def call(conn, {:error, reason}) when reason in [:invalid_url, :path_escape] do
    conn
    |> put_status(:unprocessable_entity)
    |> json(%{error: "invalid repository url"})
  end

  def call(conn, {:error, :invalid_github_url}) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "Invalid GitHub URL. Expected format: https://github.com/owner/repo"})
  end

  def call(conn, {:error, :github_repo_not_found}) do
    conn
    |> put_status(:not_found)
    |> json(%{error: "GitHub repository not found"})
  end

  def call(conn, {:error, :invalid_github_token}) do
    conn
    |> put_status(:unauthorized)
    |> json(%{error: "Invalid GitHub token"})
  end

  def call(conn, {:error, :github_access_denied}) do
    conn
    |> put_status(:forbidden)
    |> json(%{
      error:
        "Access denied to GitHub repository. A valid token may be required for private repos."
    })
  end

  # Generic error fallback
  def call(conn, {:error, reason}) do
    conn
    |> put_status(:internal_server_error)
    |> put_view(json: JutsuWeb.ErrorJSON)
    |> render(:"500", reason: inspect(reason))
  end
end
