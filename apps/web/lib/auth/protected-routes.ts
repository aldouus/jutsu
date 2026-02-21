// Auto-generated from openapi.json by scripts/generate-protected-routes.ts
// Do not edit manually - run 'bun generate:api' to regenerate

/**
 * API paths that require authentication (have security: [{"bearer": []}])
 * This is extracted from the backend's OpenAPI spec
 */
export const AUTHENTICATED_API_PATHS = [
  "/api/actions/runners",
  "/api/actions/runners/registration-token",
  "/api/actions/runners/{id}",
  "/api/actions/runs",
  "/api/actions/runs/{id}",
  "/api/actions/runs/{id}/cancel",
  "/api/actions/runs/{id}/rerun",
  "/api/actions/runs/{run_id}/tasks",
  "/api/actions/secrets",
  "/api/actions/secrets/{name}",
  "/api/actions/tasks/{id}",
  "/api/actions/tasks/{id}/logs",
  "/api/actions/variables",
  "/api/actions/variables/{name}",
  "/api/auth/2fa/disable",
  "/api/auth/2fa/enable",
  "/api/auth/2fa/setup",
  "/api/auth/emails",
  "/api/auth/emails/{id}",
  "/api/auth/emails/{id}/primary",
  "/api/auth/emails/{id}/resend",
  "/api/auth/me",
  "/api/auth/passkeys",
  "/api/auth/passkeys/register/options",
  "/api/auth/passkeys/register/verify",
  "/api/auth/passkeys/{id}",
  "/api/auth/ssh-keys",
  "/api/auth/ssh-keys/{id}",
  "/api/permissions",
  "/api/permissions/{id}",
  "/api/pull_requests/{id}/merge",
  "/api/repository_collaborators",
  "/api/repository_collaborators/{id}",
  "/api/repository_stars",
  "/api/repository_stars/me",
  "/api/repository_stars/repo/{repository_id}",
  "/api/repository_stars/{id}",
  "/api/team_members",
  "/api/team_members/{id}",
  "/api/teams",
  "/api/teams/{id}",
  "/api/users",
  "/api/users/{id}",
  "/api/users/{id}/avatar",
  "/api/users/{user_id}/preferences",
] as const;

/**
 * Frontend route prefixes that require authentication.
 * These are routes where an unauthenticated user should be redirected to login.
 *
 * The mapping is based on which pages make calls to authenticated API endpoints.
 * Update this list when adding new protected pages.
 */
export const PROTECTED_ROUTE_PREFIXES = [
  "/settings",
  "/new",
] as const;

/**
 * Check if a pathname requires authentication
 */
export function isProtectedRoute(pathname: string): boolean {
  return PROTECTED_ROUTE_PREFIXES.some((prefix) => pathname.startsWith(prefix));
}
