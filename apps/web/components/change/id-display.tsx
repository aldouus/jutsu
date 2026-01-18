"use client";

import { CheckIcon, CopyIcon } from "lucide-react";
import { useCallback, useState } from "react";
import { Button } from "@/components/ui/button";

interface IdDisplayProps {
  label: string;
  value: string;
  truncate?: boolean;
}

export function IdDisplay({ label, value, truncate = true }: IdDisplayProps) {
  const [copied, setCopied] = useState(false);

  const handleCopy = useCallback(async () => {
    await navigator.clipboard.writeText(value);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }, [value]);

  const displayValue = truncate ? value.slice(0, 20) : value;

  return (
    <div className="space-y-1 border-t px-3 py-2">
      <span className="text-[10px] text-muted-foreground uppercase tracking-wide">
        {label}:
      </span>
      <div className="flex items-center gap-2">
        <code className="flex-1 truncate rounded bg-muted px-1.5 py-0.5 font-mono text-xs">
          {displayValue}
        </code>
        <Button
          variant="ghost"
          size="icon-xs"
          onClick={handleCopy}
          className="shrink-0"
        >
          {copied ? (
            <CheckIcon className="size-3 text-success" />
          ) : (
            <CopyIcon className="size-3" />
          )}
        </Button>
      </div>
    </div>
  );
}
