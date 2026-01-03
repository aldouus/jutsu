"use client";

import { motion as m } from "motion/react";
import { Separator } from "@/components/ui/separator";
import { springInFromBottom } from "@/lib/animations/animations";
import { useBottomBar } from "./context";

export function BottomBar() {
  const { slots } = useBottomBar();
  return (
    <m.div
      {...springInFromBottom}
      className="fixed inset-x-0 bottom-0 z-9999 mx-auto mb-8 w-fit rounded-[14px] border bg-background"
    >
      <div className="flex items-center justify-center p-1 px-1">
        <div className="flex items-center gap-1 text-muted-foreground *:min-h-8 [&>*:focus-visible]:text-foreground [&>*:focus-visible]:transition-colors [&>*:hover]:text-foreground [&>*:hover]:transition-colors">
          {slots.left}
        </div>
        <Separator orientation="vertical" className="mx-1 my-2" />
        <div className="flex items-center gap-1 *:min-h-8">{slots.center}</div>
        <Separator orientation="vertical" className="mx-1 my-2" />
        <div className="flex items-center gap-1 text-muted-foreground *:min-h-8 [&>*:focus-visible]:text-foreground [&>*:focus-visible]:transition-colors [&>*:hover]:text-foreground [&>*:hover]:transition-colors">
          {slots.right}
        </div>
      </div>
    </m.div>
  );
}
