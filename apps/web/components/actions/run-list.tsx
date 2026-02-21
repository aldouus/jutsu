"use client";

import Link from "next/link";
import { formatRelativeTime } from "@/lib/utils";
import { RunStatusBadge } from "./run-status-badge";

interface Run {
  id: string;
  workflow_id: string;
  run_number: number;
  title?: string;
  status: string;
  event: string;
  ref?: string;
  sha?: string;
  trigger_actor_id?: string;
  started_at?: string;
  completed_at?: string;
  inserted_at: string;
}

interface RunListProps {
  runs: Run[];
  owner: string;
  repo: string;
}

export function RunList({ runs, owner, repo }: RunListProps) {
  if (runs.length === 0) {
    return (
      <div className="flex flex-col items-center justify-center py-16 text-neutral-500">
        <p className="text-lg font-medium">No workflow runs</p>
        <p className="mt-1 text-sm">
          Push a commit with a workflow file in{" "}
          <code className="rounded bg-neutral-100 px-1.5 py-0.5 text-xs dark:bg-neutral-800">
            .jutsu/workflows/
          </code>{" "}
          to get started.
        </p>
      </div>
    );
  }

  return (
    <div className="divide-y divide-neutral-200 dark:divide-neutral-800">
      {runs.map((run) => {
        const duration = getDuration(run.started_at, run.completed_at);
        const ref = run.ref?.replace("refs/heads/", "") ?? "";

        return (
          <Link
            key={run.id}
            href={`/${owner}/${repo}/actions/${run.id}`}
            className="flex items-center gap-4 px-4 py-3 transition-colors hover:bg-neutral-50 dark:hover:bg-neutral-900"
          >
            <RunStatusBadge status={run.status} />
            <div className="min-w-0 flex-1">
              <div className="flex items-center gap-2">
                <span className="truncate font-medium text-neutral-900 dark:text-neutral-100">
                  {run.title || run.workflow_id}
                </span>
                <span className="shrink-0 text-xs text-neutral-500">
                  #{run.run_number}
                </span>
              </div>
              <div className="mt-0.5 flex items-center gap-2 text-xs text-neutral-500">
                <span>{run.event}</span>
                {ref && (
                  <>
                    <span className="text-neutral-300 dark:text-neutral-600">
                      /
                    </span>
                    <span className="truncate">{ref}</span>
                  </>
                )}
                {run.sha && (
                  <>
                    <span className="text-neutral-300 dark:text-neutral-600">
                      /
                    </span>
                    <code className="font-mono">{run.sha.slice(0, 7)}</code>
                  </>
                )}
              </div>
            </div>
            <div className="shrink-0 text-right text-xs text-neutral-500">
              <div>{formatRelativeTime(run.inserted_at)}</div>
              {duration && <div className="mt-0.5">{duration}</div>}
            </div>
          </Link>
        );
      })}
    </div>
  );
}

function getDuration(
  startedAt?: string,
  completedAt?: string,
): string | null {
  if (!startedAt || !completedAt) return null;
  const start = new Date(startedAt).getTime();
  const end = new Date(completedAt).getTime();
  const seconds = Math.round((end - start) / 1000);

  if (seconds < 60) return `${seconds}s`;
  const minutes = Math.floor(seconds / 60);
  const remainingSeconds = seconds % 60;
  if (minutes < 60) return `${minutes}m ${remainingSeconds}s`;
  const hours = Math.floor(minutes / 60);
  const remainingMinutes = minutes % 60;
  return `${hours}h ${remainingMinutes}m`;
}
