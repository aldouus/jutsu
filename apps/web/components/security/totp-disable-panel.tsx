"use client";

import { REGEXP_ONLY_DIGITS } from "input-otp";
import { ShieldOffIcon } from "lucide-react";
import { useEffect, useState, useTransition } from "react";
import { disable2faAction } from "@/app/(app)/settings/profile/actions";
import { Button } from "@/components/ui/button";
import {
  InputOTP,
  InputOTPGroup,
  InputOTPSlot,
} from "@/components/ui/input-otp";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";
import { useBottomBar } from "@/components/layout/bottom-bar/context";

interface TotpDisablePanelProps {
  onSuccess: () => void;
  onCancel: () => void;
}

function TotpDisablePanelContent({
  onSuccess,
  onCancel,
}: TotpDisablePanelProps) {
  const [code, setCode] = useState("");
  const [isPending, startTransition] = useTransition();

  const handleDisable = () => {
    startTransition(async () => {
      const result = await disable2faAction(code);
      if (result.success) {
        toastManager.add({ title: "2FA disabled", type: "success" });
        onSuccess();
      } else {
        toastManager.add({
          title: result.error ?? "Failed to disable 2FA",
          type: "error",
        });
      }
    });
  };

  return (
    <div className="flex flex-col gap-3 p-3">
      <div>
        <p className="font-medium text-sm">Disable two-factor authentication</p>
        <p className="text-muted-foreground text-xs">
          Enter the 6-digit code from your authenticator app to confirm
          disabling 2FA. This will make your account less secure.
        </p>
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
                variant="destructive"
                size="sm"
                type="button"
                onClick={handleDisable}
                disabled={isPending || code.length < 6}
              >
                <ShieldOffIcon className="size-4" />
                {isPending ? "Disabling..." : "Disable 2FA"}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </div>
  );
}

export function useTotpDisablePanel() {
  const { setPanelContent, setPanelOpen } = useBottomBar();
  const [isOpen, setIsOpen] = useState(false);
  const [callbacks, setCallbacks] = useState<{
    onSuccess: () => void;
  } | null>(null);

  const open = (opts: { onSuccess: () => void }) => {
    setCallbacks(opts);
    setIsOpen(true);
  };

  const close = () => setIsOpen(false);

  useEffect(() => {
    if (isOpen && callbacks) {
      setPanelContent(
        <TotpDisablePanelContent
          onSuccess={() => {
            setIsOpen(false);
            callbacks.onSuccess();
          }}
          onCancel={() => setIsOpen(false)}
        />,
      );
      setPanelOpen(true);
    } else {
      setPanelContent(null);
      setPanelOpen(false);
    }

    return () => {
      setPanelContent(null);
    };
  }, [isOpen, callbacks, setPanelContent, setPanelOpen]);

  return { isOpen, open, close };
}
