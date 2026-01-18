"use client";

import type { ReactNode } from "react";
import { useBottomBarLayout } from "./bottom-bar/layout";

interface SetBottomBarProps {
  left?: ReactNode;
  center?: ReactNode;
  right?: ReactNode;
}

export function SetBottomBar({ left, center, right }: SetBottomBarProps) {
  useBottomBarLayout({ left, center, right });
  return null;
}
