import { Effect } from "effect";
import { jwtVerify } from "jose";
import { InvalidTokenTypeError, TokenVerificationError } from "./errors";

const isNextBuild = process.env.NEXT_PHASE === "phase-production-build";

const getSecret = () => {
  const secretString = process.env.JWT_SECRET;

  if (!secretString && process.env.NODE_ENV === "production" && !isNextBuild) {
    throw new Error(
      "JWT_SECRET environment variable is required in production",
    );
  }

  const secret = (secretString || "dev_secret_change_me").trim();

  // Guardian (Elixir) uses JOSE.JWK.from_oct/1 which treats the secret as
  // raw bytes (UTF-8 string), so we must match that encoding here.
  return new TextEncoder().encode(secret);
};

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
      const issuer = (process.env.JWT_ISSUER || "jutsu").trim();
      const { payload } = await jwtVerify(token, getSecret(), {
        algorithms: ["HS512"],
        issuer,
      });

      if (typeof payload.jti !== "string" || payload.jti.length === 0) {
        throw new Error("missing jti");
      }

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
