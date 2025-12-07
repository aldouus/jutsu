import { cookies, headers } from "next/headers";
import { query } from "@/lib/api/runner";
import { type JWTPayload, verifyAccessToken } from "./jwt";

export interface User {
  id: string;
  email: string;
  first_name: string;
  last_name: string;
  username: string;
}

export async function getSession(): Promise<JWTPayload | null> {
  const cookieStore = await cookies();
  const token = cookieStore.get("jutsu-auth-token")?.value;

  if (!token) {
    return null;
  }

  return await verifyAccessToken(token);
}

export async function getCurrentUser(): Promise<User | null> {
  const session = await getSession();

  if (!session) {
    return null;
  }

  try {
    const data = await query((client) => client.GET("/auth/me"));

    if (!data.id) {
      return null;
    }

    return {
      id: data.id,
      email: data.email ?? "",
      first_name: data.first_name ?? "",
      last_name: data.last_name ?? "",
      username: data.username ?? "",
    };
  } catch (error) {
    console.error("Failed to fetch current user:", error);
    return null;
  }
}

export async function getUserId(): Promise<string | null> {
  const headersList = await headers();
  const userId = headersList.get("x-user-id");

  if (userId) {
    return userId;
  }

  const session = await getSession();
  return session?.sub ?? null;
}

export async function requireAuth(): Promise<JWTPayload> {
  const session = await getSession();

  if (!session) {
    throw new Error("Unauthorized");
  }

  return session;
}

export async function requireUser(): Promise<User> {
  const user = await getCurrentUser();

  if (!user) {
    throw new Error("Unauthorized");
  }

  return user;
}
