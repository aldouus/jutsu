"use client";

import { RunStatusBadge } from "./run-status-badge";

interface Step {
  id: string;
  step_number: number;
  name: string;
  status: string;
  log_index: number;
  log_length: number;
  started_at?: string;
  completed_at?: string;
}

interface StepListProps {
  steps: Step[];
  selectedStep: number | null;
  onSelectStep: (stepNumber: number) => void;
}

export function StepList({
  steps,
  selectedStep,
  onSelectStep,
}: StepListProps) {
  return (
    <div className="divide-y divide-neutral-200 rounded-lg border border-neutral-200 dark:divide-neutral-800 dark:border-neutral-800">
      {steps.map((step) => {
        const isSelected = selectedStep === step.step_number;
        const duration = getDuration(step.started_at, step.completed_at);

        return (
          <button
            type="button"
            key={step.id}
            onClick={() => onSelectStep(step.step_number)}
            className={`flex w-full items-center gap-3 px-4 py-2.5 text-left transition-colors ${
              isSelected
                ? "bg-neutral-100 dark:bg-neutral-800"
                : "hover:bg-neutral-50 dark:hover:bg-neutral-900"
            }`}
          >
            <RunStatusBadge status={step.status} size={14} />
            <span className="min-w-0 flex-1 truncate text-sm text-neutral-900 dark:text-neutral-100">
              {step.name}
            </span>
            {duration && (
              <span className="shrink-0 text-xs text-neutral-500">
                {duration}
              </span>
            )}
          </button>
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
  const seconds = Math.round(
    (new Date(completedAt).getTime() - new Date(startedAt).getTime()) / 1000,
  );
  if (seconds < 60) return `${seconds}s`;
  const minutes = Math.floor(seconds / 60);
  return `${minutes}m ${seconds % 60}s`;
}
