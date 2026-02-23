"use server";

import { Effect } from "effect";
import { revalidateTag } from "next/cache";
import { query } from "@/lib/api/runner";

export async function rerunWorkflow(
  runId: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.POST("/actions/runs/{id}/rerun", {
        params: { path: { id: runId } },
      }),
    ).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success) {
    revalidateTag("api-cache", "default");
  }

  return result;
}

export async function cancelWorkflow(
  runId: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.POST("/actions/runs/{id}/cancel", {
        params: { path: { id: runId } },
      }),
    ).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success) {
    revalidateTag("api-cache", "default");
  }

  return result;
}

export async function createRegistrationTokenAction(params: {
  owner_type: string;
  owner_id?: string;
}): Promise<{ token?: string; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.POST("/actions/runners/registration-token", {
        body: params,
      }),
    ).pipe(
      Effect.map((res) => {
        const data =
          res && typeof res === "object" && "data" in res
            ? (res as { data: { token?: string } }).data
            : (res as { token?: string });
        return { token: data?.token };
      }),
      Effect.catchAll((e) =>
        Effect.succeed({ error: String(e) } as {
          token?: string;
          error: string;
        }),
      ),
    ),
  );

  return result;
}

export async function deleteRunnerAction(
  runnerId: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.DELETE("/actions/runners/{id}", {
        params: { path: { id: runnerId } },
      }),
    ).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success) {
    revalidateTag("api-cache", "default");
  }

  return result;
}

export async function createSecretAction(params: {
  name: string;
  value: string;
  owner_type: string;
  owner_id?: string;
}): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.POST("/actions/secrets", {
        body: params,
      }),
    ).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success) {
    revalidateTag("api-cache", "default");
  }

  return result;
}

export async function deleteSecretAction(
  name: string,
  params: { owner_type: string; owner_id?: string },
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.DELETE("/actions/secrets/{name}", {
        params: { path: { name }, query: params },
      }),
    ).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success) {
    revalidateTag("api-cache", "default");
  }

  return result;
}

export async function createVariableAction(params: {
  name: string;
  value: string;
  owner_type: string;
  owner_id?: string;
}): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.POST("/actions/variables", {
        body: params,
      }),
    ).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success) {
    revalidateTag("api-cache", "default");
  }

  return result;
}

export async function updateVariableAction(
  name: string,
  params: { value: string; owner_type: string; owner_id?: string },
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.PATCH("/actions/variables/{name}", {
        params: { path: { name } },
        body: params,
      }),
    ).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success) {
    revalidateTag("api-cache", "default");
  }

  return result;
}

export async function fetchTaskLogsAction(
  taskId: string,
  after?: number,
): Promise<{
  data?: Array<{ line_number: number; timestamp?: string; content: string }>;
  task_log_length?: number;
  error?: string;
}> {
  return Effect.runPromise(
    query((client) =>
      client.GET("/actions/tasks/{id}/logs", {
        params: {
          path: { id: taskId },
          query: after !== undefined ? { after: String(after) } : {},
        },
      }),
    ).pipe(
      Effect.map(
        (res) =>
          res as {
            data: Array<{
              line_number: number;
              timestamp?: string;
              content: string;
            }>;
            task_log_length?: number;
          },
      ),
      Effect.catchAll((e) =>
        Effect.succeed({ error: String(e) } as {
          data?: undefined;
          task_log_length?: undefined;
          error: string;
        }),
      ),
    ),
  );
}

export async function deleteVariableAction(
  name: string,
  params: { owner_type: string; owner_id?: string },
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    query((client) =>
      client.DELETE("/actions/variables/{name}", {
        params: { path: { name }, query: params },
      }),
    ).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success) {
    revalidateTag("api-cache", "default");
  }

  return result;
}
