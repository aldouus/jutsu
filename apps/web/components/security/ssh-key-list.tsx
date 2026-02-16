"use client";

import { KeyRoundIcon, TrashIcon } from "lucide-react";
import { useEffect, useState, useTransition } from "react";
import {
  deleteSSHKeyAction,
  listSSHKeysAction,
} from "@/app/(app)/settings/profile/ssh-key-actions";
import { Button } from "@/components/ui/button";
import { CopyButton } from "@/components/ui/copy-button";
import { toastManager } from "@/components/ui/toast";

interface SSHKey {
  id: string;
  name: string | null;
  key_type: string;
  fingerprint_sha256: string;
  created_at: string;
  last_used_at: string | null;
}

function truncateFingerprint(fingerprint: string) {
  if (fingerprint.length <= 20) return fingerprint;
  return `${fingerprint.slice(0, 16)}...`;
}

export function SSHKeyList() {
  const [sshKeys, setSshKeys] = useState<SSHKey[]>([]);
  const [isPending, startTransition] = useTransition();

  const refresh = () => {
    startTransition(async () => {
      const result = await listSSHKeysAction();
      if (result.success && result.sshKeys) {
        setSshKeys(result.sshKeys);
      }
    });
  };

  useEffect(() => {
    refresh();
  }, []);

  useEffect(() => {
    const handler = () => refresh();
    window.addEventListener("sshKeyAdded", handler);
    return () => window.removeEventListener("sshKeyAdded", handler);
  }, []);

  const handleDelete = (id: string) => {
    startTransition(async () => {
      const result = await deleteSSHKeyAction(id);
      if (result.success) {
        setSshKeys((curr) => curr.filter((k) => k.id !== id));
        toastManager.add({ title: "SSH key deleted", type: "success" });
      } else {
        toastManager.add({
          title: result.error ?? "Failed to delete",
          type: "error",
        });
      }
    });
  };

  if (sshKeys.length === 0) {
    return <p className="text-muted-foreground text-sm">No SSH keys added.</p>;
  }

  return (
    <div className="space-y-2">
      {sshKeys.map((key) => (
        <div
          key={key.id}
          className="flex items-center gap-3 rounded-md border px-3 py-2.5"
        >
          <KeyRoundIcon className="size-4 shrink-0 text-muted-foreground" />
          <div className="flex min-w-0 flex-1 items-center gap-x-3 gap-y-1">
            <span className="shrink-0 font-medium text-sm">
              {key.name ?? "Unnamed key"}
            </span>
            <span className="shrink-0 rounded bg-muted px-1.5 py-0.5 font-mono text-muted-foreground text-xs">
              {key.key_type}
            </span>
            <span className="shrink-0 font-mono text-muted-foreground text-xs">
              {truncateFingerprint(key.fingerprint_sha256)}
            </span>
            <CopyButton value={key.fingerprint_sha256} />
            <span className="ml-auto shrink-0 text-muted-foreground text-xs">
              Added {new Date(key.created_at).toLocaleDateString()}
              {key.last_used_at &&
                ` \u00b7 Last used ${new Date(key.last_used_at).toLocaleDateString()}`}
            </span>
          </div>
          <Button
            variant="ghost"
            size="icon-sm"
            onClick={() => handleDelete(key.id)}
            disabled={isPending}
            className="shrink-0"
          >
            <TrashIcon className="size-3.5" />
          </Button>
        </div>
      ))}
    </div>
  );
}
