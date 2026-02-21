"use client";

import { ArrowRightIcon, Loader2Icon } from "lucide-react";
import { useRouter } from "next/navigation";
import { useCallback, useEffect, useRef, useState, useTransition } from "react";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import {
  Select,
  SelectItem,
  SelectPopup,
  SelectTrigger,
} from "@/components/ui/select";
import { Textarea } from "@/components/ui/textarea";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";
import type { Bookmark } from "@/lib/types/change";

interface NewPullRequestPanelProps {
  repositoryId: string;
  bookmarks: Bookmark[];
  owner: string;
  repo: string;
  onClose: () => void;
  onSubmit: (input: {
    title: string;
    description?: string;
    repositoryId: string;
    sourceBookmarkId: string;
    targetBookmarkId: string;
  }) => Promise<{ id?: string; number?: number; error?: string }>;
}

export function NewPullRequestPanel({
  repositoryId,
  bookmarks,
  owner,
  repo,
  onClose,
  onSubmit,
}: NewPullRequestPanelProps) {
  const router = useRouter();
  const [isPending, startTransition] = useTransition();
  const titleInputRef = useRef<HTMLInputElement>(null);

  const [title, setTitle] = useState("");
  const [description, setDescription] = useState("");
  const [sourceBookmarkId, setSourceBookmarkId] = useState<string>("");
  const [targetBookmarkId, setTargetBookmarkId] = useState<string>(
    bookmarks[0]?.id ?? "",
  );

  const sourceBookmark = bookmarks.find((b) => b.id === sourceBookmarkId);
  const targetBookmark = bookmarks.find((b) => b.id === targetBookmarkId);

  useEffect(() => {
    titleInputRef.current?.focus();
  }, []);

  const handleSubmit = () => {
    if (!title.trim()) {
      toastManager.add({ title: "Title is required", type: "error" });
      return;
    }

    if (!sourceBookmarkId) {
      toastManager.add({ title: "Source bookmark is required", type: "error" });
      return;
    }

    if (!targetBookmarkId) {
      toastManager.add({ title: "Target bookmark is required", type: "error" });
      return;
    }

    if (sourceBookmarkId === targetBookmarkId) {
      toastManager.add({
        title: "Source and target bookmarks must be different",
        type: "error",
      });
      return;
    }

    startTransition(async () => {
      const result = await onSubmit({
        title: title.trim(),
        description: description.trim() || undefined,
        repositoryId,
        sourceBookmarkId,
        targetBookmarkId,
      });

      if (result.error) {
        toastManager.add({ title: result.error, type: "error" });
      } else if (result.number) {
        onClose();
        router.push(`/${owner}/${repo}/pulls/${result.number}`);
      }
    });
  };

  const canSubmit =
    title.trim() &&
    sourceBookmarkId &&
    targetBookmarkId &&
    sourceBookmarkId !== targetBookmarkId;

  return (
    <div className="flex flex-col gap-3 p-3">
      <div className="flex items-center gap-3">
        <Select value={sourceBookmarkId} onValueChange={setSourceBookmarkId}>
          <SelectTrigger className="w-36" size="sm">
            {sourceBookmark ? (
              <span className="flex-1 truncate">{sourceBookmark.name}</span>
            ) : (
              <span className="text-muted-foreground">Source</span>
            )}
          </SelectTrigger>
          <SelectPopup>
            {bookmarks.map((bookmark) => (
              <SelectItem
                key={bookmark.id}
                value={bookmark.id}
                disabled={bookmark.id === targetBookmarkId}
              >
                {bookmark.name}
              </SelectItem>
            ))}
          </SelectPopup>
        </Select>

        <ArrowRightIcon className="size-4 shrink-0 text-muted-foreground" />

        <Select value={targetBookmarkId} onValueChange={setTargetBookmarkId}>
          <SelectTrigger className="w-36" size="sm">
            {targetBookmark ? (
              <span className="flex-1 truncate">{targetBookmark.name}</span>
            ) : (
              <span className="text-muted-foreground">Target</span>
            )}
          </SelectTrigger>
          <SelectPopup>
            {bookmarks.map((bookmark) => (
              <SelectItem
                key={bookmark.id}
                value={bookmark.id}
                disabled={bookmark.id === sourceBookmarkId}
              >
                {bookmark.name}
              </SelectItem>
            ))}
          </SelectPopup>
        </Select>

        <Input
          ref={titleInputRef}
          className="flex-1"
          placeholder="Pull request title"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          disabled={isPending}
        />
      </div>

      <Textarea
        className="min-h-16 rounded-xl"
        placeholder="Description (optional)"
        value={description}
        onChange={(e) => setDescription(e.target.value)}
        disabled={isPending}
        rows={2}
      />

      <Toolbar className="justify-between pl-3">
        <div className="flex items-center gap-2 text-muted-foreground text-xs">
          {sourceBookmark && targetBookmark ? (
            <span>
              Merge{" "}
              <strong className="text-foreground">{sourceBookmark.name}</strong>{" "}
              into{" "}
              <strong className="text-foreground">{targetBookmark.name}</strong>
            </span>
          ) : (
            <span>Select source and target bookmarks</span>
          )}
        </div>
        <ToolbarGroup>
          <ToolbarButton
            render={
              <Button
                variant="ghost"
                size="sm"
                onClick={onClose}
                disabled={isPending}
              >
                Cancel
              </Button>
            }
          />
          <ToolbarButton
            render={
              <Button
                size="sm"
                onClick={handleSubmit}
                disabled={!canSubmit || isPending}
              >
                {isPending ? (
                  <>
                    <Loader2Icon className="size-4 animate-spin" />
                    Creating...
                  </>
                ) : (
                  "Create"
                )}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </div>
  );
}

interface UseNewPullRequestPanelOptions {
  repositoryId: string;
  bookmarks: Bookmark[];
  owner: string;
  repo: string;
  onSubmit: NewPullRequestPanelProps["onSubmit"];
}

export function useNewPullRequestPanel({
  repositoryId,
  bookmarks,
  owner,
  repo,
  onSubmit,
}: UseNewPullRequestPanelOptions) {
  const { setPanelContent, setPanelOpen } = useBottomBar();
  const [isOpen, setIsOpen] = useState(false);

  const open = useCallback(() => setIsOpen(true), []);
  const close = useCallback(() => setIsOpen(false), []);

  const bookmarksRef = useRef(bookmarks);
  bookmarksRef.current = bookmarks;
  const onSubmitRef = useRef(onSubmit);
  onSubmitRef.current = onSubmit;

  useEffect(() => {
    if (isOpen) {
      setPanelContent(
        <NewPullRequestPanel
          repositoryId={repositoryId}
          bookmarks={bookmarksRef.current}
          owner={owner}
          repo={repo}
          onClose={close}
          onSubmit={onSubmitRef.current}
        />,
      );
      setPanelOpen(true);
    } else {
      setPanelContent(null);
      setPanelOpen(false);
    }

    return () => {
      setPanelContent(null);
      setPanelOpen(false);
    };
  }, [isOpen, repositoryId, owner, repo, close, setPanelContent, setPanelOpen]);

  return { isOpen, open, close };
}
