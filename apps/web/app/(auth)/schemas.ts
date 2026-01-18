import { Schema as S } from "effect";

export const LoginSchema = S.Struct({
  email: S.String.pipe(
    S.minLength(1, { message: () => "Email is required" }),
    S.pattern(/^[^\s@]+@[^\s@]+\.[^\s@]+$/, {
      message: () => "Please enter a valid email address",
    }),
  ),
  password: S.String.pipe(
    S.minLength(1, { message: () => "Password is required" }),
  ),
});

export const RegisterSchema = S.Struct({
  username: S.String.pipe(
    S.minLength(1, { message: () => "Username is required" }),
    S.minLength(3, {
      message: () => "Username must be at least 3 characters",
    }),
    S.pattern(/^[a-zA-Z0-9_-]+$/, {
      message: () =>
        "Username can only contain letters, numbers, underscores, and hyphens",
    }),
  ),
  name: S.optional(S.String),
  email: S.String.pipe(
    S.minLength(1, { message: () => "Email is required" }),
    S.pattern(/^[^\s@]+@[^\s@]+\.[^\s@]+$/, {
      message: () => "Please enter a valid email address",
    }),
  ),
  password: S.String.pipe(
    S.minLength(1, { message: () => "Password is required" }),
    S.minLength(8, {
      message: () => "Password must be at least 8 characters",
    }),
  ),
});

export type LoginFormData = S.Schema.Type<typeof LoginSchema>;
export type RegisterFormData = S.Schema.Type<typeof RegisterSchema>;
