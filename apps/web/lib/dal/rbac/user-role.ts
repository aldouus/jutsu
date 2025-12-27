import "server-only";
import { cache } from "react";
import type {
  CreateUserRoleData,
  UpdateUserRoleData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List user roles
///////////////////////////////////////////////////////////////////////////
export const listUserRoles = cache(() => {
  return query((client) => client.GET("/user_roles"));
});

///////////////////////////////////////////////////////////////////////////
// Create user role
///////////////////////////////////////////////////////////////////////////
export const createUserRole = (body: CreateUserRoleData["body"]) => {
  return query((client) =>
    client.POST("/user_roles", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get user role
///////////////////////////////////////////////////////////////////////////
export const getUserRole = cache((id: string) => {
  return query((client) =>
    client.GET("/user_roles/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update user role
///////////////////////////////////////////////////////////////////////////
export const updateUserRole = (
  id: string,
  body: UpdateUserRoleData["body"],
) => {
  return query((client) =>
    client.PATCH("/user_roles/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete user role
///////////////////////////////////////////////////////////////////////////
export const deleteUserRole = (id: string) => {
  return query((client) =>
    client.DELETE("/user_roles/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
