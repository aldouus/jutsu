"use client";

import {
  CheckCircle2Icon,
  CircleDotIcon,
  Loader2Icon,
  XCircleIcon,
  MinusCircleIcon,
} from "lucide-react";

type RunStatus =
  | "queued"
  | "in_progress"
  | "success"
  | "failure"
  | "cancelled"
  | "skipped";

const statusConfig: Record<
  RunStatus,
  { icon: typeof CheckCircle2Icon; color: string; label: string }
> = {
  queued: {
    icon: CircleDotIcon,
    color: "text-neutral-400",
    label: "Queued",
  },
  in_progress: {
    icon: Loader2Icon,
    color: "text-amber-500",
    label: "In progress",
  },
  success: {
    icon: CheckCircle2Icon,
    color: "text-green-500",
    label: "Success",
  },
  failure: {
    icon: XCircleIcon,
    color: "text-red-500",
    label: "Failure",
  },
  cancelled: {
    icon: MinusCircleIcon,
    color: "text-neutral-500",
    label: "Cancelled",
  },
  skipped: {
    icon: MinusCircleIcon,
    color: "text-neutral-400",
    label: "Skipped",
  },
};

interface RunStatusBadgeProps {
  status: string;
  showLabel?: boolean;
  size?: number;
}

export function RunStatusBadge({
  status,
  showLabel = false,
  size = 16,
}: RunStatusBadgeProps) {
  const config = statusConfig[status as RunStatus] ?? statusConfig.queued;
  const Icon = config.icon;

  return (
    <span className={`inline-flex items-center gap-1.5 ${config.color}`}>
      <Icon
        size={size}
        className={status === "in_progress" ? "animate-spin" : ""}
      />
      {showLabel && (
        <span className="text-sm font-medium">{config.label}</span>
      )}
    </span>
  );
}
