import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import { query } from "@/lib/api/runner";

interface RawContributionEntry {
  date: string;
  count: number;
}

interface RawContributionData {
  contributions: RawContributionEntry[];
  total: number;
  start_date: string;
  end_date: string;
}

export interface ContributionData {
  contributions: Record<string, number>;
  total: number;
  start_date: string;
  end_date: string;
}

function unwrapContributionResponse(
  response: unknown,
): ContributionData | null {
  if (!response) return null;
  const raw = response as { data?: RawContributionData } | RawContributionData;
  const data =
    "data" in raw && raw.data ? raw.data : (raw as RawContributionData);
  if (!data.contributions) return null;

  const contributions: Record<string, number> = {};
  for (const entry of data.contributions) {
    contributions[entry.date] = entry.count;
  }

  return {
    contributions,
    total: data.total,
    start_date: data.start_date,
    end_date: data.end_date,
  };
}

export const getUserContributions = cache((username: string) => {
  return query((client) =>
    client.GET("/users/username/{username}/contributions" as never, {
      params: { path: { username } },
    }),
  ).pipe(Effect.map(unwrapContributionResponse));
});
