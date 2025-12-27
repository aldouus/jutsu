import "server-only";
import { cache } from "react";
import type { UpdateUserData } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// Get user
///////////////////////////////////////////////////////////////////////////
export const getUser = cache((id: string) => {
  return query((client) =>
    client.GET("/users/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Get user by username
///////////////////////////////////////////////////////////////////////////
export const getUserByUsername = cache((username: string) => {
  return query((client) =>
    client.GET("/users/username/{username}", {
      params: {
        path: { username },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update user
///////////////////////////////////////////////////////////////////////////
export const updateUser = (id: string, body: UpdateUserData["body"]) => {
  return query((client) =>
    client.PATCH("/users/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete user
///////////////////////////////////////////////////////////////////////////
export const deleteUser = (id: string) => {
  return query((client) =>
    client.DELETE("/users/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get user roles
///////////////////////////////////////////////////////////////////////////
export const getUserRoles = cache((id: string) => {
  return query((client) =>
    client.GET("/user_roles/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});
