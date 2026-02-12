const BASE_URL = process.env.NEXT_PUBLIC_APP_URL || "http://jutsu.local";

export function getCloneUrl(username: string, repo: string): string {
  return `${BASE_URL}/${username}/${repo}.git`;
}

export function getSshCloneUrl(username: string, repo: string): string {
  const url = new URL(BASE_URL);
  return `git@${url.hostname}:${username}/${repo}.git`;
}
