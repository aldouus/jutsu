import "server-only";
import { cache } from "react";
import type {
  CreateRolePermissionData,
  UpdateRolePermissionData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List role permissions
///////////////////////////////////////////////////////////////////////////
export const listRolePermissions = cache(() => {
  return query((client) => client.GET("/role_permissions"));
});

///////////////////////////////////////////////////////////////////////////
// Create role permission
///////////////////////////////////////////////////////////////////////////
export const createRolePermission = (
  body: CreateRolePermissionData["body"],
) => {
  return query((client) =>
    client.POST("/role_permissions", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get role permission
///////////////////////////////////////////////////////////////////////////
export const getRolePermission = cache((id: string) => {
  return query((client) =>
    client.GET("/role_permissions/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update role permission
///////////////////////////////////////////////////////////////////////////
export const updateRolePermission = (
  id: string,
  body: UpdateRolePermissionData["body"],
) => {
  return query((client) =>
    client.PATCH("/role_permissions/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete role permission
///////////////////////////////////////////////////////////////////////////
export const deleteRolePermission = (id: string) => {
  return query((client) =>
    client.DELETE("/role_permissions/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
