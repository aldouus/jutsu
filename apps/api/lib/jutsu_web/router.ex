defmodule JutsuWeb.Router do
  use JutsuWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
    plug Oaskit.Plugs.SpecProvider, spec: JutsuWeb.ApiSpec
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

  pipeline :auth_login_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :login
  end

  pipeline :auth_register_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :register
  end

  pipeline :auth_password_reset_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :password_reset_request
  end

  pipeline :auth_email_verify_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :email_verification_resend
  end

  pipeline :auth_2fa_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :two_factor_verify
  end

  pipeline :openapi_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :openapi_access
  end

  scope "/api", JutsuWeb do
    pipe_through :api
    get "/health", HealthController, :index
    get "/health/ping", HealthController, :ping

    # Public auth endpoints with rate limiting
    scope "/auth" do
      pipe_through [:auth_login_rate_limit]
      post "/login", AuthController, :login
    end

    scope "/auth" do
      pipe_through [:auth_register_rate_limit]
      post "/register", AuthController, :register
    end

    post "/auth/refresh", AuthController, :refresh

    get "/users/username/:username", UserController, :show_by_username
    get "/users/:owner/repositories", RepositoryController, :list_by_owner
    get "/repositories/:owner/:name", RepositoryController, :show_by_url
    get "/repositories/id/:repository_id/commits", CommitController, :list_by_public_repository
    get "/repositories/id/:repository_id/commits/:change_id", CommitController, :show_by_change_id
    get "/repositories/id/:repository_id/commits/:change_id/diff", CommitDiffController, :show_public
    get "/commits/:id/diff", CommitDiffController, :show

    scope "/auth/email" do
      pipe_through [:auth_email_verify_rate_limit]
      post "/verify/request", AuthController, :request_email_verification
    end

    get "/auth/email/verify/:token", AuthController, :verify_email

    scope "/auth/password" do
      pipe_through [:auth_password_reset_rate_limit]
      post "/reset/request", AuthController, :request_password_reset
    end

    post "/auth/password/reset", AuthController, :reset_password

    scope "/auth/2fa" do
      pipe_through [:auth_2fa_rate_limit]
      post "/verify", AuthController, :verify_2fa
    end

    scope "/" do
      pipe_through [:openapi_rate_limit, :api_auth]
      get "/openapi.json", OpenApiController, :show
    end

    # Protected auth endpoints
    pipe_through [:api_auth]
    get "/auth/me", AuthController, :me
    post "/auth/logout", AuthController, :logout
    post "/auth/revoke", AuthController, :revoke

    # 2FA setup/management (protected)
    post "/auth/2fa/setup", AuthController, :setup_2fa
    post "/auth/2fa/enable", AuthController, :enable_2fa
    post "/auth/2fa/disable", AuthController, :disable_2fa
    # Use custom resource routes to avoid PATCH/PUT duplication
    # Only PATCH is used for updates (not PUT) to prevent duplicate OpenAPI operation IDs
    scope "/users" do
      get "/", UserController, :index
      post "/", UserController, :create
      get "/:id", UserController, :show
      patch "/:id", UserController, :update
      delete "/:id", UserController, :delete

      post "/:id/avatar", UserAvatarController, :upload
      delete "/:id/avatar", UserAvatarController, :delete
    end

    scope "/teams" do
      get "/", TeamController, :index
      post "/", TeamController, :create
      get "/:id", TeamController, :show
      patch "/:id", TeamController, :update
      delete "/:id", TeamController, :delete

      post "/:id/avatar", TeamAvatarController, :upload
      delete "/:id/avatar", TeamAvatarController, :delete
    end

    scope "/team_members" do
      get "/", TeamMemberController, :index
      post "/", TeamMemberController, :create
      get "/:id", TeamMemberController, :show
      patch "/:id", TeamMemberController, :update
      delete "/:id", TeamMemberController, :delete
    end

    scope "/roles" do
      get "/", RoleController, :index
      post "/", RoleController, :create
      get "/:id", RoleController, :show
      patch "/:id", RoleController, :update
      delete "/:id", RoleController, :delete
    end

    scope "/permissions" do
      get "/", PermissionController, :index
      post "/", PermissionController, :create
      get "/:id", PermissionController, :show
      patch "/:id", PermissionController, :update
      delete "/:id", PermissionController, :delete
    end

    scope "/role_permissions" do
      get "/", RolePermissionController, :index
      post "/", RolePermissionController, :create
      get "/:id", RolePermissionController, :show
      patch "/:id", RolePermissionController, :update
      delete "/:id", RolePermissionController, :delete
    end

    scope "/user_roles" do
      get "/", UserRoleController, :index
      post "/", UserRoleController, :create
      get "/:id", UserRoleController, :show
      patch "/:id", UserRoleController, :update
      delete "/:id", UserRoleController, :delete
    end

    scope "/repositories" do
      get "/", RepositoryController, :index
      post "/", RepositoryController, :create
      get "/:id", RepositoryController, :show
      patch "/:id", RepositoryController, :update
      delete "/:id", RepositoryController, :delete
    end

    scope "/repository_collaborators" do
      get "/", RepositoryCollaboratorController, :index
      post "/", RepositoryCollaboratorController, :create
      get "/:id", RepositoryCollaboratorController, :show
      patch "/:id", RepositoryCollaboratorController, :update
      delete "/:id", RepositoryCollaboratorController, :delete
    end

    scope "/branches" do
      get "/", BranchController, :index
      post "/", BranchController, :create
      get "/:id", BranchController, :show
      patch "/:id", BranchController, :update
      delete "/:id", BranchController, :delete
    end

    scope "/files" do
      get "/", FileController, :index
      post "/", FileController, :create
      get "/:id", FileController, :show
      patch "/:id", FileController, :update
      delete "/:id", FileController, :delete
    end

    scope "/blobs" do
      get "/", BlobController, :index
      post "/", BlobController, :create
      get "/:id", BlobController, :show
      patch "/:id", BlobController, :update
      delete "/:id", BlobController, :delete
    end

    scope "/commits" do
      get "/", CommitController, :index
      post "/", CommitController, :create
      get "/:id", CommitController, :show
      patch "/:id", CommitController, :update
      delete "/:id", CommitController, :delete
    end

    scope "/commit_parents" do
      get "/", CommitParentController, :index
      post "/", CommitParentController, :create
      get "/:id", CommitParentController, :show
      patch "/:id", CommitParentController, :update
      delete "/:id", CommitParentController, :delete
    end

    scope "/commit_files" do
      get "/", CommitFileController, :index
      post "/", CommitFileController, :create
      get "/:id", CommitFileController, :show
      patch "/:id", CommitFileController, :update
      delete "/:id", CommitFileController, :delete
    end

    scope "/pull_requests" do
      get "/", PullRequestController, :index
      post "/", PullRequestController, :create
      get "/:id", PullRequestController, :show
      patch "/:id", PullRequestController, :update
      delete "/:id", PullRequestController, :delete
    end

    scope "/pull_request_assignees" do
      get "/", PullRequestAssigneeController, :index
      post "/", PullRequestAssigneeController, :create
      get "/:id", PullRequestAssigneeController, :show
      patch "/:id", PullRequestAssigneeController, :update
      delete "/:id", PullRequestAssigneeController, :delete
    end

    scope "/pull_request_reviews" do
      get "/", PullRequestReviewController, :index
      post "/", PullRequestReviewController, :create
      get "/:id", PullRequestReviewController, :show
      patch "/:id", PullRequestReviewController, :update
      delete "/:id", PullRequestReviewController, :delete
    end

    scope "/issues" do
      get "/", IssueController, :index
      post "/", IssueController, :create
      get "/:id", IssueController, :show
      patch "/:id", IssueController, :update
      delete "/:id", IssueController, :delete
    end

    scope "/issue_assignees" do
      get "/", IssueAssigneeController, :index
      post "/", IssueAssigneeController, :create
      get "/:id", IssueAssigneeController, :show
      patch "/:id", IssueAssigneeController, :update
      delete "/:id", IssueAssigneeController, :delete
    end
  end

  scope "/api", JutsuWeb do
    pipe_through :api
    match :*, "/*path", ErrorController, :not_found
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
