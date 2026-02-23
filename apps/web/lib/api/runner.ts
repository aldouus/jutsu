import { Effect } from "effect";
import { decodeJwt } from "jose";
import type createClient from "openapi-fetch";
import { type ApiPaths, makeApiLayer, request } from "@/lib/api/client";
import { getAccessToken } from "@/lib/auth/cookies";
import {
  getBaseUrl,
  getCfAccessHeaders,
  getJsonHeaders,
} from "@/lib/auth/headers";
import { getAuthHeaders } from "@/lib/auth/server";

/**
 * Resolves a non-expired access token for read-only requests.
 * Decodes (without signature verification) to check expiry only.
 * Returns null if missing or expired, so the backend's :api_auth_optional
 * pipeline sees an anonymous request instead of returning 401.
 */
const getReadToken = Effect.gen(function* () {
  const rawToken = yield* getAccessToken;
  if (!rawToken) return null;

  try {
    const payload = decodeJwt(rawToken);
    const exp = payload.exp as number | undefined;
    if (!exp) return null;
    const now = Math.floor(Date.now() / 1000);
    if (exp <= now) return null;
    return rawToken;
  } catch {
    return null;
  }
});

export const getLiveApi = Effect.gen(function* () {
  const headers = yield* getAuthHeaders;
  return makeApiLayer({ baseUrl: getBaseUrl(), headers });
});

export const getPublicApi = () =>
  makeApiLayer({ baseUrl: getBaseUrl(), headers: getJsonHeaders() });

/**
 * Builds an API layer for read-only endpoints on :api_auth_optional pipelines.
 * Checks token expiry — expired tokens are omitted so the backend treats the
 * request as anonymous rather than returning 401.
 */
const getReadApi = Effect.gen(function* () {
  const token = yield* getReadToken;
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
 * Checks token expiry — expired tokens are omitted so the backend
 * treats the request as anonymous.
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
 * Returns read-only headers (non-expired token or anonymous).
 * For endpoints that return non-JSON responses (e.g. text/plain)
 * and need a direct fetch instead of the openapi-fetch client.
 */
export const getReadHeaders = Effect.gen(function* () {
  const token = yield* getReadToken;
  const headers: Record<string, string> = { ...getCfAccessHeaders() };
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }
  return headers;
});
