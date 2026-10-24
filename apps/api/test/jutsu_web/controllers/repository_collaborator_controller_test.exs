defmodule JutsuWeb.RepositoryCollaboratorControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.RepositoryCollaborator

  setup %{conn: conn} do
    user = user_fixture()
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)
    repository = repository_fixture(%{owner_user_id: user.id})

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, repository: repository}
  end

  describe "index" do
    test "lists all repository_collaborators", %{conn: conn, repository: repo} do
      conn = get(conn, ~p"/api/repository_collaborators?repository_id=#{repo.id}")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create repository_collaborator" do
    test "renders repository_collaborator when data is valid", %{conn: conn, repository: repo} do
      role = Jutsu.RBACFixtures.role_fixture(%{scope: "repo"})

      create_attrs = %{
        repository_id: repo.id,
        role_id: role.id,
        subject_type: "user",
        subject_id: "7488a646-e31f-11e4-aace-600308960662",
        granted_at: "2025-09-15T14:13:00.000000Z"
      }

      conn = post(conn, ~p"/api/repository_collaborators", create_attrs)

      assert %{
               "id" => _id,
               "repository_id" => repo_id,
               "role_id" => role_id,
               "subject_type" => "user",
               "subject_id" => "7488a646-e31f-11e4-aace-600308960662"
             } = json_response(conn, 201)["data"]

      assert repo_id == repo.id
      assert role_id == role.id
    end

    test "outsider cannot insert a collaborator", %{repository: repo} do
      outsider = user_fixture()
      {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(outsider)
      role = Jutsu.RBACFixtures.role_fixture(%{scope: "repo"})
      before = Jutsu.Repo.aggregate(RepositoryCollaborator, :count, :id)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("content-type", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")
        |> post(~p"/api/repository_collaborators", %{
          repository_id: repo.id,
          role_id: role.id,
          subject_type: "user",
          subject_id: outsider.id,
          granted_at: "2025-09-15T14:13:00.000000Z"
        })

      assert json_response(conn, 403)["error"] == "forbidden"
      assert Jutsu.Repo.aggregate(RepositoryCollaborator, :count, :id) == before
    end

    test "renders errors when data is invalid", %{conn: conn, repository: repo} do
      invalid_attrs = %{
        repository_id: repo.id,
        subject_type: nil,
        subject_id: nil,
        granted_at: nil
      }

      conn = post(conn, ~p"/api/repository_collaborators", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update repository_collaborator" do
    setup %{repository: repo} do
      collaborator = repository_collaborator_fixture(%{repository_id: repo.id})
      %{repository_collaborator: collaborator}
    end

    test "renders repository_collaborator when data is valid", %{
      conn: conn,
      repository_collaborator: %RepositoryCollaborator{id: id} = collaborator
    } do
      update_attrs = %{
        subject_type: "team",
        subject_id: "7488a646-e31f-11e4-aace-600308960668",
        granted_at: "2025-09-16T14:13:00.000000Z"
      }

      conn = patch(conn, ~p"/api/repository_collaborators/#{collaborator}", update_attrs)

      assert %{
               "id" => ^id,
               "subject_type" => "user",
               "subject_id" => "7488a646-e31f-11e4-aace-600308960662",
               "granted_at" => "2025-09-16T14:13:00.000000Z"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{
      conn: conn,
      repository_collaborator: collaborator
    } do
      invalid_attrs = %{subject_type: nil, subject_id: nil, granted_at: nil}

      conn = patch(conn, ~p"/api/repository_collaborators/#{collaborator}", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete repository_collaborator" do
    setup %{repository: repo} do
      collaborator = repository_collaborator_fixture(%{repository_id: repo.id})
      %{repository_collaborator: collaborator}
    end

    test "deletes chosen repository_collaborator", %{
      conn: conn,
      repository_collaborator: collaborator,
      token: token
    } do
      conn = delete(conn, ~p"/api/repository_collaborators/#{collaborator}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/repository_collaborators/#{collaborator}")
      end
    end
  end
end
