import "server-only";
import type {
  CreateSshKeyData as CreateSSHKeyData,
  LoginUserData,
  RefreshAccessTokenData,
  RegisterUserData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

export const loginUser = (body: LoginUserData["body"]) => {
  return query((client) =>
    client.POST("/auth/login", {
      body,
    }),
  );
};

export const registerUser = (body: RegisterUserData["body"]) => {
  return query((client) =>
    client.POST("/auth/register", {
      body,
    }),
  );
};

export const getMe = () => {
  return query((client) => client.GET("/auth/me"));
};

export const refreshAccessToken = (body?: RefreshAccessTokenData["body"]) => {
  return query((client) =>
    client.POST("/auth/refresh", {
      body,
    }),
  );
};

export const logoutUser = () => {
  return query((client) => client.POST("/auth/logout", {}));
};

export const listSSHKeys = () =>
  query((client) => client.GET("/auth/ssh-keys"));

export const createSSHKey = (body: CreateSSHKeyData["body"]) =>
  query((client) => client.POST("/auth/ssh-keys", { body }));

export const deleteSSHKey = (id: string) =>
  query((client) =>
    client.DELETE("/auth/ssh-keys/{id}", { params: { path: { id } } }),
  );
