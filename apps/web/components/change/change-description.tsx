"use client";

import { Badge } from "@/components/ui/badge";
import {
  getConventionalCommitColor,
  parseConventionalCommit,
} from "@/lib/types/change";

interface ChangeDescriptionProps {
  description: string;
}

export function ChangeDescription({ description }: ChangeDescriptionProps) {
  const { type, scope, message } = parseConventionalCommit(description);

  return (
    <div className="space-y-1.5 border-t px-3 py-2">
      <span className="text-[10px] text-muted-foreground uppercase tracking-wide">
        Description:
      </span>
      <div className="flex flex-wrap items-start gap-1.5">
        {type && (
          <Badge variant={getConventionalCommitColor(type)} size="sm">
            {type}
            {scope && `:${scope}`}
          </Badge>
        )}
        <span className="text-sm">{message}</span>
      </div>
    </div>
  );
}
