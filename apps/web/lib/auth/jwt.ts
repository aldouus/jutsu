import { jwtVerify } from "jose";

const secretString = process.env.JWT_SECRET || "dev_secret_change_me";

// Guardian uses the secret as a plain UTF-8 encoded string for HS512
const secret = new TextEncoder().encode(secretString);

export interface JWTPayload {
  sub: string;
  typ: "access" | "refresh";
  exp: number;
  iat: number;
  jti: string;
  iss: string;
}

export async function verifyJWT(token: string): Promise<JWTPayload | null> {
  try {
    const { payload } = await jwtVerify(token, secret, {
      algorithms: ["HS512"],
    });

    return payload as unknown as JWTPayload;
  } catch (error) {
    console.error("JWT verification failed:", error);
    return null;
  }
}

export async function verifyAccessToken(
  token: string,
): Promise<JWTPayload | null> {
  const payload = await verifyJWT(token);

  if (!payload || payload.typ !== "access") {
    return null;
  }

  return payload;
}

export async function verifyRefreshToken(
  token: string,
): Promise<JWTPayload | null> {
  const payload = await verifyJWT(token);

  if (!payload || payload.typ !== "refresh") {
    return null;
  }

  return payload;
}
