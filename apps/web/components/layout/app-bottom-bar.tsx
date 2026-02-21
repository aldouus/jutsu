"use client";

import type { ReactNode } from "react";
import { BottomBar } from "./bottom-bar";
import { BottomBarProvider } from "./bottom-bar/context";
import {
  AuthButtons,
  type AuthButtonsProps,
  HomeButton,
  SettingsButton,
} from "./bottom-bar/items";

interface AppBottomBarProps {
  children: ReactNode;
  user?: AuthButtonsProps["user"];
}

export function AppBottomBar({ children, user }: AppBottomBarProps) {
  return (
    <BottomBarProvider
      defaultOptions={{
        left: <HomeButton />,
        right: (
          <>
            <SettingsButton />
            <AuthButtons user={user} />
          </>
        ),
      }}
    >
      {children}
      <BottomBar />
    </BottomBarProvider>
  );
}

interface AppBottomBarShellProps {
  children: ReactNode;
  userSlot: ReactNode;
  bottomBarSlot?: ReactNode;
}

export function AppBottomBarShell({
  children,
  userSlot,
  bottomBarSlot,
}: AppBottomBarShellProps) {
  return (
    <BottomBarProvider
      defaultOptions={{
        left: <HomeButton />,
        right: userSlot,
      }}
    >
      {children}
      {bottomBarSlot ?? <BottomBar />}
    </BottomBarProvider>
  );
}
