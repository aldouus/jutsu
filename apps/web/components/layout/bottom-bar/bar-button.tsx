"use client";

import type { ComponentType, ReactNode } from "react";
import { Button } from "@/components/ui/button";
import { Tooltip, TooltipPopup, TooltipTrigger } from "@/components/ui/tooltip";
import { useBottomBarDisplayMode } from "./display-mode-context";
import { useBottomBarCompact } from "./size-context";
import { useIsMobile } from "./use-is-mobile";

interface BarButtonProps {
  label: string;
  icon: ComponentType<{ className?: string }>;
  iconPosition?: "start" | "end";
  render?: React.ReactElement<Record<string, unknown>>;
  onClick?: () => void;
  disabled?: boolean;
  variant?: "ghost" | "outline" | "default";
  children?: ReactNode;
}

export function BarButton({
  label,
  icon: Icon,
  iconPosition = "start",
  render,
  onClick,
  disabled,
  variant = "ghost",
  children,
}: BarButtonProps) {
  const userMode = useBottomBarDisplayMode();
  const compact = useBottomBarCompact();
  const isMobile = useIsMobile();

  // Smart merge: on mobile, cap text_and_icons to icons_only
  const displayMode =
    isMobile && userMode === "text_and_icons" ? "icons_only" : userMode;

  const showIcon = displayMode !== "text_only";
  const showText = displayMode !== "icons_only";

  const iconSize = compact ? "size-3.5" : "size-4";
  const iconElement = showIcon && <Icon className={iconSize} />;
  const textElement = showText && (
    <span
      className={
        displayMode === "text_and_icons" ? "hidden sm:inline" : undefined
      }
    >
      {children ?? label}
    </span>
  );

  const buttonSize = showText
    ? compact
      ? "xs"
      : "sm"
    : compact
      ? "icon-xs"
      : "icon-sm";

  const button = (
    <Button
      variant={variant}
      size={buttonSize}
      render={render}
      onClick={onClick}
      disabled={disabled}
    >
      {iconPosition === "start" ? (
        <>
          {iconElement}
          {textElement}
        </>
      ) : (
        <>
          {textElement}
          {iconElement}
        </>
      )}
    </Button>
  );

  if (displayMode === "icons_only") {
    return (
      <Tooltip>
        <TooltipTrigger
          render={button as React.ReactElement<Record<string, unknown>>}
        />
        <TooltipPopup side="top" sideOffset={8}>
          {label}
        </TooltipPopup>
      </Tooltip>
    );
  }

  return button;
}
