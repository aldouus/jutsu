"use client";

import { motion as m } from "motion/react";
import type { ReactNode } from "react";

export interface BottomBarItemProps {
  id: string;
  children: ReactNode;
}

export function BottomBarItem({ id, children }: BottomBarItemProps) {
  return (
    <m.div
      layoutId={`bottom-bar-item-${id}`}
      initial={{ opacity: 0, scale: 0.8, filter: "blur(4px)" }}
      animate={{ opacity: 1, scale: 1, filter: "blur(0px)" }}
      exit={{ opacity: 0, scale: 0.8, filter: "blur(4px)" }}
      transition={{
        type: "spring",
        stiffness: 500,
        damping: 30,
        mass: 1,
      }}
      className="flex items-center"
    >
      {children}
    </m.div>
  );
}
