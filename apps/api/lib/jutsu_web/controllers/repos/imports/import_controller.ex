defmodule JutsuWeb.ImportController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.Repository
  alias Jutsu.GitHub.Client, as: GitHub

  action_fallback JutsuWeb.FallbackController

  tags ["imports"]

  operation :create,
    operation_id: "import_repository",
    summary: "Import a GitHub repository",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              github_url: %{type: :string, description: "GitHub repository URL (e.g. https://github.com/owner/repo)"},
              name: %{type: :string, description: "Repository name (defaults to GitHub repo name)"},
              visibility: %{type: :string, enum: ["public", "private"], description: "Defaults to GitHub repo visibility"},
              token: %{type: :string, description: "GitHub personal access token (required for private repos)"},
              import_issues: %{type: :boolean, description: "Import issues (default true)"},
              import_pull_requests: %{type: :boolean, description: "Import pull requests (default true)"}
            },
            required: [:github_url]
          }
        ]
      }
    ],
    responses: [
      accepted: [
        description: "Import started",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{
                  type: :object,
                  properties: %{
                    id: %{type: :string, format: :uuid},
                    name: %{type: :string},
                    url: %{type: :string},
                    visibility: %{type: :string},
                    imported_from_url: %{type: :string},
                    import_status: %{type: :string}
                  }
                }
              }
            }
          ]
        }
      ],
      bad_request: [description: "Invalid GitHub URL or repository not found"],
      unprocessable_entity: [description: "Validation error"]
    ]

  def create(conn, params) do
    current_user = conn.assigns[:current_user]
    import_params = Map.get(params, "import", params)

    github_url = import_params["github_url"]
    token = import_params["token"]

    with {:ok, {github_owner, github_repo}} <- parse_github_url(github_url),
         :ok <- validate_github_repo(github_owner, github_repo, token) do
      repo_name = import_params["name"] || github_repo
      url = current_user.username <> "/" <> repo_name

      visibility =
        case import_params["visibility"] do
          v when v in ["public", "private"] -> v
          _ -> "public"
        end

      repo_attrs = %{
        "name" => repo_name,
        "url" => url,
        "visibility" => visibility,
        "owner_user_id" => current_user.id,
        "imported_from_url" => github_url,
        "import_status" => "pending"
      }

      with {:ok, %Repository{} = repository} <- Repos.create_repository(repo_attrs) do
        job_args = %{
          "repository_id" => repository.id,
          "github_owner" => github_owner,
          "github_repo" => github_repo,
          "repo_url" => url,
          "token" => token,
          "import_issues" => Map.get(import_params, "import_issues", true),
          "import_prs" => Map.get(import_params, "import_pull_requests", true)
        }

        Jutsu.Imports.GithubImportWorker.new(job_args)
        |> Oban.insert()

        conn
        |> put_status(:accepted)
        |> json(%{
          data: %{
            id: repository.id,
            name: repository.name,
            url: repository.url,
            visibility: repository.visibility,
            imported_from_url: repository.imported_from_url,
            import_status: repository.import_status
          }
        })
      end
    end
  end

  defp parse_github_url(url) when is_binary(url) do
    uri = URI.parse(url)

    case uri do
      %URI{host: host, path: path} when host in ["github.com", "www.github.com"] and is_binary(path) ->
        path = String.trim_trailing(path, ".git")

        case String.split(String.trim_leading(path, "/"), "/", parts: 3) do
          [owner, repo] when owner != "" and repo != "" ->
            {:ok, {owner, repo}}

          _ ->
            {:error, :invalid_github_url}
        end

      _ ->
        {:error, :invalid_github_url}
    end
  end

  defp parse_github_url(_), do: {:error, :invalid_github_url}

  defp validate_github_repo(owner, repo, token) do
    case GitHub.get_repository(owner, repo, token) do
      {:ok, _data, _headers} ->
        :ok

      {:error, {:github_error, 404, _}} ->
        {:error, :github_repo_not_found}

      {:error, {:github_error, 401, _}} ->
        {:error, :invalid_github_token}

      {:error, {:github_error, 403, _}} ->
        {:error, :github_access_denied}

      {:error, reason} ->
        {:error, {:github_validation_failed, reason}}
    end
  end
end
