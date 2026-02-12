"use client";

import { startRegistration } from "@simplewebauthn/browser";
import { KeyRoundIcon, PlusIcon } from "lucide-react";
import { useState, useTransition } from "react";
import {
  getRegistrationOptions,
  verifyRegistration,
} from "@/app/(app)/settings/profile/passkey-actions";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { toastManager } from "@/components/ui/toast";

export function PasskeyRegister() {
  const [isPending, startTransition] = useTransition();
  const [showNameInput, setShowNameInput] = useState(false);
  const [name, setName] = useState("");
  const [pendingResponse, setPendingResponse] = useState<Record<
    string,
    unknown
  > | null>(null);
  const [pendingChallengeId, setPendingChallengeId] = useState<string | null>(
    null,
  );

  const handleAdd = () => {
    startTransition(async () => {
      const optionsResult = await getRegistrationOptions();
      if (!optionsResult.success || !optionsResult.options) {
        toastManager.add({
          title: optionsResult.error ?? "Failed to start registration",
          type: "error",
        });
        return;
      }

      const options = optionsResult.options;

      try {
        const credential = await startRegistration({
          optionsJSON: {
            challenge: options.challenge,
            rp: options.rp,
            user: options.user,
            pubKeyCredParams:
              options.pubKeyCredParams as PublicKeyCredentialParameters[],
            timeout: options.timeout,
            attestation: options.attestation as AttestationConveyancePreference,
            authenticatorSelection:
              options.authenticatorSelection as AuthenticatorSelectionCriteria,
            excludeCredentials: options.excludeCredentials.map((c) => ({
              ...c,
              type: c.type as "public-key",
            })),
          },
        });

        setPendingResponse(credential as unknown as Record<string, unknown>);
        setPendingChallengeId(options.challenge_id);
        setShowNameInput(true);
      } catch (error) {
        if (error instanceof Error && error.name === "NotAllowedError") {
          return;
        }
        toastManager.add({
          title: "Passkey registration was cancelled or failed",
          type: "error",
        });
      }
    });
  };

  const handleSave = () => {
    if (!pendingResponse || !pendingChallengeId) return;

    startTransition(async () => {
      const result = await verifyRegistration(
        pendingChallengeId,
        pendingResponse,
        name.trim() || undefined,
      );

      if (result.success) {
        toastManager.add({ title: "Passkey added", type: "success" });
        setShowNameInput(false);
        setName("");
        setPendingResponse(null);
        setPendingChallengeId(null);
        window.dispatchEvent(new CustomEvent("passkeyRegistered"));
      } else {
        toastManager.add({
          title: result.error ?? "Failed to register passkey",
          type: "error",
        });
      }
    });
  };

  if (showNameInput) {
    return (
      <div className="flex items-center gap-2">
        <Input
          value={name}
          onChange={(e) => setName(e.target.value)}
          placeholder="Name this passkey (e.g. MacBook Touch ID)"
          className="w-64"
          autoFocus
          onKeyDown={(e) => {
            if (e.key === "Enter") handleSave();
          }}
        />
        <Button size="sm" onClick={handleSave} disabled={isPending}>
          {isPending ? "Saving..." : "Save"}
        </Button>
        <Button
          variant="ghost"
          size="sm"
          onClick={() => {
            setShowNameInput(false);
            handleSave();
          }}
        >
          Skip
        </Button>
      </div>
    );
  }

  return (
    <Button
      variant="outline"
      size="sm"
      onClick={handleAdd}
      disabled={isPending}
    >
      <KeyRoundIcon className="size-4" />
      {isPending ? "Setting up..." : "Add passkey"}
    </Button>
  );
}
