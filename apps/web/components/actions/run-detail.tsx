"use client";

import { RunStatusBadge } from "./run-status-badge";
import { formatRelativeTime } from "@/lib/utils";

interface RunDetailProps {
  run: {
    id: string;
    workflow_id: string;
    run_number: number;
    title?: string;
    status: string;
    event: string;
    ref?: string;
    sha?: string;
    started_at?: string;
    completed_at?: string;
    inserted_at: string;
  };
  onRerun?: () => void;
  onCancel?: () => void;
}

export function RunDetail({ run, onRerun, onCancel }: RunDetailProps) {
  const ref = run.ref?.replace("refs/heads/", "") ?? "";
  const isActive = run.status === "queued" || run.status === "in_progress";

  return (
    <div className="space-y-4">
      <div className="flex items-start justify-between gap-4">
        <div>
          <h1 className="flex items-center gap-3 text-xl font-semibold text-neutral-900 dark:text-neutral-100">
            <RunStatusBadge status={run.status} size={24} />
            {run.title || run.workflow_id}
            <span className="text-neutral-500">#{run.run_number}</span>
          </h1>
          <div className="mt-2 flex flex-wrap items-center gap-3 text-sm text-neutral-500">
            <span className="rounded bg-neutral-100 px-2 py-0.5 text-xs font-medium dark:bg-neutral-800">
              {run.event}
            </span>
            {ref && <span>{ref}</span>}
            {run.sha && (
              <code className="font-mono text-xs">{run.sha.slice(0, 7)}</code>
            )}
            <span>{formatRelativeTime(run.inserted_at)}</span>
          </div>
        </div>
        <div className="flex shrink-0 gap-2">
          {isActive && onCancel && (
            <button
              type="button"
              onClick={onCancel}
              className="rounded-md border border-neutral-300 px-3 py-1.5 text-sm font-medium text-neutral-700 transition-colors hover:bg-neutral-50 dark:border-neutral-700 dark:text-neutral-300 dark:hover:bg-neutral-800"
            >
              Cancel
            </button>
          )}
          {!isActive && onRerun && (
            <button
              type="button"
              onClick={onRerun}
              className="rounded-md bg-neutral-900 px-3 py-1.5 text-sm font-medium text-white transition-colors hover:bg-neutral-800 dark:bg-neutral-100 dark:text-neutral-900 dark:hover:bg-neutral-200"
            >
              Re-run
            </button>
          )}
        </div>
      </div>
    </div>
  );
}
