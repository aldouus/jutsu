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
      body: formData as unknown as { avatar: string },
      bodySerializer: (body) => body as unknown as FormData,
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
    // @ts-expect-error - Teams avatar endpoint not yet implemented
    client.POST("/teams/{id}/avatar", {
      params: {
        path: { id: teamId },
      },
      body: formData as unknown as { avatar: string },
      bodySerializer: (body) => body as unknown as FormData,
    }),
  );
};

export const deleteTeamAvatar = async (teamId: string) => {
  return query((client) =>
    // @ts-expect-error - Teams avatar endpoint not yet implemented
    client.DELETE("/teams/{id}/avatar", {
      params: {
        path: { id: teamId },
      },
    }),
  );
};
