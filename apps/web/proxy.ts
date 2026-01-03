import { getIronSession } from "iron-session";
import type { NextRequest } from "next/server";
import { NextResponse } from "next/server";
import type { RefreshAccessTokenResponse } from "@/lib/api/generated";
import { getBaseUrl, getJsonHeaders } from "@/lib/auth/headers";
import {
  BUFFER_TIME_MS,
  type SessionData,
  sessionOptions,
} from "@/lib/auth/session";

const PUBLIC_AUTH_PATHS = ["/login", "/register"];
const PROTECTED_ROOT_PATHS = ["settings", "api"];

function isPublicPath(pathname: string) {
  if (PUBLIC_AUTH_PATHS.some((path) => pathname.startsWith(path))) {
    return true;
  }

  const segments = pathname.split("/").filter(Boolean);

  if (segments.length === 0) {
    return true;
  }

  if (PROTECTED_ROOT_PATHS.includes(segments[0])) {
    return false;
  }

  // User profile: /username (1 segment)
  // Repository page: /username/repo (2 segments)
  if (segments.length <= 2) {
    return true;
  }

  return false;
}

type RefreshResult = RefreshAccessTokenResponse & { refresh_token?: string };

let refreshPromise: Promise<RefreshResult | null> | null = null;

async function refreshAccessToken(
  refreshToken: string,
): Promise<RefreshResult | null> {
  try {
    const response = await fetch(`${getBaseUrl()}/auth/refresh`, {
      method: "POST",
      headers: getJsonHeaders(),
      body: JSON.stringify({ refresh_token: refreshToken }),
    });

    if (!response.ok) {
      return null;
    }

    const data = await response.json();

    return {
      access_token: data.access_token,
      refresh_token: data.refresh_token,
      expires_in: data.expires_in,
    };
  } catch {
    return null;
  }
}

async function refreshWithLock(
  refreshToken: string,
): Promise<RefreshResult | null> {
  if (refreshPromise) {
    return refreshPromise;
  }

  refreshPromise = refreshAccessToken(refreshToken);

  try {
    return await refreshPromise;
  } finally {
    refreshPromise = null;
  }
}

async function refreshWithRetry(
  refreshToken: string,
): Promise<RefreshResult | null> {
  const result = await refreshWithLock(refreshToken);
  if (result) {
    return result;
  }

  await new Promise((resolve) => setTimeout(resolve, 100));
  return refreshWithLock(refreshToken);
}

export async function proxy(request: NextRequest) {
  const { pathname } = request.nextUrl;

  if (isPublicPath(pathname)) {
    return NextResponse.next();
  }

  const response = NextResponse.next();
  const session = await getIronSession<SessionData>(
    request,
    response,
    sessionOptions,
  );

  const { accessToken, refreshToken, tokenExpiry } = session;

  if (!accessToken && !refreshToken) {
    return NextResponse.redirect(new URL("/login", request.url));
  }

  const isExpiringSoon =
    !tokenExpiry || Date.now() > tokenExpiry - BUFFER_TIME_MS;

  if (accessToken && !isExpiringSoon) {
    return NextResponse.next();
  }

  if (refreshToken) {
    const newTokens = await refreshWithRetry(refreshToken);
    if (newTokens?.access_token && newTokens.expires_in) {
      session.accessToken = newTokens.access_token;
      session.refreshToken = newTokens.refresh_token ?? refreshToken;
      session.tokenExpiry = Date.now() + newTokens.expires_in * 1000;
      await session.save();
      return response;
    }
  }

  session.destroy();
  return NextResponse.redirect(new URL("/login", request.url));
}

export const config = {
  matcher: [
    "/((?!_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp)$).*)",
  ],
};
