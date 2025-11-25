import { Effect } from "effect";
import type createClient from "openapi-fetch";
import { type ApiPaths, makeApiLayer, request } from "@/lib/api/client";

const LiveApi = makeApiLayer({
  baseUrl: process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api",
  headers: { "Content-Type": "application/json" },
});

export const query = <
  R extends { data?: unknown; error?: unknown; response: Response },
>(
  execute: (client: ReturnType<typeof createClient<ApiPaths>>) => Promise<R>,
) => Effect.runPromise(Effect.provide(request(execute), LiveApi));
