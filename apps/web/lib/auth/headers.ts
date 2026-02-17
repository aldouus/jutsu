export const getBaseUrl = () =>
  process.env.API_URL ||
  process.env.NEXT_PUBLIC_API_URL ||
  "http://jutsu.local/api";

export const getCfAccessHeaders = (): Record<string, string> => {
  const headers: Record<string, string> = {};

  if (process.env.CF_ACCESS_CLIENT_ID && process.env.CF_ACCESS_CLIENT_SECRET) {
    headers["CF-Access-Client-Id"] = process.env.CF_ACCESS_CLIENT_ID;
    headers["CF-Access-Client-Secret"] = process.env.CF_ACCESS_CLIENT_SECRET;
  }

  return headers;
};

export const getJsonHeaders = (): Record<string, string> => ({
  "Content-Type": "application/json",
  ...getCfAccessHeaders(),
});
