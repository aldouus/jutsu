"use client";

import { useState } from "react";
import { CopyIcon, CheckIcon } from "lucide-react";
import { createRegistrationTokenAction } from "@/lib/dal/repos/actions-server-actions";

interface RegistrationTokenDialogProps {
  ownerType: string;
  ownerId?: string;
}

export function RegistrationTokenDialog({
  ownerType,
  ownerId,
}: RegistrationTokenDialogProps) {
  const [token, setToken] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);
  const [copied, setCopied] = useState(false);

  const handleGenerate = async () => {
    setLoading(true);
    const result = await createRegistrationTokenAction({
      owner_type: ownerType,
      owner_id: ownerId,
    });
    setLoading(false);

    if (result.token) {
      setToken(result.token);
    }
  };

  const handleCopy = async () => {
    if (!token) return;
    await navigator.clipboard.writeText(token);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  return (
    <div>
      <button
        type="button"
        onClick={handleGenerate}
        disabled={loading}
        className="rounded-md bg-neutral-900 px-3 py-1.5 text-sm font-medium text-white transition-colors hover:bg-neutral-800 disabled:opacity-50 dark:bg-neutral-100 dark:text-neutral-900 dark:hover:bg-neutral-200"
      >
        {loading ? "Generating..." : "Generate registration token"}
      </button>

      {token && (
        <div className="mt-3 rounded-lg border border-neutral-200 p-3 dark:border-neutral-800">
          <p className="mb-2 text-xs text-neutral-500">
            Use this token to register a runner. It expires in 1 hour and can
            only be used once.
          </p>
          <div className="flex items-center gap-2">
            <code className="min-w-0 flex-1 truncate rounded bg-neutral-100 px-2.5 py-1.5 text-xs dark:bg-neutral-800">
              {token}
            </code>
            <button
              type="button"
              onClick={handleCopy}
              className="shrink-0 rounded p-1.5 text-neutral-400 transition-colors hover:text-neutral-600"
            >
              {copied ? (
                <CheckIcon size={14} className="text-green-500" />
              ) : (
                <CopyIcon size={14} />
              )}
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
