import "server-only";
import { Effect } from "effect";
import { query } from "@/lib/api/runner";

export interface UserEmail {
  id: string;
  email: string;
  verified: boolean;
  is_primary: boolean;
  created_at: string;
}

export const listEmails = () => {
  return query((client) => client.GET("/auth/emails")).pipe(
    Effect.map((res) => {
      const data = res as { emails?: UserEmail[] };
      return data.emails ?? [];
    }),
  );
};

export const addEmail = (email: string) => {
  return query((client) =>
    client.POST("/auth/emails", {
      body: { email } as never,
    }),
  );
};

export const deleteEmail = (id: string) => {
  return query((client) =>
    client.DELETE("/auth/emails/{id}", {
      params: { path: { id } },
    }),
  );
};

export const resendVerification = (id: string) => {
  return query((client) =>
    client.POST("/auth/emails/{id}/resend", {
      params: { path: { id } },
    }),
  );
};

export const setPrimaryEmail = (id: string) => {
  return query((client) =>
    client.PATCH("/auth/emails/{id}/primary", {
      params: { path: { id } },
    }),
  );
};

export const verifyEmail = (token: string) => {
  return query((client) =>
    client.GET("/auth/emails/verify/{token}", {
      params: { path: { token } },
    }),
  );
};
