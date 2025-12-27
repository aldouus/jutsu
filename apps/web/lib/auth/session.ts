import type { SessionOptions } from "iron-session";

export interface SessionData {
  accessToken: string;
  refreshToken: string;
  tokenExpiry: number; // Unix timestamp in ms
}

const getSessionSecret = () => {
  const secret = process.env.SESSION_SECRET;

  if (!secret && process.env.NODE_ENV === "production") {
    throw new Error(
      "SESSION_SECRET environment variable is required in production",
    );
  }

  if (!secret) {
    return "dev_session_secret_change_me_in_production_32chars";
  }

  return secret;
};

export const sessionOptions: SessionOptions = {
  password: getSessionSecret(),
  cookieName: "jutsu-session",
  cookieOptions: {
    httpOnly: true,
    secure: process.env.NODE_ENV === "production",
    sameSite: "lax" as const,
    maxAge: 60 * 60 * 24 * 7, // 7 days
  },
};

export const BUFFER_TIME_MS = 2 * 60 * 1000; // 2 minutes before expiry
