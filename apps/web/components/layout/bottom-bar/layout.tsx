"use client";

import { type ReactNode, useEffect } from "react";
import { useBottomBar } from "./context";
import {
  AuthButtons,
  type AuthButtonsProps,
  BackButton,
  HomeButton,
  SettingsButton,
} from "./items";

interface UseBottomBarLayoutOptions {
  left?: ReactNode;
  center?: ReactNode;
  right?: ReactNode;
}

export function useBottomBarLayout({
  left,
  center,
  right,
}: UseBottomBarLayoutOptions = {}) {
  const { setLeftItems, setCenterItems, setRightItems } = useBottomBar();

  useEffect(() => {
    if (left !== undefined) setLeftItems(left);
    if (center !== undefined) setCenterItems(center);
    if (right !== undefined) setRightItems(right);

    return () => {
      setLeftItems(undefined);
      setCenterItems(undefined);
      setRightItems(undefined);
    };
  }, [left, center, right, setLeftItems, setCenterItems, setRightItems]);
}

export function useDefaultBottomBar(
  user?: AuthButtonsProps["user"],
  additionalLeft?: React.ReactNode,
) {
  useBottomBarLayout({
    left: (
      <>
        <HomeButton />
        <BackButton />
        {additionalLeft}
      </>
    ),
    right: (
      <>
        <SettingsButton />
        <AuthButtons user={user} />
      </>
    ),
  });
}
