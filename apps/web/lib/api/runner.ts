import { Effect } from "effect";
import { cookies } from "next/headers";
import type createClient from "openapi-fetch";
import { type ApiPaths, makeApiLayer, request } from "@/lib/api/client";

async function getAuthHeaders() {
  const cookieStore = await cookies();
  const token = cookieStore.get("jutsu-auth-token")?.value;

  const headers: Record<string, string> = {
    "Content-Type": "application/json",
  };

  if (process.env.CF_ACCESS_CLIENT_ID && process.env.CF_ACCESS_CLIENT_SECRET) {
    headers["CF-Access-Client-Id"] = process.env.CF_ACCESS_CLIENT_ID;
    headers["CF-Access-Client-Secret"] = process.env.CF_ACCESS_CLIENT_SECRET;
  }

  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  return headers;
}

export async function getLiveApi() {
  const headers = await getAuthHeaders();
  return makeApiLayer({
    baseUrl: process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api",
    headers,
  });
}

export const query = async <
  R extends { data?: unknown; error?: unknown; response: Response },
>(
  execute: (client: ReturnType<typeof createClient<ApiPaths>>) => Promise<R>,
) => {
  const LiveApi = await getLiveApi();
  return Effect.runPromise(Effect.provide(request(execute), LiveApi));
};
