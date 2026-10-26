import { jwtVerify } from "jose";
import { type NextRequest, NextResponse } from "next/server";
import { isProtectedRoute } from "@/lib/auth/protected-routes";

const ACCESS_TOKEN_COOKIE = "jutsu-access-token";
const REFRESH_TOKEN_COOKIE = "refresh_token";
const REFRESH_BUFFER_SECONDS = 120;

function jwtSecretBytes(): Uint8Array | null {
  const secretString = process.env.JWT_SECRET;
  if (!secretString) {
    if (process.env.NODE_ENV === "production") {
      return null;
    }
    return new TextEncoder().encode("dev_secret_change_me");
  }
  return new TextEncoder().encode(secretString.trim());
}

export async function proxy(request: NextRequest) {
  const accessToken = request.cookies.get(ACCESS_TOKEN_COOKIE)?.value;

  if (!accessToken) {
    return attemptRefresh(request);
  }

  const secret = jwtSecretBytes();
  if (!secret) {
    return attemptRefresh(request);
  }

  try {
    const issuer = (process.env.JWT_ISSUER || "jutsu").trim();
    const { payload } = await jwtVerify(accessToken, secret, {
      algorithms: ["HS512"],
      issuer,
    });

    if (
      payload.typ !== "access" ||
      typeof payload.jti !== "string" ||
      !payload.jti
    ) {
      return attemptRefresh(request);
    }

    const exp = payload.exp;

    if (!exp) {
      return attemptRefresh(request);
    }

    const now = Math.floor(Date.now() / 1000);

    if (exp - now < REFRESH_BUFFER_SECONDS) {
      return attemptRefresh(request);
    }

    return NextResponse.next();
  } catch {
    return attemptRefresh(request);
  }
}

async function attemptRefresh(request: NextRequest): Promise<NextResponse> {
  const apiUrl =
    process.env.API_URL ||
    process.env.NEXT_PUBLIC_API_URL ||
    "http://jutsu.local/api";
  const cookieHeader = request.headers.get("cookie") || "";

  if (!cookieHeader.includes(REFRESH_TOKEN_COOKIE)) {
    return handleNoRefreshToken(request);
  }

  try {
    const headers: Record<string, string> = {
      "Content-Type": "application/json",
      Cookie: cookieHeader,
    };

    if (
      process.env.CF_ACCESS_CLIENT_ID &&
      process.env.CF_ACCESS_CLIENT_SECRET
    ) {
      headers["CF-Access-Client-Id"] = process.env.CF_ACCESS_CLIENT_ID;
      headers["CF-Access-Client-Secret"] = process.env.CF_ACCESS_CLIENT_SECRET;
    }

    const refreshResponse = await fetch(`${apiUrl}/auth/refresh`, {
      method: "POST",
      headers,
    });

    if (!refreshResponse.ok) {
      return handleFailedRefresh(request);
    }

    const data = await refreshResponse.json();

    const requestHeaders = new Headers(request.headers);
    requestHeaders.set("x-access-token", data.access_token);

    const response = NextResponse.next({
      request: { headers: requestHeaders },
    });

    response.cookies.set(ACCESS_TOKEN_COOKIE, data.access_token, {
      httpOnly: true,
      secure: process.env.NODE_ENV === "production",
      sameSite: "lax",
      maxAge: 15 * 60,
      path: "/",
    });

    if (data.refresh_token) {
      response.cookies.set(REFRESH_TOKEN_COOKIE, data.refresh_token, {
        httpOnly: true,
        secure: process.env.NODE_ENV === "production",
        sameSite: "lax",
        maxAge: 7 * 24 * 60 * 60,
        path: "/",
      });
    } else {
      const setCookie = refreshResponse.headers.get("set-cookie");
      if (setCookie) {
        const refreshTokenMatch = setCookie.match(
          /refresh_token=([^;]+).*?max-age=(\d+)/i,
        );
        if (refreshTokenMatch?.[1] && refreshTokenMatch[2]) {
          response.cookies.set(REFRESH_TOKEN_COOKIE, refreshTokenMatch[1], {
            httpOnly: true,
            secure: process.env.NODE_ENV === "production",
            sameSite: "lax",
            maxAge: Number.parseInt(refreshTokenMatch[2], 10),
            path: "/",
          });
        }
      }
    }

    return response;
  } catch {
    return handleNoRefreshToken(request);
  }
}

function handleFailedRefresh(request: NextRequest): NextResponse {
  const pathname = request.nextUrl.pathname;

  if (isProtectedRoute(pathname)) {
    const loginUrl = new URL("/login", request.url);
    loginUrl.searchParams.set("redirect", pathname);
    const response = NextResponse.redirect(loginUrl);
    response.cookies.delete(ACCESS_TOKEN_COOKIE);
    response.cookies.delete("jutsu-user");
    return response;
  }

  return NextResponse.next();
}

function handleNoRefreshToken(request: NextRequest): NextResponse {
  const pathname = request.nextUrl.pathname;

  if (isProtectedRoute(pathname)) {
    const loginUrl = new URL("/login", request.url);
    loginUrl.searchParams.set("redirect", pathname);
    return NextResponse.redirect(loginUrl);
  }

  return NextResponse.next();
}

export const config = {
  matcher: [
    "/((?!_next/static|_next/image|favicon.ico|api|login|register|.*\\..*$).*)",
  ],
};
