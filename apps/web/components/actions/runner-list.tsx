"use client";

import { useState } from "react";
import { TrashIcon } from "lucide-react";
import { RunStatusBadge } from "./run-status-badge";
import { deleteRunnerAction } from "@/lib/dal/repos/actions-server-actions";
import { formatRelativeTime } from "@/lib/utils";

interface Runner {
  id: string;
  uuid: string;
  name: string;
  labels: string[];
  version?: string;
  status: string;
  last_online_at?: string;
  ephemeral: boolean;
  inserted_at: string;
}

interface RunnerListProps {
  runners: Runner[];
}

export function RunnerList({ runners: initialRunners }: RunnerListProps) {
  const [runners, setRunners] = useState(initialRunners);

  const handleDelete = async (id: string) => {
    const result = await deleteRunnerAction(id);
    if (result.success) {
      setRunners((prev) => prev.filter((r) => r.id !== id));
    }
  };

  if (runners.length === 0) {
    return (
      <p className="py-4 text-center text-sm text-neutral-500">
        No runners registered
      </p>
    );
  }

  return (
    <div className="divide-y divide-neutral-200 rounded-lg border border-neutral-200 dark:divide-neutral-800 dark:border-neutral-800">
      {runners.map((runner) => (
        <div
          key={runner.id}
          className="flex items-center gap-4 px-4 py-3"
        >
          <RunStatusBadge
            status={
              runner.status === "idle"
                ? "success"
                : runner.status === "active"
                  ? "in_progress"
                  : "cancelled"
            }
            size={14}
          />
          <div className="min-w-0 flex-1">
            <div className="font-medium text-neutral-900 dark:text-neutral-100">
              {runner.name}
            </div>
            <div className="mt-0.5 flex flex-wrap gap-1">
              {runner.labels.map((label) => (
                <span
                  key={label}
                  className="rounded bg-neutral-100 px-1.5 py-0.5 text-xs text-neutral-600 dark:bg-neutral-800 dark:text-neutral-400"
                >
                  {label}
                </span>
              ))}
            </div>
          </div>
          <div className="shrink-0 text-right text-xs text-neutral-500">
            <div>{runner.status}</div>
            {runner.last_online_at && (
              <div>{formatRelativeTime(runner.last_online_at)}</div>
            )}
          </div>
          <button
            type="button"
            onClick={() => handleDelete(runner.id)}
            className="shrink-0 rounded p-1 text-neutral-400 transition-colors hover:bg-red-50 hover:text-red-500 dark:hover:bg-red-950"
          >
            <TrashIcon size={14} />
          </button>
        </div>
      ))}
    </div>
  );
}
