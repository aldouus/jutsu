"use client";

import { KeyRoundIcon } from "lucide-react";
import { useState, useTransition } from "react";
import { createSSHKeyAction } from "@/app/(app)/settings/profile/ssh-key-actions";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { toastManager } from "@/components/ui/toast";

export function SSHKeyAdd() {
  const [isPending, startTransition] = useTransition();
  const [showForm, setShowForm] = useState(false);
  const [publicKey, setPublicKey] = useState("");
  const [name, setName] = useState("");
  const [validationErrors, setValidationErrors] = useState<
    Record<string, string[]>
  >({});

  const resetForm = () => {
    setPublicKey("");
    setName("");
    setValidationErrors({});
    setShowForm(false);
  };

  const handleSubmit = () => {
    if (!publicKey.trim()) return;

    setValidationErrors({});
    startTransition(async () => {
      const result = await createSSHKeyAction(
        publicKey.trim(),
        name.trim() || undefined,
      );

      if (result.success) {
        toastManager.add({ title: "SSH key added", type: "success" });
        resetForm();
        window.dispatchEvent(new CustomEvent("sshKeyAdded"));
      } else if (result.validationErrors) {
        setValidationErrors(result.validationErrors);
      } else {
        toastManager.add({
          title: result.error ?? "Failed to add SSH key",
          type: "error",
        });
      }
    });
  };

  if (!showForm) {
    return (
      <Button variant="outline" size="sm" onClick={() => setShowForm(true)}>
        <KeyRoundIcon className="size-4" />
        Add SSH key
      </Button>
    );
  }

  return (
    <div className="space-y-3 rounded-md border p-3">
      <div className="space-y-1.5">
        <label htmlFor="ssh-public-key" className="font-medium text-sm">
          Public key
        </label>
        <textarea
          id="ssh-public-key"
          value={publicKey}
          onChange={(e) => setPublicKey(e.target.value)}
          placeholder="ssh-ed25519 AAAA..."
          rows={3}
          className="flex w-full rounded-md border border-input bg-transparent px-3 py-2 font-mono text-sm shadow-sm placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-ring disabled:cursor-not-allowed disabled:opacity-50"
          disabled={isPending}
        />
        {validationErrors.public_key && (
          <p className="text-destructive text-xs">
            {validationErrors.public_key.join(", ")}
          </p>
        )}
      </div>
      <div className="space-y-1.5">
        <label htmlFor="ssh-key-name" className="font-medium text-sm">
          Name <span className="text-muted-foreground">(optional)</span>
        </label>
        <Input
          id="ssh-key-name"
          value={name}
          onChange={(e) => setName(e.target.value)}
          placeholder="e.g. Work laptop"
          className="w-64"
          disabled={isPending}
        />
        {validationErrors.name && (
          <p className="text-destructive text-xs">
            {validationErrors.name.join(", ")}
          </p>
        )}
      </div>
      <div className="flex items-center gap-2">
        <Button
          size="sm"
          onClick={handleSubmit}
          disabled={isPending || !publicKey.trim()}
        >
          {isPending ? "Adding..." : "Add key"}
        </Button>
        <Button
          variant="ghost"
          size="sm"
          onClick={resetForm}
          disabled={isPending}
        >
          Cancel
        </Button>
      </div>
    </div>
  );
}
