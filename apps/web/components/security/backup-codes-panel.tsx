"use client";

import { Check, Copy, DownloadIcon } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useCallback, useEffect, useRef, useState } from "react";
import { Button } from "@/components/ui/button";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";
import { easeInOut } from "@/lib/animations/easings";

interface BackupCodesPanelProps {
  backupCodes: string[];
  onAcknowledge: () => void;
  onCancel: () => void;
}

export function BackupCodesPanel({
  backupCodes,
  onAcknowledge,
  onCancel,
}: BackupCodesPanelProps) {
  const [copied, setCopied] = useState(false);
  const timeoutRef = useRef<NodeJS.Timeout>(undefined);

  useEffect(() => {
    return () => {
      if (timeoutRef.current) clearTimeout(timeoutRef.current);
    };
  }, []);

  const handleCopy = useCallback(async () => {
    await navigator.clipboard.writeText(backupCodes.join("\n"));
    setCopied(true);
    if (timeoutRef.current) clearTimeout(timeoutRef.current);
    timeoutRef.current = setTimeout(() => setCopied(false), 2000);
  }, [backupCodes]);

  const handleDownload = useCallback(() => {
    const content = `Jutsu Backup Codes\n${"=".repeat(20)}\n\nStore these codes in a safe place. Each code can only be used once.\n\n${backupCodes.join("\n")}\n`;
    const blob = new Blob([content], { type: "text/plain" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = "jutsu-backup-codes.txt";
    a.click();
    URL.revokeObjectURL(url);
  }, [backupCodes]);

  return (
    <div className="flex flex-col gap-3 p-3">
      <div>
        <p className="font-medium text-sm">Recovery codes</p>
        <p className="text-muted-foreground text-xs">
          Save these codes somewhere safe. Each code can only be used once to
          sign in if you lose access to your authenticator.
        </p>
      </div>

      <div className="grid grid-cols-2 gap-x-6 gap-y-1 rounded-md bg-muted px-3 py-2 font-mono text-sm">
        {backupCodes.map((code) => (
          <span key={code}>{code}</span>
        ))}
      </div>

      <div className="flex items-center gap-2">
        <Button variant="outline" size="sm" onClick={handleCopy}>
          <AnimatePresence mode="wait" initial={false}>
            {copied ? (
              <motion.span key="check" className="inline-flex">
                <Check className="size-4" />
              </motion.span>
            ) : (
              <motion.span
                key="copy"
                initial={{ scale: 0.5, opacity: 0, filter: "blur(4px)" }}
                animate={{ scale: 1, opacity: 1, filter: "blur(0px)" }}
                exit={{ scale: 0.5, opacity: 0, filter: "blur(4px)" }}
                transition={{
                  duration: 0.07,
                  type: "tween",
                  ease: easeInOut.quad,
                }}
                className="inline-flex"
              >
                <Copy className="size-4" />
              </motion.span>
            )}
          </AnimatePresence>
          {copied ? "Copied" : "Copy"}
        </Button>
        <Button variant="outline" size="sm" onClick={handleDownload}>
          <DownloadIcon className="size-4" />
          Download
        </Button>
      </div>

      <Toolbar className="justify-end">
        <ToolbarGroup>
          <ToolbarButton
            render={
              <Button
                variant="ghost"
                size="sm"
                type="button"
                onClick={onCancel}
              >
                Cancel
              </Button>
            }
          />
          <ToolbarButton
            render={
              <Button size="sm" type="button" onClick={onAcknowledge}>
                I've saved my codes
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </div>
  );
}
