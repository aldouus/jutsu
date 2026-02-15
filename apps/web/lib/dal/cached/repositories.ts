import "server-only";
import { Effect } from "effect";
import { cacheLife, cacheTag } from "next/cache";
import { publicQuery } from "@/lib/api/runner";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";

export async function getCachedRepositories() {
  "use cache";
  cacheLife("minutes");
  cacheTag("repositories");

  type Repo = {
    id?: string;
    name?: string;
    description?: string;
    url?: string;
    visibility?: "public" | "private";
    stars_count?: number;
    inserted_at?: string;
    updated_at?: string;
  };

  const result = await Effect.runPromise(
    publicQuery((client) => client.GET("/repositories")).pipe(
      Effect.map((response) => ({
        data: (response?.data ?? []) as Repo[],
        error: null as string | null,
      })),
      Effect.catchAll((e) =>
        Effect.succeed({ data: [] as Repo[], error: String(e) }),
      ),
    ),
  );

  return result;
}

export async function getCachedRepositoryBySlug(owner: string, name: string) {
  "use cache";
  cacheLife("minutes");
  cacheTag(`repo-${owner}-${name}`);

  const result = await Effect.runPromise(
    publicQuery((client) =>
      client.GET("/repositories/{owner}/{name}", {
        params: { path: { owner, name } },
      }),
    ).pipe(
      Effect.map((response) => {
        const repo =
          response && typeof response === "object" && "data" in response
            ? (response.data as typeof response)
            : response;
        return { data: repo ?? null, error: null };
      }),
      Effect.catchAll((e) => Effect.succeed({ data: null, error: String(e) })),
    ),
  );

  return result;
}

export async function resolveRepositoryBySlug(owner: string, name: string) {
  const cached = await getCachedRepositoryBySlug(owner, name);
  if (cached.data && !cached.error) return cached;

  const result = await Effect.runPromise(
    getRepositoryBySlug(owner, name).pipe(
      Effect.map((data) => ({
        data: data as NonNullable<(typeof cached)["data"]>,
        error: null as string | null,
      })),
      Effect.catchAll((e) =>
        Effect.succeed({
          data: null as (typeof cached)["data"],
          error: String(e),
        }),
      ),
    ),
  );

  return result;
}
