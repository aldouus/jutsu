defmodule JutsuWeb.AuthController do
  use JutsuWeb, :controller

  alias JutsuWeb.Auth.Guardian

  def login(conn, %{"email" => email, "password" => password}) do
    case Guardian.authenticate(email, password) do
      {:ok, user, token} -> json(conn, %{token: token, user_id: user.id})
      {:error, _} -> conn |> put_status(:unauthorized) |> json(%{error: "invalid_credentials"})
    end
  end
end
