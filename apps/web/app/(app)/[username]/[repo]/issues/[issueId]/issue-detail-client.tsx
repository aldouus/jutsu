"use client";

import {
  CheckCircle2Icon,
  CircleDotIcon,
  PencilIcon,
  TrashIcon,
} from "lucide-react";
import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";
import {
  AlertDialog,
  AlertDialogClose,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
  AlertDialogTrigger,
} from "@/components/ui/alert-dialog";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { toastManager } from "@/components/ui/toast";
import { formatRelativeTime } from "@/lib/utils";
import {
  closeIssueAction,
  deleteIssueAction,
  reopenIssueAction,
  updateIssueAction,
} from "../actions";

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

interface IssueDetailClientProps {
  owner: string;
  repo: string;
  issue: Issue;
  isLoggedIn: boolean;
}

export function IssueDetailClient({
  owner,
  repo,
  issue,
  isLoggedIn,
}: IssueDetailClientProps) {
  const router = useRouter();
  const [isEditing, setIsEditing] = useState(false);
  const [editTitle, setEditTitle] = useState(issue.title);
  const [isPending, startTransition] = useTransition();

  const perms = issue.viewerPermissions;

  const handleUpdate = (e: React.FormEvent) => {
    e.preventDefault();
    if (!editTitle.trim()) return;

    startTransition(async () => {
      const result = await updateIssueAction(issue.id, owner, repo, {
        title: editTitle.trim(),
      });
      if (result.success) {
        setIsEditing(false);
        toastManager.add({ title: "Issue updated", type: "success" });
      } else {
        toastManager.add({
          title: result.error ?? "Failed to update",
          type: "error",
        });
      }
    });
  };

  const handleClose = () => {
    startTransition(async () => {
      const result = await closeIssueAction(issue.id, owner, repo);
      if (result.success) {
        toastManager.add({ title: "Issue closed", type: "success" });
      } else {
        toastManager.add({
          title: result.error ?? "Failed to close",
          type: "error",
        });
      }
    });
  };

  const handleReopen = () => {
    startTransition(async () => {
      const result = await reopenIssueAction(issue.id, owner, repo);
      if (result.success) {
        toastManager.add({ title: "Issue reopened", type: "success" });
      } else {
        toastManager.add({
          title: result.error ?? "Failed to reopen",
          type: "error",
        });
      }
    });
  };

  const handleDelete = () => {
    startTransition(async () => {
      const result = await deleteIssueAction(issue.id, owner, repo);
      if (result.success) {
        router.push(`/${owner}/${repo}/issues`);
      } else {
        toastManager.add({
          title: result.error ?? "Failed to delete",
          type: "error",
        });
      }
    });
  };

  return (
    <div>
      <div className="mb-6">
        {isEditing ? (
          <form onSubmit={handleUpdate} className="flex items-center gap-2">
            <Input
              value={editTitle}
              onChange={(e) => setEditTitle(e.target.value)}
              disabled={isPending}
              className="flex-1"
            />
            <Button type="submit" size="sm" disabled={isPending}>
              Save
            </Button>
            <Button
              type="button"
              variant="ghost"
              size="sm"
              onClick={() => {
                setIsEditing(false);
                setEditTitle(issue.title);
              }}
            >
              Cancel
            </Button>
          </form>
        ) : (
          <div className="flex items-start justify-between gap-4">
            <div>
              <h1 className="font-semibold text-2xl">{issue.title}</h1>
              <div className="mt-2 flex items-center gap-2">
                <Badge
                  variant={issue.status === "open" ? "default" : "secondary"}
                  className="gap-1"
                >
                  {issue.status === "open" ? (
                    <CircleDotIcon className="size-3" />
                  ) : (
                    <CheckCircle2Icon className="size-3" />
                  )}
                  {issue.status === "open" ? "Open" : "Closed"}
                </Badge>
                <span className="text-muted-foreground text-sm">
                  opened {formatRelativeTime(issue.insertedAt)}
                </span>
              </div>
            </div>
            {perms?.can_edit && (
              <Button
                variant="ghost"
                size="icon"
                onClick={() => setIsEditing(true)}
              >
                <PencilIcon className="size-4" />
              </Button>
            )}
          </div>
        )}
      </div>

      <div className="flex items-center gap-2">
        {issue.status === "open" && perms?.can_close && (
          <Button
            variant="outline"
            size="sm"
            onClick={handleClose}
            disabled={isPending}
          >
            <CheckCircle2Icon className="size-4" />
            Close issue
          </Button>
        )}
        {issue.status === "closed" && perms?.can_reopen && (
          <Button
            variant="outline"
            size="sm"
            onClick={handleReopen}
            disabled={isPending}
          >
            <CircleDotIcon className="size-4" />
            Reopen issue
          </Button>
        )}
        {perms?.can_delete && (
          <AlertDialog>
            <AlertDialogTrigger
              render={
                <Button variant="destructive-outline" size="sm">
                  <TrashIcon className="size-4" />
                  Delete
                </Button>
              }
            />
            <AlertDialogContent>
              <AlertDialogHeader>
                <AlertDialogTitle>Delete issue</AlertDialogTitle>
                <AlertDialogDescription>
                  This action cannot be undone. This will permanently delete
                  this issue.
                </AlertDialogDescription>
              </AlertDialogHeader>
              <AlertDialogFooter>
                <AlertDialogClose render={<Button variant="outline" />}>
                  Cancel
                </AlertDialogClose>
                <Button
                  variant="destructive"
                  onClick={handleDelete}
                  disabled={isPending}
                >
                  {isPending ? "Deleting..." : "Delete issue"}
                </Button>
              </AlertDialogFooter>
            </AlertDialogContent>
          </AlertDialog>
        )}
      </div>
    </div>
  );
}
