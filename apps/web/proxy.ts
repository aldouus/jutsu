import type { NextRequest } from "next/server";
import { NextResponse } from "next/server";
import { verifyAccessToken } from "@/lib/auth/jwt";

export async function proxy(request: NextRequest) {
  const token = request.cookies.get("jutsu-auth-token")?.value;

  if (!token) {
    return NextResponse.redirect(new URL("/login", request.url));
  }

  const payload = await verifyAccessToken(token);

  if (!payload) {
    const response = NextResponse.redirect(new URL("/login", request.url));
    response.cookies.delete("jutsu-auth-token");
    return response;
  }

  const response = NextResponse.next();
  response.headers.set("x-user-id", payload.sub);

  return response;
}

export const config = {
  matcher: ["/repositories/:path*"],
};
