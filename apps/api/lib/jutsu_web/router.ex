defmodule JutsuWeb.Router do
  use JutsuWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
    plug :fetch_cookies
    plug JutsuWeb.Plugs.CookieAuth
    plug JutsuWeb.Plugs.IpRateLimit
    plug Oaskit.Plugs.SpecProvider, spec: JutsuWeb.ApiSpec
  end

  pipeline :git do
    plug JutsuWeb.Plugs.GitRateLimit
    plug JutsuWeb.Plugs.GitAuth
  end

  pipeline :api_logout do
    plug Guardian.Plug.Pipeline,
      module: JutsuWeb.Auth.Guardian,
      error_handler: JutsuWeb.AuthErrorHandler

    plug Guardian.Plug.VerifyHeader,
      scheme: "Bearer",
      allow_blank: true,
      claims: %{"typ" => "access"}
  end

  pipeline :api_auth do
    plug Guardian.Plug.Pipeline,
      module: JutsuWeb.Auth.Guardian,
      error_handler: JutsuWeb.AuthErrorHandler

    plug Guardian.Plug.VerifyHeader, scheme: "Bearer", claims: %{"typ" => "access"}
    plug Guardian.Plug.EnsureAuthenticated
    plug Guardian.Plug.LoadResource
    plug :put_current_user
  end

  pipeline :api_auth_optional do
    plug Guardian.Plug.Pipeline,
      module: JutsuWeb.Auth.Guardian,
      error_handler: JutsuWeb.AuthErrorHandler

    plug Guardian.Plug.VerifyHeader,
      scheme: "Bearer",
      allow_blank: true,
      claims: %{"typ" => "access"}

    plug Guardian.Plug.LoadResource, allow_blank: true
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

  pipeline :auth_refresh_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :refresh
  end

  pipeline :auth_password_reset_exec_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :password_reset
  end

  pipeline :openapi_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :openapi_access
  end

  pipeline :api_list_rate_limit do
    plug JutsuWeb.Plugs.AuthRateLimit, action: :api_list
  end

  pipeline :actions_rpc do
    plug JutsuWeb.Plugs.ActionsRpcRateLimit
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

    scope "/auth" do
      pipe_through [:auth_refresh_rate_limit]
      post "/refresh", AuthController, :refresh
    end

    get "/users/username/:username", UserController, :show_by_username
    get "/users/:id", UserController, :show_public_by_id

    scope "/users/username/:username" do
      pipe_through [:api_auth_optional]
      get "/contributions", ContributionController, :show
    end

    scope "/repositories/:owner/:name" do
      pipe_through [:api_auth_optional]
      get "/", RepositoryController, :show_by_url
    end

    scope "/repositories" do
      pipe_through [:api_auth_optional, :api_list_rate_limit]
      get "/", RepositoryController, :index
    end

    scope "/bookmarks" do
      pipe_through [:api_auth_optional, :api_list_rate_limit]
      get "/", BookmarkController, :index
      get "/:id", BookmarkController, :show
    end

    scope "/commits" do
      pipe_through [:api_auth_optional, :api_list_rate_limit]
      get "/", CommitController, :index
      get "/:id/diff", CommitDiffController, :show
      get "/:id", CommitController, :show
    end

    scope "/files" do
      pipe_through [:api_auth_optional, :api_list_rate_limit]
      get "/", FileController, :index
      get "/tree", FileController, :tree
      get "/content", FileController, :content
      get "/:id", FileController, :show
    end

    scope "/commit_files" do
      pipe_through [:api_auth_optional, :api_list_rate_limit]
      get "/", CommitFileController, :index
      get "/:id", CommitFileController, :show
    end

    scope "/auth/email" do
      pipe_through [:auth_email_verify_rate_limit]
      post "/verify/request", AuthController, :request_email_verification
    end

    get "/auth/email/verify/:token", AuthController, :verify_email
    get "/auth/emails/verify/:token", UserEmailController, :verify

    scope "/auth/password" do
      pipe_through [:auth_password_reset_rate_limit]
      post "/reset/request", AuthController, :request_password_reset
    end

    scope "/auth/password" do
      pipe_through [:auth_password_reset_exec_rate_limit]
      post "/reset", AuthController, :reset_password
    end

    scope "/auth/2fa" do
      pipe_through [:auth_2fa_rate_limit]
      post "/verify", AuthController, :verify_2fa
    end

    scope "/auth/passkeys" do
      pipe_through [:auth_2fa_rate_limit]
      post "/authenticate/options", PasskeyController, :authenticate_options
      post "/authenticate/verify", PasskeyController, :authenticate_verify
    end

    scope "/" do
      pipe_through [:openapi_rate_limit, :api_auth]
      get "/openapi.json", OpenApiController, :show
    end

    scope "/pull_requests" do
      pipe_through [:api_auth_optional, :api_list_rate_limit]
      get "/", PullRequestController, :index
      get "/:id", PullRequestController, :show
      get "/:id/commits", PullRequestController, :commits
      get "/:id/files", PullRequestController, :files
      get "/:id/diff", PullRequestController, :file_diff
    end

    scope "/auth" do
      pipe_through [:api_logout]
      post "/logout", AuthController, :logout
    end

    # Protected auth endpoints
    pipe_through [:api_auth]
    get "/auth/me", AuthController, :me
    post "/auth/revoke", AuthController, :revoke

    # 2FA setup/management (protected)
    post "/auth/2fa/setup", AuthController, :setup_2fa
    post "/auth/2fa/enable", AuthController, :enable_2fa
    post "/auth/2fa/disable", AuthController, :disable_2fa

    # Passkey management (protected)
    post "/auth/passkeys/register/options", PasskeyController, :register_options
    post "/auth/passkeys/register/verify", PasskeyController, :register_verify
    get "/auth/passkeys", PasskeyController, :index
    patch "/auth/passkeys/:id", PasskeyController, :update
    delete "/auth/passkeys/:id", PasskeyController, :delete

    # SSH key management (protected)
    get "/auth/ssh-keys", SSHKeyController, :index
    post "/auth/ssh-keys", SSHKeyController, :create
    delete "/auth/ssh-keys/:id", SSHKeyController, :delete

    # Email management (protected)
    get "/auth/emails", UserEmailController, :index
    post "/auth/emails", UserEmailController, :create
    delete "/auth/emails/:id", UserEmailController, :delete
    post "/auth/emails/:id/resend", UserEmailController, :resend_verification
    patch "/auth/emails/:id/primary", UserEmailController, :set_primary
    # Use custom resource routes to avoid PATCH/PUT duplication
    # Only PATCH is used for updates (not PUT) to prevent duplicate OpenAPI operation IDs
    scope "/users" do
      get "/", UserController, :index
      post "/", UserController, :create
      patch "/:id", UserController, :update
      delete "/:id", UserController, :delete
      post "/:id/avatar", UserAvatarController, :upload
      delete "/:id/avatar", UserAvatarController, :delete
      get "/:user_id/preferences", UserPreferenceController, :show
      patch "/:user_id/preferences", UserPreferenceController, :update
    end

    scope "/teams" do
      get "/", TeamController, :index
      post "/", TeamController, :create
      get "/:id", TeamController, :show
      patch "/:id", TeamController, :update
      delete "/:id", TeamController, :delete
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

    post "/repositories/import", ImportController, :create

    scope "/repositories" do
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

    scope "/bookmarks" do
      post "/", BookmarkController, :create
      patch "/:id", BookmarkController, :update
      delete "/:id", BookmarkController, :delete
    end

    scope "/files" do
      post "/", FileController, :create
      patch "/:id", FileController, :update
      delete "/:id", FileController, :delete
    end

    scope "/blobs" do
      get "/", BlobController, :index
      post "/", BlobController, :create
      get "/:id/content", BlobController, :content
      get "/:id", BlobController, :show
      patch "/:id", BlobController, :update
      delete "/:id", BlobController, :delete
    end

    scope "/commits" do
      post "/", CommitController, :create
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
      post "/", CommitFileController, :create
      patch "/:id", CommitFileController, :update
      delete "/:id", CommitFileController, :delete
    end

    scope "/pull_requests" do
      post "/", PullRequestController, :create
      patch "/:id", PullRequestController, :update
      delete "/:id", PullRequestController, :delete
      post "/:id/merge", PullRequestController, :merge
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

    scope "/review_comments" do
      get "/", ReviewCommentController, :index
      post "/", ReviewCommentController, :create
      get "/:id", ReviewCommentController, :show
      patch "/:id", ReviewCommentController, :update
      delete "/:id", ReviewCommentController, :delete
    end

    scope "/reactions" do
      get "/", ReactionController, :index
      post "/", ReactionController, :create
      post "/toggle", ReactionController, :toggle
      delete "/:id", ReactionController, :delete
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

    scope "/repository_stars" do
      get "/", RepositoryStarController, :index
      get "/me", RepositoryStarController, :my_stars
      post "/", RepositoryStarController, :create
      get "/:id", RepositoryStarController, :show
      delete "/:id", RepositoryStarController, :delete
      delete "/repo/:repository_id", RepositoryStarController, :unstar_by_repo
    end

    scope "/actions" do
      get "/runs", ActionRunController, :index
      get "/runs/:id", ActionRunController, :show
      post "/runs/:id/rerun", ActionRunController, :rerun
      post "/runs/:id/cancel", ActionRunController, :cancel

      get "/runs/:run_id/tasks", ActionTaskController, :index
      get "/tasks/:id", ActionTaskController, :show
      get "/tasks/:id/logs", ActionTaskLogController, :index

      get "/runners", ActionRunnerController, :index
      post "/runners/registration-token", ActionRunnerController, :create_registration_token
      delete "/runners/:id", ActionRunnerController, :delete

      get "/secrets", ActionSecretController, :index
      post "/secrets", ActionSecretController, :create
      delete "/secrets/:name", ActionSecretController, :delete

      get "/variables", ActionVariableController, :index
      post "/variables", ActionVariableController, :create
      patch "/variables/:name", ActionVariableController, :update
      delete "/variables/:name", ActionVariableController, :delete
    end
  end

  # Connect-RPC for act_runner (before /api catch-all)
  scope "/api/actions" do
    pipe_through :actions_rpc
    match :post, "/*path", Jutsu.Actions.ConnectRPC.Handler, :call
  end

  scope "/api", JutsuWeb do
    pipe_through :api
    match :*, "/*path", ErrorController, :not_found
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  # Must be above the Git catch-all route to avoid matching /dev/* as a repo
  if Application.compile_env(:jutsu, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      live_dashboard "/dashboard", metrics: JutsuWeb.Telemetry

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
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
end
