"use client";

import { useEffect, useRef } from "react";
import { toastManager } from "@/components/ui/toast";

interface RateLimitToastProps {
  error: {
    retryAfter?: number;
    message?: string;
  } | null;
}

export function RateLimitToast({ error }: RateLimitToastProps) {
  const shownRef = useRef(false);

  useEffect(() => {
    if (error && !shownRef.current) {
      shownRef.current = true;
      const retryAfter = error.retryAfter ?? 60;
      toastManager.add({
        type: "warning",
        title: "Rate limited",
        description: `Too many requests. Please wait ${retryAfter} seconds before trying again.`,
      });
    }
  }, [error]);

  return null;
}
