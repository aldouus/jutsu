"use client";

import { PlusIcon } from "lucide-react";
import { useEffect, useRef, useState, useTransition } from "react";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";
import { createIssueAction } from "@/app/(app)/[username]/[repo]/issues/actions";

interface CreateIssuePanelProps {
  repositoryId: string;
  owner: string;
  repo: string;
  onClose: () => void;
  onCreated?: (issueId: string) => void;
}

export function CreateIssuePanel({
  repositoryId,
  owner,
  repo,
  onClose,
  onCreated,
}: CreateIssuePanelProps) {
  const titleInputRef = useRef<HTMLInputElement>(null);
  const [isPending, startTransition] = useTransition();
  const [title, setTitle] = useState("");

  useEffect(() => {
    titleInputRef.current?.focus();
  }, []);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();

    if (!title.trim()) {
      toastManager.add({ title: "Issue title is required", type: "error" });
      return;
    }

    startTransition(async () => {
      const result = await createIssueAction(repositoryId, owner, repo, {
        title: title.trim(),
      });

      if (result.success) {
        onClose();
        toastManager.add({ title: "Issue created", type: "success" });
        if (result.issueId) onCreated?.(result.issueId);
      } else {
        toastManager.add({
          title: result.error ?? "Failed to create issue",
          type: "error",
        });
      }
    });
  };

  return (
    <form onSubmit={handleSubmit} className="flex flex-col gap-3 p-3">
      <Field>
        <FieldLabel className="sr-only">Issue title</FieldLabel>
        <Input
          ref={titleInputRef}
          type="text"
          placeholder="Issue title"
          value={title}
          onChange={(e) => setTitle(e.target.value)}
          disabled={isPending}
        />
      </Field>

      <Toolbar className="justify-end">
        <ToolbarGroup>
          <ToolbarButton
            render={
              <Button
                variant="ghost"
                size="sm"
                type="button"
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
                type="submit"
                disabled={isPending || !title.trim()}
              >
                <PlusIcon className="size-4" />
                {isPending ? "Creating..." : "Create issue"}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </form>
  );
}

export function useCreateIssuePanel(
  repositoryId: string,
  owner: string,
  repo: string,
) {
  const { openPanel, closePanel } = useBottomBar();
  const [isOpen, setIsOpen] = useState(false);

  const open = () => setIsOpen(true);
  const close = () => {
    setIsOpen(false);
    closePanel();
  };

  useEffect(() => {
    if (isOpen) {
      openPanel(
        <CreateIssuePanel
          repositoryId={repositoryId}
          owner={owner}
          repo={repo}
          onClose={close}
        />,
      );
    }
  }, [isOpen, openPanel, close, repositoryId, owner, repo]);

  return { isOpen, open, close };
}
