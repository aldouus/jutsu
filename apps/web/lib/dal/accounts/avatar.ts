import "server-only";
import { query } from "@/lib/api/runner";

export const uploadUserAvatar = async (userId: string, file: File) => {
  const formData = new FormData();
  formData.append("avatar", file);

  return query((client) =>
    client.POST("/users/{id}/avatar", {
      params: {
        path: { id: userId },
      },
      body: formData,
      bodySerializer: (body) => body,
    }),
  );
};

export const deleteUserAvatar = async (userId: string) => {
  return query((client) =>
    client.DELETE("/users/{id}/avatar", {
      params: {
        path: { id: userId },
      },
    }),
  );
};

export const uploadTeamAvatar = async (teamId: string, file: File) => {
  const formData = new FormData();
  formData.append("avatar", file);

  return query((client) =>
    client.POST("/teams/{id}/avatar", {
      params: {
        path: { id: teamId },
      },
      body: formData,
      bodySerializer: (body) => body,
    }),
  );
};

export const deleteTeamAvatar = async (teamId: string) => {
  return query((client) =>
    client.DELETE("/teams/{id}/avatar", {
      params: {
        path: { id: teamId },
      },
    }),
  );
};
