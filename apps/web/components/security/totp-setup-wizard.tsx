"use client";

import { useEffect, useState } from "react";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { BackupCodesPanel } from "./backup-codes-panel";
import { TotpSetupPanel } from "./totp-setup-panel";

type Step = "backup-codes" | "qr-setup";

interface TotpSetupWizardProps {
  setupData: {
    secret: string;
    provisioningUri: string;
    backupCodes: string[];
  };
  onComplete: () => void;
  onCancel: () => void;
}

export function useTotpSetupWizard() {
  const { setPanelContent, setPanelOpen } = useBottomBar();
  const [isOpen, setIsOpen] = useState(false);
  const [wizardProps, setWizardProps] = useState<TotpSetupWizardProps | null>(
    null,
  );

  const open = (props: TotpSetupWizardProps) => {
    setWizardProps({
      setupData: props.setupData,
      onComplete: () => {
        setIsOpen(false);
        props.onComplete();
      },
      onCancel: () => {
        setIsOpen(false);
        props.onCancel();
      },
    });
    setIsOpen(true);
  };

  const close = () => setIsOpen(false);

  useEffect(() => {
    if (isOpen && wizardProps) {
      setPanelContent(
        <TotpSetupWizardPanel
          setupData={wizardProps.setupData}
          onComplete={wizardProps.onComplete}
          onCancel={wizardProps.onCancel}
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
  }, [isOpen, wizardProps, setPanelContent, setPanelOpen]);

  return { isOpen, open, close };
}

function TotpSetupWizardPanel({
  setupData,
  onComplete,
  onCancel,
}: TotpSetupWizardProps) {
  const [step, setStep] = useState<Step>("backup-codes");

  if (step === "backup-codes") {
    return (
      <BackupCodesPanel
        backupCodes={setupData.backupCodes}
        onAcknowledge={() => setStep("qr-setup")}
        onCancel={onCancel}
      />
    );
  }

  return (
    <TotpSetupPanel
      provisioningUri={setupData.provisioningUri}
      secret={setupData.secret}
      onSuccess={onComplete}
      onCancel={onCancel}
    />
  );
}
