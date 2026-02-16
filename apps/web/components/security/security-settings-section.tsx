"use client";

import { ShieldCheckIcon, ShieldOffIcon } from "lucide-react";
import { useState, useTransition } from "react";
import { setup2faAction } from "@/app/(app)/settings/profile/actions";
import { Button } from "@/components/ui/button";
import { toastManager } from "@/components/ui/toast";
import { PasskeyList } from "./passkey-list";
import { PasskeyRegister } from "./passkey-register";
import { SSHKeyAdd } from "./ssh-key-add";
import { SSHKeyList } from "./ssh-key-list";
import { useTotpDisablePanel } from "./totp-disable-panel";
import { useTotpSetupWizard } from "./totp-setup-wizard";

interface SecuritySettingsSectionProps {
  totpEnabled: boolean;
}

export function SecuritySettingsSection({
  totpEnabled: initialTotpEnabled,
}: SecuritySettingsSectionProps) {
  const [totpEnabled, setTotpEnabled] = useState(initialTotpEnabled);
  const [is2faPending, start2faTransition] = useTransition();
  const wizard = useTotpSetupWizard();
  const disablePanel = useTotpDisablePanel();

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
            <Button
              variant="destructive-outline"
              size="sm"
              onClick={() =>
                disablePanel.open({
                  onSuccess: () => setTotpEnabled(false),
                })
              }
            >
              <ShieldOffIcon className="size-4" />
              Disable 2FA
            </Button>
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

      <hr className="border-border" />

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

      <hr className="border-border" />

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
