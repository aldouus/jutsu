import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import type { UpdateUserData } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

interface UserWithAvatar {
  avatar_urls?: { [key: string]: string };
  first_name?: string;
  last_name?: string;
  username?: string;
  id?: string;
}

function unwrapUserResponse(response: unknown): UserWithAvatar | null {
  if (!response) return null;
  const data = response as { data?: UserWithAvatar } | UserWithAvatar;
  if ("data" in data && data.data) {
    return data.data;
  }
  return data as UserWithAvatar;
}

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
  ).pipe(Effect.map(unwrapUserResponse));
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
  ).pipe(Effect.map(unwrapUserResponse));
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
