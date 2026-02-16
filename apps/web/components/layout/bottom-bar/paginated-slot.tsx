"use client";

import { ChevronLeftIcon, ChevronRightIcon } from "lucide-react";
import { AnimatePresence, motion as m } from "motion/react";
import {
  Children,
  Fragment,
  isValidElement,
  type ReactNode,
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
} from "react";
import { Button } from "@/components/ui/button";
import { easeOut } from "@/lib/animations/easings";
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

const itemTransition = {
  layout: { duration: 0.2, ease: easeOut.quart },
  opacity: { duration: 0.15, ease: easeOut.quart },
  scale: { duration: 0.15, ease: easeOut.quart },
  filter: { duration: 0.15, ease: easeOut.quart },
};

function useViewportWidth(): number {
  const [width, setWidth] = useState(0);
  useEffect(() => {
    setWidth(window.innerWidth);
    const handler = () => setWidth(window.innerWidth);
    window.addEventListener("resize", handler);
    return () => window.removeEventListener("resize", handler);
  }, []);
  return width;
}

interface PaginatedSlotProps {
  children: ReactNode;
  slotId: string;
}

export function PaginatedSlot({ children, slotId }: PaginatedSlotProps) {
  const allItems = flattenChildren(children);
  const compact = useBottomBarCompact();
  const viewportWidth = useViewportWidth();
  const [currentPage, setCurrentPage] = useState(0);
  const [direction, setDirection] = useState(0);
  const prevItemCountRef = useRef(allItems.length);

  // Reset page when items change
  useEffect(() => {
    if (allItems.length !== prevItemCountRef.current) {
      setCurrentPage(0);
      prevItemCountRef.current = allItems.length;
    }
  }, [allItems.length]);

  // Only paginate when compact (mobile). On desktop, show all items.
  const maxVisible = useMemo(() => {
    if (!compact || viewportWidth === 0) return allItems.length;

    // On mobile, estimate how many items per slot based on viewport.
    // 3 slots share the viewport. Each item is ~28px in compact mode.
    // Reserve space for bar padding, separators, and carets.
    const slotBudget = Math.floor((viewportWidth * 0.9 - 40) / 3);
    const itemWidth = 28;
    const caretWidth = 24;

    const fitWithoutCarets = Math.floor(slotBudget / itemWidth);
    if (fitWithoutCarets >= allItems.length) return allItems.length;

    const fitWithCarets = Math.floor((slotBudget - caretWidth * 2) / itemWidth);
    return Math.max(1, fitWithCarets);
  }, [compact, viewportWidth, allItems.length]);

  const needsPagination = compact && allItems.length > maxVisible;
  const totalPages = needsPagination
    ? Math.ceil(allItems.length / maxVisible)
    : 1;

  // Clamp page via effect, not during render
  const safePage = Math.min(currentPage, Math.max(0, totalPages - 1));
  useEffect(() => {
    if (currentPage > totalPages - 1) {
      setCurrentPage(Math.max(0, totalPages - 1));
    }
  }, [currentPage, totalPages]);

  const startIndex = safePage * maxVisible;
  const visibleItems = needsPagination
    ? allItems.slice(startIndex, startIndex + maxVisible)
    : allItems;

  const hasPrev = safePage > 0;
  const hasNext = safePage < totalPages - 1;

  const goToPrev = useCallback(() => {
    setDirection(-1);
    setCurrentPage((p) => Math.max(0, p - 1));
  }, []);

  const goToNext = useCallback(() => {
    setDirection(1);
    setCurrentPage((p) => p + 1);
  }, []);

  const slideVariants = {
    enter: (dir: number) => ({
      x: dir > 0 ? 16 : -16,
      opacity: 0,
    }),
    center: {
      x: 0,
      opacity: 1,
    },
    exit: (dir: number) => ({
      x: dir > 0 ? -16 : 16,
      opacity: 0,
    }),
  };

  return (
    <>
      {needsPagination && (
        <Button
          variant="ghost"
          size="icon-xs"
          onClick={goToPrev}
          disabled={!hasPrev}
          aria-label="Previous items"
        >
          <ChevronLeftIcon className="size-3" />
        </Button>
      )}

      {needsPagination ? (
        <AnimatePresence mode="popLayout" initial={false} custom={direction}>
          <m.div
            key={`${slotId}-page-${safePage}`}
            custom={direction}
            variants={slideVariants}
            initial="enter"
            animate="center"
            exit="exit"
            transition={{ duration: 0.15, ease: easeOut.quart }}
            className="flex items-center gap-[inherit]"
          >
            {visibleItems.map((child, index) => {
              const key = getChildKey(child, slotId, startIndex + index);
              return (
                <m.div key={key} className="flex items-center">
                  {child}
                </m.div>
              );
            })}
          </m.div>
        </AnimatePresence>
      ) : (
        <AnimatePresence mode="popLayout" initial={false}>
          {allItems.map((child, index) => {
            const key = getChildKey(child, slotId, index);
            return (
              <m.div
                key={key}
                layout
                initial={{ opacity: 0, scale: 0.9, filter: "blur(4px)" }}
                animate={{ opacity: 1, scale: 1, filter: "blur(0px)" }}
                exit={{ opacity: 0, scale: 0.9, filter: "blur(4px)" }}
                transition={itemTransition}
                className="flex items-center"
              >
                {child}
              </m.div>
            );
          })}
        </AnimatePresence>
      )}

      {needsPagination && (
        <Button
          variant="ghost"
          size="icon-xs"
          onClick={goToNext}
          disabled={!hasNext}
          aria-label="Next items"
        >
          <ChevronRightIcon className="size-3" />
        </Button>
      )}
    </>
  );
}
