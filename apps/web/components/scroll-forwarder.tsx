"use client";

import { type ReactNode, useEffect, useRef } from "react";

export function ScrollForwarder({
  children,
  className,
}: {
  children: ReactNode;
  className?: string;
}) {
  const ref = useRef<HTMLElement>(null);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;

    function handleWheel(e: WheelEvent) {
      const viewport = el!.querySelector('[data-slot="scroll-area-viewport"]');
      if (viewport && !viewport.contains(e.target as Node)) {
        e.preventDefault();
        viewport.scrollTop += e.deltaY;
        viewport.scrollLeft += e.deltaX;
      }
    }

    el.addEventListener("wheel", handleWheel, { passive: false });
    return () => el.removeEventListener("wheel", handleWheel);
  }, []);

  return (
    <main ref={ref} className={className}>
      {children}
    </main>
  );
}
