"use client";

import { Star } from "lucide-react";
import { useEffect, useState, useTransition } from "react";
import { Button } from "@/components/ui/button";

interface StarChangedEvent extends CustomEvent {
  detail: {
    repositoryId: string;
    isStarred: boolean;
  };
}

declare global {
  interface WindowEventMap {
    starChanged: StarChangedEvent;
  }
}

function dispatchStarChanged(repositoryId: string, isStarred: boolean) {
  window.dispatchEvent(
    new CustomEvent("starChanged", {
      detail: { repositoryId, isStarred },
    }),
  );
}

interface RepoStarButtonProps {
  repositoryId: string;
  isStarred: boolean;
  onStar: (
    repositoryId: string,
  ) => Promise<{ success: boolean; error?: string }>;
  onUnstar: (
    repositoryId: string,
  ) => Promise<{ success: boolean; error?: string }>;
}

export function RepoStarButton({
  repositoryId,
  isStarred: initialIsStarred,
  onStar,
  onUnstar,
}: RepoStarButtonProps) {
  const [isPending, startTransition] = useTransition();
  const [isStarred, setIsStarred] = useState(initialIsStarred);

  useEffect(() => {
    const handleStarChanged = (event: StarChangedEvent) => {
      if (event.detail.repositoryId === repositoryId) {
        setIsStarred(event.detail.isStarred);
      }
    };

    window.addEventListener("starChanged", handleStarChanged);
    return () => window.removeEventListener("starChanged", handleStarChanged);
  }, [repositoryId]);

  const handleClick = () => {
    const wasStarred = isStarred;
    const newStarred = !wasStarred;
    setIsStarred(newStarred);
    dispatchStarChanged(repositoryId, newStarred);

    startTransition(async () => {
      const result = wasStarred
        ? await onUnstar(repositoryId)
        : await onStar(repositoryId);

      if (!result.success) {
        setIsStarred(wasStarred);
        dispatchStarChanged(repositoryId, wasStarred);
      }
    });
  };

  return (
    <Button
      variant="outline"
      size="sm"
      onClick={handleClick}
      disabled={isPending}
    >
      <Star
        className={`size-4 ${isStarred ? "fill-yellow-400 text-yellow-400" : ""}`}
      />
      <span>{isStarred ? "Starred" : "Star"}</span>
    </Button>
  );
}
