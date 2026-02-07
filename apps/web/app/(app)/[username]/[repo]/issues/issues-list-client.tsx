"use client";

import {
  AlertCircleIcon,
  CheckCircle2Icon,
  CircleDotIcon,
  PlusIcon,
} from "lucide-react";
import Link from "next/link";
import { useRef, useState, useTransition } from "react";
import { toastManager } from "@/components/ui/toast";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { formatRelativeTime } from "@/lib/utils";
import { createIssueAction } from "./actions";

interface Issue {
  id: string;
  title: string;
  status: "open" | "closed";
  authorId?: string;
  closedAt?: string;
  insertedAt: string;
  updatedAt: string;
  viewerPermissions?: {
    can_edit?: boolean;
    can_close?: boolean;
    can_reopen?: boolean;
    can_delete?: boolean;
  };
}

interface IssuesListClientProps {
  owner: string;
  repo: string;
  repositoryId: string;
  issues: Issue[];
  canCreate: boolean;
}

export function IssuesListClient({
  owner,
  repo,
  repositoryId,
  issues,
  canCreate,
}: IssuesListClientProps) {
  const [filter, setFilter] = useState<"open" | "closed">("open");
  const [showNewForm, setShowNewForm] = useState(false);
  const [newTitle, setNewTitle] = useState("");
  const [isPending, startTransition] = useTransition();
  const inputRef = useRef<HTMLInputElement>(null);

  const openCount = issues.filter((i) => i.status === "open").length;
  const closedCount = issues.filter((i) => i.status === "closed").length;
  const filteredIssues = issues.filter((i) => i.status === filter);

  const handleCreate = (e: React.FormEvent) => {
    e.preventDefault();
    if (!newTitle.trim()) return;

    startTransition(async () => {
      const result = await createIssueAction(
        repositoryId,
        owner,
        repo,
        { title: newTitle.trim() },
      );

      if (result.success) {
        setNewTitle("");
        setShowNewForm(false);
        toastManager.add({ title: "Issue created", type: "success" });
      } else {
        toastManager.add({
          title: result.error ?? "Failed to create issue",
          type: "error",
        });
      }
    });
  };

  return (
    <div>
      <div className="mb-4 flex items-center justify-between">
        <h2 className="font-medium text-lg">Issues</h2>
        {canCreate && (
          <Button
            size="sm"
            onClick={() => {
              setShowNewForm(true);
              requestAnimationFrame(() => inputRef.current?.focus());
            }}
          >
            <PlusIcon className="size-4" />
            New issue
          </Button>
        )}
      </div>

      {showNewForm && (
        <form
          onSubmit={handleCreate}
          className="mb-4 flex items-center gap-2 rounded-lg border p-3"
        >
          <Input
            ref={inputRef}
            value={newTitle}
            onChange={(e) => setNewTitle(e.target.value)}
            placeholder="Issue title"
            disabled={isPending}
            className="flex-1"
          />
          <Button type="submit" size="sm" disabled={isPending || !newTitle.trim()}>
            {isPending ? "Creating..." : "Create"}
          </Button>
          <Button
            type="button"
            variant="ghost"
            size="sm"
            onClick={() => setShowNewForm(false)}
            disabled={isPending}
          >
            Cancel
          </Button>
        </form>
      )}

      <div className="overflow-hidden rounded-lg border">
        <div className="flex items-center gap-4 border-b bg-muted/30 px-4 py-2">
          <button
            type="button"
            onClick={() => setFilter("open")}
            className={`flex items-center gap-1.5 text-sm ${
              filter === "open"
                ? "font-medium text-foreground"
                : "text-muted-foreground"
            }`}
          >
            <CircleDotIcon className="size-4" />
            {openCount} Open
          </button>
          <button
            type="button"
            onClick={() => setFilter("closed")}
            className={`flex items-center gap-1.5 text-sm ${
              filter === "closed"
                ? "font-medium text-foreground"
                : "text-muted-foreground"
            }`}
          >
            <CheckCircle2Icon className="size-4" />
            {closedCount} Closed
          </button>
        </div>

        {filteredIssues.length === 0 ? (
          <div className="flex flex-col items-center justify-center gap-2 px-4 py-12 text-muted-foreground">
            <AlertCircleIcon className="size-8" />
            <p className="text-sm">
              No {filter} issues
            </p>
          </div>
        ) : (
          <div className="divide-y">
            {filteredIssues.map((issue) => (
              <Link
                key={issue.id}
                href={`/${owner}/${repo}/issues/${issue.id}`}
                className="flex items-center gap-3 px-4 py-3 transition-colors hover:bg-muted/50"
              >
                {issue.status === "open" ? (
                  <CircleDotIcon className="size-4 shrink-0 text-green-600" />
                ) : (
                  <CheckCircle2Icon className="size-4 shrink-0 text-purple-600" />
                )}
                <div className="min-w-0 flex-1">
                  <span className="font-medium text-sm">{issue.title}</span>
                  <p className="text-muted-foreground text-xs">
                    opened {formatRelativeTime(issue.insertedAt)}
                  </p>
                </div>
              </Link>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
