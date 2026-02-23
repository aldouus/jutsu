import { Effect } from "effect";
import type createClient from "openapi-fetch";
import { type ApiPaths, makeApiLayer, request } from "@/lib/api/client";
import { getAccessToken } from "@/lib/auth/cookies";
import {
  getBaseUrl,
  getCfAccessHeaders,
  getJsonHeaders,
} from "@/lib/auth/headers";
import { verifyAccessToken } from "@/lib/auth/jwt";
import { getAuthHeaders } from "@/lib/auth/server";

/**
 * Resolves a verified access token for read-only requests.
 * Returns null (anonymous) if the token is missing, expired, or invalid,
 * so the backend's :api_auth_optional pipeline continues without halting.
 */
const getVerifiedReadToken = Effect.gen(function* () {
  const rawToken = yield* getAccessToken;
  if (!rawToken) return null;

  return yield* verifyAccessToken(rawToken).pipe(
    Effect.map(() => rawToken),
    Effect.catchAll(() => Effect.succeed(null)),
  );
});

export const getLiveApi = Effect.gen(function* () {
  const headers = yield* getAuthHeaders;
  return makeApiLayer({ baseUrl: getBaseUrl(), headers });
});

export const getPublicApi = () =>
  makeApiLayer({ baseUrl: getBaseUrl(), headers: getJsonHeaders() });

/**
 * Builds an API layer for read-only endpoints on :api_auth_optional pipelines.
 * Verifies the token locally — expired or invalid tokens are omitted so the
 * backend treats the request as anonymous rather than returning 401.
 */
const getReadApi = Effect.gen(function* () {
  const token = yield* getVerifiedReadToken;
  const headers: Record<string, string> = getJsonHeaders();
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }
  return makeApiLayer({ baseUrl: getBaseUrl(), headers });
});

export const query = <
  R extends { data?: unknown; error?: unknown; response: Response },
>(
  execute: (client: ReturnType<typeof createClient<ApiPaths>>) => Promise<R>,
) =>
  Effect.gen(function* () {
    const LiveApi = yield* getLiveApi;
    return yield* Effect.provide(request(execute), LiveApi);
  });

export const publicQuery = <
  R extends { data?: unknown; error?: unknown; response: Response },
>(
  execute: (client: ReturnType<typeof createClient<ApiPaths>>) => Promise<R>,
) => Effect.provide(request(execute), getPublicApi());

/**
 * Query for read-only endpoints on :api_auth_optional pipelines.
 * Verifies the token locally — expired or invalid tokens are omitted
 * so the backend treats the request as anonymous.
 */
export const readQuery = <
  R extends { data?: unknown; error?: unknown; response: Response },
>(
  execute: (client: ReturnType<typeof createClient<ApiPaths>>) => Promise<R>,
) =>
  Effect.gen(function* () {
    const ReadApi = yield* getReadApi;
    return yield* Effect.provide(request(execute), ReadApi);
  });

/**
 * Returns read-only headers (verified token or anonymous).
 * For endpoints that return non-JSON responses (e.g. text/plain)
 * and need a direct fetch instead of the openapi-fetch client.
 */
export const getReadHeaders = Effect.gen(function* () {
  const token = yield* getVerifiedReadToken;
  const headers: Record<string, string> = { ...getCfAccessHeaders() };
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }
  return headers;
});
