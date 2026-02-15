"use client";

import { EyeIcon, EyeOffIcon } from "lucide-react";
import { REGEXP_ONLY_DIGITS } from "input-otp";
import { QRCodeSVG } from "qrcode.react";
import { useState, useTransition } from "react";
import { enable2faAction } from "@/app/(app)/settings/profile/actions";
import { Button } from "@/components/ui/button";
import {
  InputOTP,
  InputOTPGroup,
  InputOTPSlot,
} from "@/components/ui/input-otp";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";

interface TotpSetupPanelProps {
  provisioningUri: string;
  secret: string;
  onSuccess: () => void;
  onCancel: () => void;
}

export function TotpSetupPanel({
  provisioningUri,
  secret,
  onSuccess,
  onCancel,
}: TotpSetupPanelProps) {
  const [code, setCode] = useState("");
  const [showSecret, setShowSecret] = useState(false);
  const [isPending, startTransition] = useTransition();

  const handleVerify = () => {
    startTransition(async () => {
      const result = await enable2faAction(code);
      if (result.success) {
        toastManager.add({ title: "2FA enabled", type: "success" });
        onSuccess();
      } else {
        toastManager.add({
          title: result.error ?? "Invalid code",
          type: "error",
        });
      }
    });
  };

  return (
    <div className="flex flex-col gap-3 p-3">
      <div className="flex items-start gap-4">
        <div className="shrink-0 rounded-lg border bg-white p-2">
          <QRCodeSVG value={provisioningUri} size={160} level="M" />
        </div>

        <div className="flex min-w-0 flex-1 flex-col gap-2">
          <div>
            <p className="font-medium text-sm">Scan QR code</p>
            <p className="text-muted-foreground text-xs">
              Scan this code with your authenticator app (Google Authenticator,
              Authy, 1Password, etc.)
            </p>
          </div>

          <div>
            <button
              type="button"
              onClick={() => setShowSecret(!showSecret)}
              className="mb-1 inline-flex items-center gap-1 text-muted-foreground text-xs hover:text-foreground"
            >
              {showSecret ? (
                <EyeOffIcon className="size-3" />
              ) : (
                <EyeIcon className="size-3" />
              )}
              {showSecret ? "Hide secret key" : "Show secret key"}
            </button>
            {showSecret && (
              <code className="block break-all rounded bg-muted px-2 py-1 font-mono text-xs">
                {secret}
              </code>
            )}
          </div>

          <InputOTP
            maxLength={6}
            pattern={REGEXP_ONLY_DIGITS}
            value={code}
            onChange={setCode}
            disabled={isPending}
            autoFocus
          >
            <InputOTPGroup>
              <InputOTPSlot index={0} />
              <InputOTPSlot index={1} />
              <InputOTPSlot index={2} />
              <InputOTPSlot index={3} />
              <InputOTPSlot index={4} />
              <InputOTPSlot index={5} />
            </InputOTPGroup>
          </InputOTP>
        </div>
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
                disabled={isPending}
              >
                Cancel
              </Button>
            }
          />
          <ToolbarButton
            render={
              <Button
                size="sm"
                type="button"
                onClick={handleVerify}
                disabled={isPending || code.length < 6}
              >
                {isPending ? "Verifying..." : "Verify and enable"}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </div>
  );
}
