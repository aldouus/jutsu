"use client";

import type { ReactNode } from "react";
import { BottomBar } from "./bottom-bar";
import { BottomBarProvider } from "./bottom-bar/context";
import {
  AuthButtons,
  type AuthButtonsProps,
  HomeButton,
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
        right: <AuthButtons user={user} />,
      }}
    >
      <BottomBar />
      {children}
    </BottomBarProvider>
  );
}

interface AppBottomBarShellProps {
  children: ReactNode;
  userSlot: ReactNode;
}

export function AppBottomBarShell({
  children,
  userSlot,
}: AppBottomBarShellProps) {
  return (
    <BottomBarProvider
      defaultOptions={{
        left: <HomeButton />,
        right: userSlot,
      }}
    >
      <BottomBar />
      {children}
    </BottomBarProvider>
  );
}
