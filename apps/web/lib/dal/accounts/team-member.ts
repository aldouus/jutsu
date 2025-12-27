import "server-only";
import { cache } from "react";
import type {
  CreateTeamMemberData,
  UpdateTeamMemberData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// Create team member
///////////////////////////////////////////////////////////////////////////
export const createTeamMember = (body: CreateTeamMemberData["body"]) => {
  return query((client) =>
    client.POST("/team_members", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get team member
///////////////////////////////////////////////////////////////////////////
export const getTeamMember = cache((id: string) => {
  return query((client) =>
    client.GET("/team_members/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update team member
///////////////////////////////////////////////////////////////////////////
export const updateTeamMember = (
  id: string,
  body: UpdateTeamMemberData["body"],
) => {
  return query((client) =>
    client.PATCH("/team_members/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete team member
///////////////////////////////////////////////////////////////////////////
export const deleteTeamMember = (id: string) => {
  return query((client) =>
    client.DELETE("/team_members/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
