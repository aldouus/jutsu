"use client";

import type { ComponentType, ReactNode } from "react";
import { Button } from "@/components/ui/button";
import { Tooltip, TooltipPopup, TooltipTrigger } from "@/components/ui/tooltip";
import { useBottomBarDisplayMode } from "./display-mode-context";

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
  const displayMode = useBottomBarDisplayMode();
  const showIcon = displayMode !== "text_only";
  const showText = displayMode !== "icons_only";

  const iconElement = showIcon && <Icon className="size-4" />;
  const textElement = showText && (
    <span
      className={
        displayMode === "text_and_icons" ? "hidden sm:inline" : undefined
      }
    >
      {children ?? label}
    </span>
  );

  const button = (
    <Button
      variant={variant}
      size={showText ? "sm" : "icon-sm"}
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
        <TooltipPopup>{label}</TooltipPopup>
      </Tooltip>
    );
  }

  return button;
}
