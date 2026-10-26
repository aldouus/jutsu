defmodule JutsuWeb.GitAccessTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  setup do
    prev = Application.get_env(:jutsu, :rate_limit)
    Application.put_env(:jutsu, :rate_limit, Keyword.put(prev || [], :disabled, true))
    on_exit(fn -> Application.put_env(:jutsu, :rate_limit, prev) end)
    :ok
  end

  test "anon dumb-http cannot read a private repo and patch cannot move it to a foreign owner" do
    owner = user_fixture(%{username: "alice#{System.unique_integer([:positive])}"})
    other = user_fixture(%{username: "mallory#{System.unique_integer([:positive])}"})
    {:ok, _user, owner_token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(owner)

    repo =
      repository_fixture(%{
        owner_user_id: owner.id,
        name: "secret-box",
        url: "#{owner.username}/secret-box",
        visibility: :private
      })

    old_path = Jutsu.Git.Storage.repo_path(repo.url)
    stolen = "#{other.username}/stolen"

    anon = get(build_conn(), "/#{owner.username}/secret-box.git/info/refs")
    assert anon.status == 401
    assert File.dir?(old_path)

    conn =
      build_conn()
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{owner_token}")
      |> patch(~p"/api/repositories/#{repo}", %{url: stolen, name: "stolen"})

    assert conn.status == 422
    assert Jutsu.Repos.get_repository!(repo.id).url == repo.url
    assert File.dir?(old_path)
    {:ok, stolen_path} = Jutsu.Git.Storage.safe_repo_path(stolen)
    refute File.dir?(stolen_path)
  end
end
