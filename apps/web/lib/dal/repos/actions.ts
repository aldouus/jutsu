import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import { query } from "@/lib/api/runner";

// Runs

export const listWorkflowRuns = cache(
  (repositoryId: string, params?: { status?: string; cursor?: string }) => {
    return query((client) =>
      client.GET("/actions/runs", {
        params: {
          query: {
            repository_id: repositoryId,
            ...(params?.status ? { status: params.status } : {}),
            ...(params?.cursor ? { cursor: params.cursor } : {}),
          },
        },
      }),
    );
  },
);

export const getWorkflowRun = cache((runId: string) => {
  return query((client) =>
    client.GET("/actions/runs/{id}", {
      params: { path: { id: runId } },
    }),
  );
});

// Tasks

export const getRunTasks = cache((runId: string) => {
  return query((client) =>
    client.GET("/actions/runs/{run_id}/tasks", {
      params: { path: { run_id: runId } },
    }),
  );
});

export const getTask = cache((taskId: string) => {
  return query((client) =>
    client.GET("/actions/tasks/{id}", {
      params: { path: { id: taskId } },
    }),
  );
});

export const getTaskLogs = cache((taskId: string, after?: number) => {
  return query((client) =>
    client.GET("/actions/tasks/{id}/logs", {
      params: {
        path: { id: taskId },
        query: after !== undefined ? { after: String(after) } : {},
      },
    }),
  );
});

// Runners

export const listRunners = cache(
  (params?: { owner_type?: string; owner_id?: string }) => {
    return query((client) =>
      client.GET("/actions/runners", {
        params: { query: params ?? {} },
      }),
    );
  },
);

export const createRegistrationToken = (params: {
  owner_type: string;
  owner_id?: string;
}) => {
  return query((client) =>
    client.POST("/actions/runners/registration-token", {
      body: params,
    }),
  );
};

export const deleteRunner = (id: string) => {
  return query((client) =>
    client.DELETE("/actions/runners/{id}", {
      params: { path: { id } },
    }),
  );
};

// Secrets

export const listSecrets = cache(
  (params: { owner_type: string; owner_id?: string }) => {
    return query((client) =>
      client.GET("/actions/secrets", {
        params: { query: params },
      }),
    );
  },
);

export const createSecret = (params: {
  name: string;
  value: string;
  owner_type: string;
  owner_id?: string;
}) => {
  return query((client) =>
    client.POST("/actions/secrets", {
      body: params,
    }),
  );
};

export const deleteSecret = (
  name: string,
  params: { owner_type: string; owner_id?: string },
) => {
  return query((client) =>
    client.DELETE("/actions/secrets/{name}", {
      params: { path: { name }, query: params },
    }),
  );
};

// Variables

export const listVariables = cache(
  (params: { owner_type: string; owner_id?: string }) => {
    return query((client) =>
      client.GET("/actions/variables", {
        params: { query: params },
      }),
    );
  },
);

export const createVariable = (params: {
  name: string;
  value: string;
  owner_type: string;
  owner_id?: string;
}) => {
  return query((client) =>
    client.POST("/actions/variables", {
      body: params,
    }),
  );
};

export const updateVariable = (
  name: string,
  params: { value: string; owner_type: string; owner_id?: string },
) => {
  return query((client) =>
    client.PATCH("/actions/variables/{name}", {
      params: { path: { name } },
      body: params,
    }),
  );
};

export const deleteVariable = (
  name: string,
  params: { owner_type: string; owner_id?: string },
) => {
  return query((client) =>
    client.DELETE("/actions/variables/{name}", {
      params: { path: { name }, query: params },
    }),
  );
};
