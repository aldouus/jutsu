import "server-only";
import { cache } from "react";
import type { CreateTeamData, UpdateTeamData } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// Create team
///////////////////////////////////////////////////////////////////////////
export const createTeam = (body: CreateTeamData["body"]) => {
  return query((client) =>
    client.POST("/teams", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get team
///////////////////////////////////////////////////////////////////////////
export const getTeam = cache((id: string) => {
  return query((client) =>
    client.GET("/teams/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update team
///////////////////////////////////////////////////////////////////////////
export const updateTeam = (id: string, body: UpdateTeamData["body"]) => {
  return query((client) =>
    client.PATCH("/teams/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete team
///////////////////////////////////////////////////////////////////////////
export const deleteTeam = (id: string) => {
  return query((client) =>
    client.DELETE("/teams/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
