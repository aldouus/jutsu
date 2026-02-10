"use client";

import { KeyRoundIcon, PencilIcon, TrashIcon } from "lucide-react";
import { useEffect, useState, useTransition } from "react";
import { toastManager } from "@/components/ui/toast";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import {
  deletePasskeyAction,
  listPasskeysAction,
  renamePasskeyAction,
} from "@/app/(app)/settings/profile/passkey-actions";

interface Passkey {
  id: string;
  name: string | null;
  created_at: string;
  last_used_at: string | null;
}

export function PasskeyList() {
  const [passkeys, setPasskeys] = useState<Passkey[]>([]);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [editName, setEditName] = useState("");
  const [isPending, startTransition] = useTransition();

  const refresh = () => {
    startTransition(async () => {
      const result = await listPasskeysAction();
      if (result.success && result.passkeys) {
        setPasskeys(result.passkeys);
      }
    });
  };

  useEffect(() => {
    refresh();
  }, []);

  useEffect(() => {
    const handler = () => refresh();
    window.addEventListener("passkeyRegistered", handler);
    return () => window.removeEventListener("passkeyRegistered", handler);
  }, []);

  const handleRename = (passkey: Passkey) => {
    setEditingId(passkey.id);
    setEditName(passkey.name ?? "");
  };

  const handleSaveRename = (id: string) => {
    startTransition(async () => {
      const result = await renamePasskeyAction(id, editName);
      if (result.success) {
        setEditingId(null);
        refresh();
      } else {
        toastManager.add({
          title: result.error ?? "Failed to rename",
          type: "error",
        });
      }
    });
  };

  const handleDelete = (id: string) => {
    startTransition(async () => {
      const result = await deletePasskeyAction(id);
      if (result.success) {
        setPasskeys((prev) => prev.filter((p) => p.id !== id));
        toastManager.add({ title: "Passkey deleted", type: "success" });
      } else {
        toastManager.add({
          title: result.error ?? "Failed to delete",
          type: "error",
        });
      }
    });
  };

  if (passkeys.length === 0) {
    return (
      <p className="text-muted-foreground text-sm">No passkeys registered.</p>
    );
  }

  return (
    <div className="space-y-2">
      {passkeys.map((passkey) => (
        <div
          key={passkey.id}
          className="flex items-center justify-between rounded-md border px-3 py-2"
        >
          <div className="flex items-center gap-2">
            <KeyRoundIcon className="size-4 text-muted-foreground" />
            {editingId === passkey.id ? (
              <div className="flex items-center gap-1">
                <Input
                  value={editName}
                  onChange={(e) => setEditName(e.target.value)}
                  className="h-6 w-40 text-sm"
                  autoFocus
                  onKeyDown={(e) => {
                    if (e.key === "Enter") handleSaveRename(passkey.id);
                    if (e.key === "Escape") setEditingId(null);
                  }}
                />
                <Button
                  variant="ghost"
                  size="icon-sm"
                  onClick={() => handleSaveRename(passkey.id)}
                  disabled={isPending}
                >
                  Save
                </Button>
              </div>
            ) : (
              <div>
                <span className="text-sm font-medium">
                  {passkey.name ?? "Unnamed passkey"}
                </span>
                <span className="ml-2 text-muted-foreground text-xs">
                  Added {new Date(passkey.created_at).toLocaleDateString()}
                  {passkey.last_used_at &&
                    ` \u00b7 Last used ${new Date(passkey.last_used_at).toLocaleDateString()}`}
                </span>
              </div>
            )}
          </div>
          <div className="flex items-center gap-1">
            <Button
              variant="ghost"
              size="icon-sm"
              onClick={() => handleRename(passkey)}
              disabled={isPending}
            >
              <PencilIcon className="size-3.5" />
            </Button>
            <Button
              variant="ghost"
              size="icon-sm"
              onClick={() => handleDelete(passkey.id)}
              disabled={isPending}
            >
              <TrashIcon className="size-3.5" />
            </Button>
          </div>
        </div>
      ))}
    </div>
  );
}
