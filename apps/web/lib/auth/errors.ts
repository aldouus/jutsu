import { Data } from "effect";

export class TokenVerificationError extends Data.TaggedError(
  "TokenVerificationError",
)<{
  message: string;
}> {}

export class InvalidTokenTypeError extends Data.TaggedError(
  "InvalidTokenTypeError",
)<{
  expected: "access" | "refresh";
  actual: string | undefined;
}> {}

export class SessionError extends Data.TaggedError("SessionError")<{
  message: string;
}> {}

export class NoSessionError extends Data.TaggedError("NoSessionError") {}

export class InvalidCredentialsError extends Data.TaggedError(
  "InvalidCredentialsError",
) {}

export class RegistrationError extends Data.TaggedError("RegistrationError")<{
  code: string;
}> {}

export class UnauthorizedError extends Data.TaggedError("UnauthorizedError")<{
  message: string;
}> {}

export class TwoFactorRequiredError extends Data.TaggedError(
  "TwoFactorRequiredError",
)<{
  challengeToken: string;
}> {}

export class PasskeyError extends Data.TaggedError("PasskeyError")<{
  message: string;
}> {}

export class PasskeyCancelledError extends Data.TaggedError(
  "PasskeyCancelledError",
) {}

export type AuthError =
  | TokenVerificationError
  | InvalidTokenTypeError
  | SessionError
  | NoSessionError
  | InvalidCredentialsError
  | RegistrationError
  | UnauthorizedError
  | TwoFactorRequiredError
  | PasskeyError
  | PasskeyCancelledError;
