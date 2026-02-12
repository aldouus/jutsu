"use client";

import { ShieldCheckIcon, ShieldOffIcon } from "lucide-react";
import { useState, useTransition } from "react";
import {
  disable2faAction,
  setup2faAction,
} from "@/app/(app)/settings/profile/actions";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { toastManager } from "@/components/ui/toast";
import { PasskeyList } from "./passkey-list";
import { PasskeyRegister } from "./passkey-register";
import { SSHKeyAdd } from "./ssh-key-add";
import { SSHKeyList } from "./ssh-key-list";
import { useTotpSetupWizard } from "./totp-setup-wizard";

interface SecuritySettingsSectionProps {
  totpEnabled: boolean;
}

export function SecuritySettingsSection({
  totpEnabled: initialTotpEnabled,
}: SecuritySettingsSectionProps) {
  const [totpEnabled, setTotpEnabled] = useState(initialTotpEnabled);
  const [totpCode, setTotpCode] = useState("");
  const [is2faPending, start2faTransition] = useTransition();
  const wizard = useTotpSetupWizard();

  const handleSetup = () => {
    start2faTransition(async () => {
      const result = await setup2faAction();
      if (result.success && result.secret && result.provisioningUri) {
        wizard.open({
          setupData: {
            secret: result.secret,
            provisioningUri: result.provisioningUri,
            backupCodes: result.backupCodes ?? [],
          },
          onComplete: () => setTotpEnabled(true),
          onCancel: () => {},
        });
      } else {
        toastManager.add({
          title: result.error ?? "Failed to set up 2FA",
          type: "error",
        });
      }
    });
  };

  const handleDisable = () => {
    start2faTransition(async () => {
      const result = await disable2faAction(totpCode);
      if (result.success) {
        setTotpEnabled(false);
        setTotpCode("");
        toastManager.add({ title: "2FA disabled", type: "success" });
      } else {
        toastManager.add({
          title: result.error ?? "Failed",
          type: "error",
        });
      }
    });
  };

  return (
    <>
      <section>
        <h2 className="mb-4 font-medium text-lg">Authenticator App</h2>
        {totpEnabled ? (
          <div className="space-y-3">
            <div className="flex items-center gap-2 text-sm">
              <ShieldCheckIcon className="size-4 text-green-600" />
              <span>Two-factor authentication is enabled</span>
            </div>
            <div className="flex items-center gap-2">
              <Input
                type="text"
                inputMode="numeric"
                pattern="[0-9]*"
                placeholder="Enter code to disable"
                maxLength={6}
                value={totpCode}
                onChange={(e) => setTotpCode(e.target.value)}
                className="w-48"
                disabled={is2faPending}
              />
              <Button
                variant="destructive-outline"
                size="sm"
                disabled={is2faPending || totpCode.length < 6}
                onClick={handleDisable}
              >
                <ShieldOffIcon className="size-4" />
                Disable 2FA
              </Button>
            </div>
          </div>
        ) : (
          <div className="space-y-3">
            <p className="text-muted-foreground text-sm">
              Add an extra layer of security to your account with a time-based
              one-time password.
            </p>
            <Button
              variant="outline"
              size="sm"
              disabled={is2faPending}
              onClick={handleSetup}
            >
              <ShieldCheckIcon className="size-4" />
              Set up 2FA
            </Button>
          </div>
        )}
      </section>

      <section>
        <h2 className="mb-4 font-medium text-lg">Passkeys</h2>
        <div className="space-y-3">
          <p className="text-muted-foreground text-sm">
            Sign in with your fingerprint, face, or device PIN instead of a
            password.
          </p>
          <PasskeyList />
          <PasskeyRegister />
        </div>
      </section>

      <section>
        <h2 className="mb-4 font-medium text-lg">SSH Keys</h2>
        <div className="space-y-3">
          <p className="text-muted-foreground text-sm">
            SSH keys allow you to authenticate Git operations over SSH.
          </p>
          <SSHKeyList />
          <SSHKeyAdd />
        </div>
      </section>
    </>
  );
}
