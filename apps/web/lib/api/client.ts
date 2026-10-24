import { Context, Data, Effect, Layer } from "effect";
import createClient, { type ClientOptions } from "openapi-fetch";
import type { paths } from "@/lib/api/generated/schema";

type StripPrefix<T, P extends string> = {
  [K in keyof T as K extends `${P}${infer Rest}` ? Rest : K]: T[K];
};

export type ApiPaths = StripPrefix<paths, "/api">;

export class ApiError extends Data.TaggedError("ApiError")<{
  status: number | undefined;
  code: string | undefined;
  message: string;
  body: unknown;
}> {}

export interface RateLimitError {
  isRateLimited: true;
  retryAfter: number;
  message: string;
}

export function extractRateLimitError(error: unknown): RateLimitError | null {
  if (error instanceof ApiError && error.status === 429) {
    const body = error.body as { retry_after?: number; error?: string } | null;
    return {
      isRateLimited: true,
      retryAfter: body?.retry_after ?? 60,
      message: body?.error ?? "Too many requests",
    };
  }
  if (typeof error === "string" && error.includes("429")) {
    return {
      isRateLimited: true,
      retryAfter: 60,
      message: "Too many requests",
    };
  }
  return null;
}

export function isRateLimitError(error: unknown): boolean {
  if (error instanceof ApiError && error.status === 429) {
    return true;
  }
  return false;
}

export type ApiResult<T> = {
  data: T;
  error: string | null;
  rateLimitError: RateLimitError | null;
};

export function catchWithRateLimit<T>(
  defaultValue: T,
): (error: unknown) => Effect.Effect<ApiResult<T>, never, never> {
  return (error: unknown) => {
    const rateLimitError = extractRateLimitError(error);
    return Effect.succeed({
      data: defaultValue,
      error: rateLimitError ? null : String(error),
      rateLimitError,
    });
  };
}

export interface ApiService {
  readonly client: ReturnType<typeof createClient<ApiPaths>>;
}

export const ApiClient = Context.GenericTag<ApiService>("ApiClient");

const NO_CACHE_PATTERNS = [
  "/auth",
  "/bookmarks",
  "/files",
  "/commits",
  "/commit_files",
  "/pull_requests",
];

const shouldSkipCache = (url: string): boolean => {
  return NO_CACHE_PATTERNS.some((pattern) => url.includes(pattern));
};

export const makeApiLayer = (options: ClientOptions) =>
  Layer.succeed(
    ApiClient,
    ApiClient.of({
      client: createClient<ApiPaths>({
        ...options,
        fetch: (input: RequestInfo | URL, init?: RequestInit) => {
          const method = init?.method?.toUpperCase() || "GET";
          const isGetRequest = method === "GET";
          const url =
            typeof input === "string"
              ? input
              : input instanceof URL
                ? input.toString()
                : input.url;
          const skipCache = shouldSkipCache(url);

          return fetch(input, {
            ...init,
            next: {
              revalidate: isGetRequest && !skipCache ? 60 : 0,
              tags: isGetRequest && !skipCache ? ["api-cache"] : undefined,
            },
          });
        },
      }),
    }),
  );

export const request = <
  // biome-ignore lint/suspicious/noExplicitAny: we want to allow the caller to specify the output type
  R extends { data?: any; error?: any; response: Response },
>(
  execute: (client: ReturnType<typeof createClient<ApiPaths>>) => Promise<R>,
) =>
  Effect.gen(function* () {
    const { client } = yield* ApiClient;

    const res = yield* Effect.tryPromise({
      try: () => execute(client),
      catch: (e) =>
        new ApiError({
          status: 500,
          code: "NETWORK_ERROR",
          message: String(e),
          body: e,
        }),
    });

    if (res.error) {
      yield* Effect.logError("API Error:", {
        status: res.response.status,
        url: res.response.url,
        body: res.error,
      });

      return yield* Effect.fail(
        new ApiError({
          status: res.response.status,
          code: res.response.statusText,
          message: "API Request Failed",
          body: res.error,
        }),
      );
    }

    return res.data as Exclude<R["data"], undefined>;
  });
