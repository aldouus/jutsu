defmodule JutsuWeb.Router do
  use JutsuWeb, :router
  alias OpenApiSpex.Plug.{PutApiSpec, RenderSpec}

  pipeline :api do
    plug :accepts, ["json"]
    plug PutApiSpec, module: JutsuWeb.ApiSpec
  end

  pipeline :git do
    plug JutsuWeb.Plugs.GitAuth
    plug JutsuWeb.Plugs.GitRateLimit
  end

  pipeline :api_auth do
    plug Guardian.Plug.Pipeline,
      module: JutsuWeb.Auth.Guardian,
      error_handler: JutsuWeb.AuthErrorHandler

    plug Guardian.Plug.VerifyHeader, scheme: "Bearer"
    plug Guardian.Plug.EnsureAuthenticated
    plug Guardian.Plug.LoadResource
    plug :put_current_user
  end

  scope "/api" do
    pipe_through :api
    get "/openapi.json", RenderSpec, []
  end

  scope "/api", JutsuWeb do
    pipe_through :api
    get "/health", HealthController, :index
    get "/health/ping", HealthController, :ping
    post "/auth/login", AuthController, :login
    post "/auth/register", AuthController, :register

    pipe_through [:api_auth]
    resources "/users", UserController, except: [:new, :edit]
    resources "/teams", TeamController, except: [:new, :edit]
    resources "/team_members", TeamMemberController, except: [:new, :edit]
    resources "/roles", RoleController, except: [:new, :edit]
    resources "/permissions", PermissionController, except: [:new, :edit]
    resources "/role_permissions", RolePermissionController, except: [:new, :edit]
    resources "/user_roles", UserRoleController, except: [:new, :edit]
    resources "/repositories", RepositoryController, except: [:new, :edit]
    resources "/repository_collaborators", RepositoryCollaboratorController, except: [:new, :edit]
    resources "/branches", BranchController, except: [:new, :edit]
    resources "/files", FileController, except: [:new, :edit]
    resources "/blobs", BlobController, except: [:new, :edit]
    resources "/commits", CommitController, except: [:new, :edit]
    resources "/commit_parents", CommitParentController, except: [:new, :edit]
    resources "/commit_files", CommitFileController, except: [:new, :edit]
    resources "/pull_requests", PullRequestController, except: [:new, :edit]
    resources "/pull_request_assignees", PullRequestAssigneeController, except: [:new, :edit]
    resources "/pull_request_reviews", PullRequestReviewController, except: [:new, :edit]
    resources "/issues", IssueController, except: [:new, :edit]
    resources "/issue_assignees", IssueAssigneeController, except: [:new, :edit]
  end

  scope "/", JutsuWeb do
    pipe_through :git

    # Single catch-all route for all Git HTTP requests
    # git-http-backend handles info/refs, git-upload-pack, git-receive-pack, etc.
    match :*, "/:owner/:repo_path/*path", GitHTTPController, :handle
  end

  defp put_current_user(conn, _opts) do
    case Guardian.Plug.current_resource(conn) do
      nil -> conn
      user -> Plug.Conn.assign(conn, :current_user, user)
    end
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:jutsu, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      live_dashboard "/dashboard", metrics: JutsuWeb.Telemetry

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
