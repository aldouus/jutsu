"use client";

import { AnimatePresence, LayoutGroup, motion as m } from "motion/react";
import {
  Children,
  Fragment,
  forwardRef,
  isValidElement,
  type ReactNode,
  useEffect,
  useRef,
  useState,
} from "react";
import { Drawer, DrawerContent, DrawerTitle } from "@/components/ui/drawer";
import { Separator } from "@/components/ui/separator";
import { springInFromBottom } from "@/lib/animations/animations";
import { easeOut } from "@/lib/animations/easings";
import { useBottomBar } from "./context";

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

function getChildKey(child: ReactNode, slotId: string, index: number): string {
  if (isValidElement(child) && child.key) {
    const key = String(child.key);
    return key.startsWith(".$") ? key.slice(2) : key;
  }

  if (isValidElement(child) && typeof child.type === "function") {
    return `${slotId}-${child.type.name || "component"}-${index}`;
  }

  return `${slotId}-${index}`;
}

const transition = {
  layout: { duration: 0.2, ease: easeOut.quart },
  opacity: { duration: 0.15, ease: easeOut.quart },
  scale: { duration: 0.15, ease: easeOut.quart },
  filter: { duration: 0.15, ease: easeOut.quart },
};

const AnimatedSlotItem = forwardRef<HTMLDivElement, { children: ReactNode }>(
  function AnimatedSlotItem({ children }, ref) {
    return (
      <m.div
        ref={ref}
        layout
        initial={{ opacity: 0, scale: 0.9, filter: "blur(4px)" }}
        animate={{ opacity: 1, scale: 1, filter: "blur(0px)" }}
        exit={{ opacity: 0, scale: 0.9, filter: "blur(4px)" }}
        transition={transition}
        className="flex items-center"
      >
        {children}
      </m.div>
    );
  },
);

function AnimatedSlot({
  children,
  slotId,
}: {
  children: ReactNode;
  slotId: string;
}) {
  const childArray = flattenChildren(children);

  return (
    <AnimatePresence mode="popLayout" initial={false}>
      {childArray.map((child, index) => {
        const key = getChildKey(child, slotId, index);

        return <AnimatedSlotItem key={key}>{child}</AnimatedSlotItem>;
      })}
    </AnimatePresence>
  );
}

function hasContent(slot: ReactNode): boolean {
  const children = flattenChildren(slot);
  return children.length > 0;
}

export function BottomBar() {
  const { slots, panelOpen, setPanelOpen } = useBottomBar();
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

  return (
    <m.nav
      aria-label="Bottom toolbar"
      ref={containerRef}
      {...springInFromBottom}
      className="fixed inset-x-0 bottom-0 z-9999 mx-auto mb-8 flex w-fit flex-col-reverse items-center gap-2"
    >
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
            <Drawer
              open
              onOpenChange={(open) => {
                if (!open) setPanelOpen(false);
              }}
              modal={false}
              direction="bottom"
              handleOnly
              noBodyStyles
              container={containerRef.current}
            >
              <DrawerContent
                className="!static w-fit rounded-xl border shadow-lg"
                style={{
                  maxHeight: "60vh",
                  minWidth: barWidth ? `${barWidth}px` : undefined,
                  maxWidth: "90vw",
                }}
                overlay={false}
                showHandle={false}
              >
                <DrawerTitle className="sr-only">Panel</DrawerTitle>
                <m.div
                  layout
                  transition={{ duration: 0.15, ease: easeOut.quart }}
                  className="overflow-auto"
                >
                  {slots.panel}
                </m.div>
              </DrawerContent>
            </Drawer>
          </m.div>
        )}
      </AnimatePresence>
      <LayoutGroup>
        <m.div
          ref={barRef}
          role="toolbar"
          aria-label="Actions"
          layout
          transition={layoutTransition}
          style={{ position: "relative" }}
          className="flex items-center justify-center rounded-[14px] border bg-background p-1 shadow-lg"
        >
          <div className="relative flex items-center gap-1 text-muted-foreground *:min-h-8 [&>*:focus-visible]:text-foreground [&>*:focus-visible]:transition-colors [&>*:hover]:text-foreground [&>*:hover]:transition-colors">
            <AnimatedSlot slotId="left">{slots.left}</AnimatedSlot>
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
                <Separator orientation="vertical" className="mx-1 my-2" />
              </m.div>
            )}
          </AnimatePresence>

          <div className="relative flex items-center gap-1 *:min-h-8">
            <AnimatedSlot slotId="center">{slots.center}</AnimatedSlot>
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
                <Separator orientation="vertical" className="mx-1 my-2" />
              </m.div>
            )}
          </AnimatePresence>

          <div className="relative flex items-center gap-1 text-muted-foreground *:min-h-8 [&>*:focus-visible]:text-foreground [&>*:focus-visible]:transition-colors [&>*:hover]:text-foreground [&>*:hover]:transition-colors">
            <AnimatedSlot slotId="right">{slots.right}</AnimatedSlot>
          </div>
        </m.div>
      </LayoutGroup>
    </m.nav>
  );
}
