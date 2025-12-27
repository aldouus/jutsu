export type { AuthError } from "./errors";
export {
  InvalidCredentialsError,
  InvalidTokenTypeError,
  NoSessionError,
  RegistrationError,
  SessionError,
  TokenVerificationError,
  TwoFactorRequiredError,
  UnauthorizedError,
} from "./errors";

export type { JWTPayload } from "./jwt";
export { verifyAccessToken, verifyJWT, verifyRefreshToken } from "./jwt";

export type { SetSessionOptions } from "./cookies";
export {
  clearSession,
  getAccessToken,
  getRefreshToken,
  getSession as getIronSession,
  getTokenExpiry,
  isTokenExpiringSoon,
  setSession,
} from "./cookies";

export type { SessionData } from "./session";
export { BUFFER_TIME_MS, sessionOptions } from "./session";

export { getBaseUrl, getCfAccessHeaders, getJsonHeaders } from "./headers";

export { loginApi, registerApi } from "./api";

export type { User } from "./server";
export {
  getAuthHeaders,
  getCurrentUser,
  getSession,
  getUserId,
  requireSession,
  requireUser,
} from "./server";
