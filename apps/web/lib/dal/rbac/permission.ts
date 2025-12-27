import "server-only";
import { cache } from "react";
import type {
  CreatePermissionData,
  UpdatePermissionData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// Create permission
///////////////////////////////////////////////////////////////////////////
export const createPermission = (body: CreatePermissionData["body"]) => {
  return query((client) =>
    client.POST("/permissions", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get permission
///////////////////////////////////////////////////////////////////////////
export const getPermission = cache((id: string) => {
  return query((client) =>
    client.GET("/permissions/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update permission
///////////////////////////////////////////////////////////////////////////
export const updatePermission = (
  id: string,
  body: UpdatePermissionData["body"],
) => {
  return query((client) =>
    client.PATCH("/permissions/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete permission
///////////////////////////////////////////////////////////////////////////
export const deletePermission = (id: string) => {
  return query((client) =>
    client.DELETE("/permissions/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
