# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Jutsu is a Phoenix/Elixir backend for a Git/Jujutsu repository hosting platform with RBAC (Role-Based Access Control). The application exposes Git HTTP smart protocol endpoints compatible with both Git and Jujutsu (jj) clients, plus a REST API for repository and user management.

## Development Commands

### Setup
```bash
mix setup                        # Install deps + create DB + migrate + seed
mix deps.get                     # Install dependencies only
mix ecto.setup                   # Create DB + migrate + seed
mix ecto.reset                   # Drop + recreate + migrate + seed
```

### Running the Server
```bash
mix phx.server                   # Start Phoenix server (http://localhost:4000)
iex -S mix phx.server           # Start with interactive shell
```

### Database
```bash
mix ecto.create                  # Create database
mix ecto.migrate                 # Run migrations
mix ecto.rollback                # Rollback last migration
mix ecto.rollback --step 3       # Rollback 3 migrations
mix ecto.gen.migration <name>    # Generate new migration
```

### Testing
```bash
mix test                         # Run all tests
mix test test/path/to/test.exs   # Run specific test file
mix test test/path/to/test.exs:42 # Run test at line 42
```

### OpenAPI
```bash
mix oas                          # Generate OpenAPI spec to priv/static/openapi.json
```

The spec is generated during Docker build and served at `/api/openapi.json` (system admin only, rate limited).

## Architecture

### Context Boundaries

The application follows Phoenix context patterns with clear domain boundaries:

- **`Jutsu.Accounts`** - User and team management
- **`Jutsu.Repos`** - Repository, branch, commit, file, pull request, and issue management
- **`Jutsu.RBAC`** - Role-based access control (roles, permissions, user_roles, role_permissions)
- **`Jutsu.Git.Storage`** - File system operations for bare Git repositories
- **`JutsuWeb.Auth.Guardian`** - JWT token generation and validation

### Git/Jujutsu Integration

The app exposes Git HTTP smart protocol endpoints at the root level:
- `GET /:owner/:repo_path/info/refs?service=git-upload-pack` (fetch)
- `GET /:owner/:repo_path/info/refs?service=git-receive-pack` (push)
- `POST /:owner/:repo_path/git-upload-pack` (fetch)
- `POST /:owner/:repo_path/git-receive-pack` (push)

Repositories are stored as bare Git repos on the filesystem:
- Default path: `priv/jj/repos` or configured via `JJ_REPOS_PATH` env var
- Structure: `{repos_root}/{owner}/{repo_name}.git`
- Initialized via `Jutsu.Git.Storage.init_bare/1` when repositories are created

### Authentication & Authorization

**Three authentication methods:**
1. **JWT Bearer tokens** - REST API (`Authorization: Bearer <token>`)
2. **Basic auth** - Git operations (username/email + password)
3. **No auth** - Public repo reads (if `allow_unauthenticated_fetch: true`)

**Authorization model:**
- Uses Bodyguard + custom `JutsuWeb.Plugs.Authorize` for policy enforcement
- Policies live in `JutsuWeb.Policies.*` (e.g., `RepoPolicy`)
- RBAC with scoped roles (system, repo, team levels)
- Repository visibility: `:public` or `:private`
- System admin role bypasses most permission checks

**Key authorization helpers:**
- `Jutsu.RBAC.user_has_role?/4` - Check if user has a specific role in a scope
- `Jutsu.RBAC.user_has_permission?/4` - Check permission via role_permissions
- `Jutsu.RBAC.user_is_repo_collaborator?/2` - Check collaborator status
- `Jutsu.RBAC.user_has_any_repo_role?/2` - Check any repo-scoped role

### Repository Creation Flow

When creating a repository (`Jutsu.Repos.create_repository/1`):
1. Insert repository record into DB (via `Ecto.Multi`)
2. Initialize bare Git repo on filesystem (`Jutsu.Git.Storage.init_bare/1`)
3. Grant owner "maintainer" role for the repository scope
4. Transaction ensures all-or-nothing success

### Pagination Pattern

All list endpoints use cursor-based pagination via `Jutsu.Pagination`:
- `cap_limit/3` - Enforce max/default limits
- `encode_cursor/1` - Base64 encode cursor (inserted_at + id)
- `decode_cursor/1` - Decode cursor from request params

Pattern: Query limit+1 records, if more exist, trim to limit and return cursor to last item.

### Router Pipelines

- **`:api`** - JSON parsing + OpenAPI spec injection
- **`:api_auth`** - JWT verification + load current_user
- **`:git`** - Custom auth for Git HTTP (Bearer or Basic) + rate limiting

### Rate Limiting

Hammer-based rate limiting using Redis/Valkey:
- **Git unauthenticated fetch**: 60 requests/minute per IP
- **Git authenticated fetch**: 300 requests/minute per user
- **Git push operations**: 100 requests/minute per user
- **OpenAPI spec**: 10 requests/minute per IP

Returns `429 Too Many Requests` with `Retry-After` header when limit exceeded.

## Configuration

Key environment variables (see `config/config.exs` and `config/runtime.exs`):
- `JJ_REPOS_PATH` - Repository storage path (default: `jj/repos`)
- `JWT_ISSUER` - JWT issuer claim (default: `jutsu`)
- `JWT_SECRET` - JWT signing secret (required in production)
- `DATABASE_URL` - Postgres connection string
- `SECRET_KEY_BASE` - Phoenix secret key base
- `REDIS_HOST` - Redis/Valkey host (default: `localhost`)
- `REDIS_PORT` - Redis/Valkey port (default: `6379`)

## Database Schema Notes

- Uses binary UUIDs (`:binary_id`) for all primary keys
- Timestamps are `:utc_datetime`
- Repository `url` field format: `owner/repo-name` (used for Git clone URLs)
- Repositories have polymorphic owners: `owner_user_id` OR `owner_team_id`
- RepositoryCollaborator uses polymorphic subjects: user or team
- RBAC roles are scoped: `scope_type` (system/repo/team) + `scope_id`

## Testing

Tests are organized by context:
- `test/jutsu/` - Context tests (Accounts, Repos, RBAC)
- `test/jutsu_web/` - Controller and integration tests
- `test/support/` - Test helpers, fixtures, data case

Test database is automatically created and migrated when running tests (see `test` alias in `mix.exs`).

## Common Patterns

### Adding New Resources

1. Generate schema: `mix phx.gen.context ContextName ResourceName resources field:type`
2. Add to router under `/api` scope with `:api_auth` pipeline
3. Implement policy in `JutsuWeb.Policies.*Policy`
4. Use `JutsuWeb.Plugs.Authorize` in controller actions
5. Add OpenAPI specs using `OpenApiSpex.ControllerSpecs`
6. Add pagination if listing resources (use `Jutsu.Pagination` helpers)

### Working with Policies

Controllers use `JutsuWeb.Plugs.Authorize` to enforce policies:
```elixir
conn = JutsuWeb.Plugs.Authorize.call(
  conn,
  action: :read_repository,
  policy: JutsuWeb.Policies.RepoPolicy,
  load: :repo_by_id_param
)
```

The loaded resource is available in `conn.assigns[:auth_target]`.

### Visibility Filtering

Use `*_visible_to_user/2` functions to filter resources by user permissions:
- `Repos.list_repositories_visible_to_user/2`
- `Repos.list_branches_visible_to_user/3`
- `Repos.list_files_visible_to_user/3`

These respect public visibility, role assignments, and collaborator status.

## Code Style

Add comments sparingly. Focus on why something is done, especially for complex logic, rather than what is done. Only add high-value comments if necessary for clarity or if requested. Do not edit comments separate from the code being changed. Never use comments to communicate changes or describe work being done. Never use emojis.

Write simple, clean, maintainable, production-ready code. When helping with issues, provide causes and steps to find a solution rather than full solutions unless specifically asked.
