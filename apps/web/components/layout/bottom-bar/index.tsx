"use client";

import { AnimatePresence, LayoutGroup, motion as m } from "motion/react";
import {
  Children,
  Fragment,
  isValidElement,
  type ReactNode,
  useEffect,
  useRef,
  useState,
} from "react";
import { Separator } from "@/components/ui/separator";
import { TooltipProvider } from "@/components/ui/tooltip";
import { springInFromBottom } from "@/lib/animations/animations";
import { easeOut } from "@/lib/animations/easings";
import { useBottomBar } from "./context";
import { PaginatedSlot } from "./paginated-slot";
import { useBottomBarCompact } from "./size-context";

function flattenChildren(children: ReactNode): ReactNode[] {
  const result: ReactNode[] = [];

  Children.forEach(children, (child) => {
    if (!isValidElement(child)) {
      if (child !== null && child !== undefined) {
        result.push(child);
      }
      return;
    }

    if (child.type === Fragment) {
      result.push(
        ...flattenChildren((child.props as { children?: ReactNode }).children),
      );
    } else {
      result.push(child);
    }
  });

  return result;
}

function hasContent(slot: ReactNode): boolean {
  const children = flattenChildren(slot);
  return children.length > 0;
}

export function BottomBar() {
  const { slots, panelOpen, setPanelOpen } = useBottomBar();
  const compact = useBottomBarCompact();
  const barRef = useRef<HTMLDivElement>(null);
  const containerRef = useRef<HTMLDivElement>(null);
  const [barWidth, setBarWidth] = useState<number | undefined>(undefined);

  useEffect(() => {
    const el = barRef.current;
    if (!el) return;
    setBarWidth(el.offsetWidth);
    const observer = new ResizeObserver(() => {
      setBarWidth(el.offsetWidth);
    });
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  const hasLeft = hasContent(slots.left);
  const hasCenter = hasContent(slots.center);
  const hasRight = hasContent(slots.right);
  const hasPanel = hasContent(slots.panel);

  const showLeftSeparator = hasLeft && (hasCenter || hasRight);
  const showCenterSeparator = hasCenter && hasRight;

  const separatorTransition = {
    duration: 0.15,
    ease: easeOut.quart,
  };

  const layoutTransition = {
    duration: 0.2,
    ease: easeOut.quart,
  };

  const slotGap = compact ? "gap-0.5" : "gap-1";
  const slotMinH = compact ? "*:min-h-6" : "*:min-h-8";
  const barPadding = compact ? "p-0.5" : "p-1";
  const barRadius = compact ? "rounded-[10px]" : "rounded-[14px]";
  const separatorMargin = compact ? "mx-0.5 my-1.5" : "mx-1 my-2";

  return (
    <m.nav
      aria-label="Bottom toolbar"
      ref={containerRef}
      {...springInFromBottom}
      className="fixed inset-x-0 bottom-0 z-9999 mx-auto mb-8 flex w-fit max-w-[95vw] flex-col-reverse items-center gap-2"
    >
      <TooltipProvider delay={300} closeDelay={0} timeout={400}>
        <LayoutGroup>
          <m.div
            ref={barRef}
            role="toolbar"
            aria-label="Actions"
            layout
            transition={layoutTransition}
            style={{ position: "relative" }}
            className={`flex items-center justify-center ${barRadius} border bg-background ${barPadding} shadow-lg`}
          >
            <div
              className={`relative flex items-center ${slotGap} text-muted-foreground ${slotMinH} [&>*:focus-visible]:text-foreground [&>*:focus-visible]:transition-colors [&>*:hover]:text-foreground [&>*:hover]:transition-colors`}
            >
              <PaginatedSlot slotId="left">{slots.left}</PaginatedSlot>
            </div>

            <AnimatePresence mode="popLayout" initial={false}>
              {showLeftSeparator && (
                <m.div
                  key="left-separator"
                  layout
                  initial={{ opacity: 0, scaleX: 0 }}
                  animate={{ opacity: 1, scaleX: 1 }}
                  exit={{ opacity: 0, scaleX: 0 }}
                  transition={separatorTransition}
                >
                  <Separator
                    orientation="vertical"
                    className={separatorMargin}
                  />
                </m.div>
              )}
            </AnimatePresence>

            <div
              className={`relative flex items-center ${slotGap} ${slotMinH}`}
            >
              <PaginatedSlot slotId="center">{slots.center}</PaginatedSlot>
            </div>

            <AnimatePresence mode="popLayout" initial={false}>
              {showCenterSeparator && (
                <m.div
                  key="center-separator"
                  layout
                  initial={{ opacity: 0, scaleX: 0 }}
                  animate={{ opacity: 1, scaleX: 1 }}
                  exit={{ opacity: 0, scaleX: 0 }}
                  transition={separatorTransition}
                >
                  <Separator
                    orientation="vertical"
                    className={separatorMargin}
                  />
                </m.div>
              )}
            </AnimatePresence>

            <div
              className={`relative flex items-center ${slotGap} text-muted-foreground ${slotMinH} [&>*:focus-visible]:text-foreground [&>*:focus-visible]:transition-colors [&>*:hover]:text-foreground [&>*:hover]:transition-colors`}
            >
              <PaginatedSlot slotId="right">{slots.right}</PaginatedSlot>
            </div>
          </m.div>
        </LayoutGroup>
      </TooltipProvider>
      <AnimatePresence>
        {panelOpen && hasPanel && (
          <m.div
            key="panel"
            layout
            initial={{ opacity: 0, y: 8, scale: 0.97 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 8, scale: 0.97 }}
            transition={{ duration: 0.15, ease: easeOut.quart }}
          >
            <div
              role="region"
              aria-label="Panel"
              className="w-fit rounded-xl border bg-background shadow-lg"
              style={{
                maxHeight: "60vh",
                minWidth: barWidth ? `${barWidth}px` : undefined,
                maxWidth: "90vw",
              }}
            >
              <m.div
                layout
                transition={{ duration: 0.15, ease: easeOut.quart }}
                className="overflow-auto"
              >
                {slots.panel}
              </m.div>
            </div>
          </m.div>
        )}
      </AnimatePresence>
    </m.nav>
  );
}
