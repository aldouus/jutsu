import { Effect } from "effect";
import { jwtVerify } from "jose";
import { InvalidTokenTypeError, TokenVerificationError } from "./errors";

const getSecret = () => {
  const secretString = process.env.JWT_SECRET;

  if (!secretString && process.env.NODE_ENV === "production") {
    throw new Error(
      "JWT_SECRET environment variable is required in production",
    );
  }

  const secret = (secretString || "dev_secret_change_me").trim();

  // Check if secret looks like base64 (backend may decode it)
  const isBase64 = /^[A-Za-z0-9+/]+=*$/.test(secret) && secret.length >= 32;
  if (isBase64) {
    try {
      const decoded = Buffer.from(secret, "base64");
      return new Uint8Array(decoded);
    } catch {
      // Fall through to UTF-8 encoding
    }
  }

  return new TextEncoder().encode(secret);
};

const secret = getSecret();

export interface JWTPayload {
  sub: string;
  typ: "access" | "refresh";
  exp: number;
  iat: number;
  jti: string;
  iss: string;
}

export const verifyJWT = (token: string) =>
  Effect.tryPromise({
    try: async () => {
      const { payload } = await jwtVerify(token, secret, {
        algorithms: ["HS512"],
      });
      return payload as unknown as JWTPayload;
    },
    catch: (error) =>
      new TokenVerificationError({
        message:
          error instanceof Error ? error.message : "Token verification failed",
      }),
  });

export const verifyAccessToken = (token: string) =>
  Effect.gen(function* () {
    const payload = yield* verifyJWT(token);

    if (payload.typ !== "access") {
      return yield* Effect.fail(
        new InvalidTokenTypeError({
          expected: "access",
          actual: payload.typ,
        }),
      );
    }

    return payload;
  });

export const verifyRefreshToken = (token: string) =>
  Effect.gen(function* () {
    const payload = yield* verifyJWT(token);

    if (payload.typ !== "refresh") {
      return yield* Effect.fail(
        new InvalidTokenTypeError({
          expected: "refresh",
          actual: payload.typ,
        }),
      );
    }

    return payload;
  });
