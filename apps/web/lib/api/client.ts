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

export interface ApiService {
  readonly client: ReturnType<typeof createClient<ApiPaths>>;
}

export const ApiClient = Context.GenericTag<ApiService>("ApiClient");

export const makeApiLayer = (options: ClientOptions) =>
  Layer.succeed(
    ApiClient,
    ApiClient.of({
      client: createClient<ApiPaths>(options),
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
