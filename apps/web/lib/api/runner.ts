import { Effect } from "effect";
import type createClient from "openapi-fetch";
import { type ApiPaths, makeApiLayer, request } from "@/lib/api/client";
import { getCfAccessHeaders } from "@/lib/auth/headers";
import { getAuthHeaders } from "@/lib/auth/server";

export const getLiveApi = Effect.gen(function* () {
  const headers = yield* getAuthHeaders;
  return makeApiLayer({
    baseUrl:
      process.env.API_URL ||
      process.env.NEXT_PUBLIC_API_URL ||
      "http://jutsu.local/api",
    headers,
  });
});

export const getPublicApi = () =>
  makeApiLayer({
    baseUrl:
      process.env.API_URL ||
      process.env.NEXT_PUBLIC_API_URL ||
      "http://jutsu.local/api",
    headers: {
      "Content-Type": "application/json",
      ...getCfAccessHeaders(),
    },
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
