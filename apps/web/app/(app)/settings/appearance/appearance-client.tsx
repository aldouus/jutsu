"use client";

import {
  CodeIcon,
  HomeIcon,
  GitPullRequestIcon,
  PaletteIcon,
  SettingsIcon,
  UserIcon,
} from "lucide-react";
import Link from "next/link";
import { useTransition } from "react";
import { BarButton } from "@/components/layout/bottom-bar/bar-button";
import {
  useBottomBarDisplayMode,
  useSetBottomBarDisplayMode,
} from "@/components/layout/bottom-bar/display-mode-context";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { toastManager } from "@/components/ui/toast";
import type { BottomBarDisplayMode } from "@/lib/types/preferences";
import { updateBottomBarDisplayModeAction } from "./actions";

interface AppearanceSettingsClientProps {
  userId: string;
  currentMode: BottomBarDisplayMode;
}

const displayModeOptions: {
  value: BottomBarDisplayMode;
  label: string;
  description: string;
}[] = [
  {
    value: "text_only",
    label: "Text only",
    description: "Show button labels without icons",
  },
  {
    value: "text_and_icons",
    label: "Text & Icons",
    description: "Show both icons and text labels (default)",
  },
  {
    value: "icons_only",
    label: "Icons only",
    description: "Show icons with tooltips on hover",
  },
];

function PreviewBar({ mode }: { mode: BottomBarDisplayMode }) {
  const showIcon = mode !== "text_only";
  const showText = mode !== "icons_only";

  const items = [
    { icon: HomeIcon, label: "Home" },
    { icon: CodeIcon, label: "Code" },
    { icon: GitPullRequestIcon, label: "PRs" },
    { icon: SettingsIcon, label: "Settings" },
  ];

  return (
    <div className="flex items-center gap-1 rounded-lg border bg-background p-1.5">
      {items.map(({ icon: Icon, label }) => (
        <div
          key={label}
          className="flex items-center gap-1.5 rounded-md bg-muted/50 px-2 py-1 text-muted-foreground text-xs"
        >
          {showIcon && <Icon className="size-3.5" />}
          {showText && <span>{label}</span>}
        </div>
      ))}
    </div>
  );
}

export function AppearanceSettingsClient({
  userId,
  currentMode,
}: AppearanceSettingsClientProps) {
  const [isPending, startTransition] = useTransition();
  const setDisplayMode = useSetBottomBarDisplayMode();
  const activeMode = useBottomBarDisplayMode();

  useBottomBarLayout({
    left: (
      <BarButton
        label="Home"
        icon={HomeIcon}
        render={<Link href="/" />}
      />
    ),
    center: (
      <BarButton
        label="Profile"
        icon={UserIcon}
        render={<Link href="/settings/profile" />}
      />
    ),
  });

  const handleModeChange = (mode: BottomBarDisplayMode) => {
    setDisplayMode(mode);
    startTransition(async () => {
      const result = await updateBottomBarDisplayModeAction(userId, mode);
      if (result.success) {
        toastManager.add({
          title: "Display mode updated",
          type: "success",
        });
      } else {
        setDisplayMode(currentMode);
        toastManager.add({
          title: result.error ?? "Failed to update display mode",
          type: "error",
        });
      }
    });
  };

  return (
    <main className="container mx-auto max-w-2xl p-6">
      <h1 className="mb-8 font-semibold text-2xl">Appearance</h1>

      <div className="space-y-8">
        <section>
          <h2 className="mb-2 font-medium text-lg">Bottom Bar Display</h2>
          <p className="mb-4 text-muted-foreground text-sm">
            Choose how buttons are displayed in the bottom navigation bar.
          </p>

          <div className="mb-6">
            <PreviewBar mode={activeMode} />
          </div>

          <fieldset disabled={isPending} className="space-y-3">
            {displayModeOptions.map((option) => (
              <label
                key={option.value}
                className="flex cursor-pointer items-center gap-3 rounded-lg border p-3 transition-colors has-[:checked]:border-primary has-[:checked]:bg-primary/5 hover:bg-muted/50"
              >
                <input
                  type="radio"
                  name="display-mode"
                  value={option.value}
                  checked={activeMode === option.value}
                  onChange={() => handleModeChange(option.value)}
                  className="size-4 accent-primary"
                />
                <div>
                  <div className="font-medium text-sm">{option.label}</div>
                  <div className="text-muted-foreground text-xs">
                    {option.description}
                  </div>
                </div>
              </label>
            ))}
          </fieldset>
        </section>
      </div>
    </main>
  );
}
