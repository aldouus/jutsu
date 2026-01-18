"use client";

import type {
  AnnotationSide,
  DiffLineAnnotation,
  SelectedLineRange,
} from "@pierre/diffs";
import { MultiFileDiff } from "@pierre/diffs/react";
import { PencilIcon, TrashIcon } from "lucide-react";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  DiffFileHeader,
  type DiffStyle,
} from "@/components/change/diff-file-header";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Markdown } from "@/components/ui/markdown";
import {
  Popover,
  PopoverClose,
  PopoverPopup,
  PopoverTrigger,
} from "@/components/ui/popover";
import { SidebarTrigger } from "@/components/ui/sidebar";
import { Textarea } from "@/components/ui/textarea";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";
import { useLocalStorage } from "@/hooks/use-local-storage";
import { registerThemes } from "@/lib/diff-registry";
import type { FileStatus } from "@/lib/types/change";
import type {
  CreateReviewCommentInput,
  DeleteReviewCommentInput,
  ReviewComment,
  UpdateReviewCommentInput,
} from "@/lib/types/pull-request";
import { getInitials } from "@/lib/utils";
import { Avatar, AvatarFallback, AvatarImage } from "../ui/avatar";
import { Badge } from "../ui/badge";

interface PullRequestDiffViewerProps {
  filePath: string;
  fileStatus: FileStatus;
  oldContent?: string;
  newContent?: string;
  comments: ReviewComment[];
  onAddComment: (comment: ReviewComment) => void;
  onUpdateComment: (comment: ReviewComment) => void;
  onDeleteComment: (commentId: string) => void;
  onSubmitComment: (
    input: CreateReviewCommentInput,
  ) => Promise<{ success: boolean; comment?: ReviewComment; error?: string }>;
  onSubmitEditComment: (
    input: UpdateReviewCommentInput,
  ) => Promise<{ success: boolean; comment?: ReviewComment; error?: string }>;
  onSubmitDeleteComment: (
    input: DeleteReviewCommentInput,
  ) => Promise<{ success: boolean; error?: string }>;
  user?: {
    id: string;
    username: string;
    avatarUrl?: string;
  } | null;
}

registerThemes();

interface LineSelection {
  start: number;
  end: number;
  side: "additions" | "deletions";
}

type AnnotationMetadata = { type: "comment"; comment: ReviewComment };

export function PullRequestDiffViewer({
  filePath,
  fileStatus,
  oldContent,
  newContent,
  comments,
  onAddComment,
  onUpdateComment,
  onDeleteComment,
  onSubmitComment,
  onSubmitEditComment,
  onSubmitDeleteComment,
  user,
}: PullRequestDiffViewerProps) {
  const { setPanelContent } = useBottomBar();
  const [diffStyle, setDiffStyle] = useLocalStorage<DiffStyle>(
    "diff-style",
    "split",
  );
  const [activeSelection, setActiveSelection] = useState<LineSelection | null>(
    null,
  );
  const [editingCommentId, setEditingCommentId] = useState<string | null>(null);
  const [commentBody, setCommentBody] = useState("");
  const [editBody, setEditBody] = useState("");
  const [isSubmitting, setIsSubmitting] = useState(false);
  const textareaRef = useRef<HTMLTextAreaElement>(null);

  const hasContent = oldContent !== undefined || newContent !== undefined;
  const fileName = filePath.split("/").pop() ?? filePath;

  const lineAnnotations =
    useMemo((): DiffLineAnnotation<AnnotationMetadata>[] => {
      return comments.map((comment) => ({
        side: comment.side,
        lineNumber: comment.endLine,
        metadata: { type: "comment" as const, comment },
      }));
    }, [comments]);

  const editingComment = useMemo(() => {
    if (!editingCommentId) return null;
    return comments.find((c) => c.id === editingCommentId) ?? null;
  }, [comments, editingCommentId]);

  const hasUnsavedContent = useMemo(() => {
    if (activeSelection && commentBody.trim()) {
      return true;
    }
    if (editingComment && editBody.trim() !== editingComment.body) {
      return true;
    }
    return false;
  }, [activeSelection, commentBody, editingComment, editBody]);

  const displaySelection = useMemo((): LineSelection | null => {
    if (activeSelection) {
      return activeSelection;
    }
    if (editingComment) {
      return {
        start: editingComment.startLine,
        end: editingComment.endLine,
        side: editingComment.side,
      };
    }
    return null;
  }, [activeSelection, editingComment]);

  const handleLineSelectionEnd = useCallback(
    (range: SelectedLineRange | null) => {
      if (range && user) {
        // Don't replace if there's unsaved content
        if (hasUnsavedContent) {
          return;
        }
        // Default to "additions" side if not specified (e.g., in unified view or when side is not set)
        const side = range.side ?? "additions";
        setActiveSelection({
          start: range.start,
          end: range.end,
          side,
        });
        // Clear any editing state when making a new selection
        setEditingCommentId(null);
        setEditBody("");
      }
    },
    [user, hasUnsavedContent],
  );

  const handleCloseCommentForm = useCallback(() => {
    setActiveSelection(null);
    setCommentBody("");
  }, []);

  const handleStartEdit = useCallback(
    (comment: ReviewComment) => {
      // Don't switch if there's unsaved content in a different panel
      if (hasUnsavedContent) {
        return;
      }
      // Clear any active selection when starting to edit
      setActiveSelection(null);
      setCommentBody("");
      setEditingCommentId(comment.id);
      setEditBody(comment.body);
    },
    [hasUnsavedContent],
  );

  const handleCancelEdit = useCallback(() => {
    setEditingCommentId(null);
    setEditBody("");
  }, []);

  const handleSubmitComment = useCallback(async () => {
    if (!activeSelection || !commentBody.trim() || !user) return;

    setIsSubmitting(true);
    try {
      const result = await onSubmitComment({
        pull_request_id: "",
        file_path: filePath,
        start_line: activeSelection.start,
        end_line: activeSelection.end,
        side: activeSelection.side,
        body: commentBody.trim(),
      });

      if (result.success && result.comment) {
        onAddComment(result.comment);
        handleCloseCommentForm();
      }
    } finally {
      setIsSubmitting(false);
    }
  }, [
    activeSelection,
    commentBody,
    user,
    filePath,
    onSubmitComment,
    onAddComment,
    handleCloseCommentForm,
  ]);

  const handleSubmitEdit = useCallback(
    async (commentId: string) => {
      if (!editBody.trim()) return;

      setIsSubmitting(true);
      try {
        const result = await onSubmitEditComment({
          comment_id: commentId,
          body: editBody.trim(),
        });

        if (result.success && result.comment) {
          onUpdateComment(result.comment);
          handleCancelEdit();
        }
      } finally {
        setIsSubmitting(false);
      }
    },
    [editBody, onSubmitEditComment, onUpdateComment, handleCancelEdit],
  );

  const handleDeleteComment = useCallback(
    async (commentId: string) => {
      setIsSubmitting(true);
      try {
        const result = await onSubmitDeleteComment({ comment_id: commentId });

        if (result.success) {
          onDeleteComment(commentId);
        }
      } finally {
        setIsSubmitting(false);
      }
    },
    [onSubmitDeleteComment, onDeleteComment],
  );

  useEffect(() => {
    if (activeSelection) {
      setPanelContent(
        <CommentPanel
          mode="create"
          fileName={fileName}
          selection={activeSelection}
          value={commentBody}
          onChange={setCommentBody}
          onSubmit={handleSubmitComment}
          onClose={handleCloseCommentForm}
          isSubmitting={isSubmitting}
          textareaRef={textareaRef}
        />,
      );
    } else if (editingComment) {
      setPanelContent(
        <CommentPanel
          mode="edit"
          fileName={fileName}
          comment={editingComment}
          value={editBody}
          onChange={setEditBody}
          onSubmit={() => handleSubmitEdit(editingComment.id)}
          onClose={handleCancelEdit}
          isSubmitting={isSubmitting}
          textareaRef={textareaRef}
        />,
      );
    } else {
      setPanelContent(null);
    }

    return () => {
      setPanelContent(null);
    };
  }, [
    activeSelection,
    editingComment,
    fileName,
    commentBody,
    editBody,
    handleSubmitComment,
    handleSubmitEdit,
    handleCloseCommentForm,
    handleCancelEdit,
    isSubmitting,
    setPanelContent,
  ]);

  useEffect(() => {
    if (activeSelection || editingComment) {
      textareaRef.current?.focus();
    }
  }, [activeSelection, editingComment]);

  const renderAnnotation = useCallback(
    (annotation: DiffLineAnnotation<AnnotationMetadata>) => {
      const comment = annotation.metadata.comment;
      const isEditing = editingCommentId === comment.id;

      return (
        <CommentDisplay
          comment={comment}
          isEditing={isEditing}
          onEdit={() => handleStartEdit(comment)}
          onDelete={() => handleDeleteComment(comment.id)}
          isSubmitting={isSubmitting}
        />
      );
    },
    [editingCommentId, handleStartEdit, handleDeleteComment, isSubmitting],
  );

  const hasUnsavedContentRef = useRef(hasUnsavedContent);
  useEffect(() => {
    hasUnsavedContentRef.current = hasUnsavedContent;
  }, [hasUnsavedContent]);

  const renderHoverUtility = useCallback(
    (
      getHoveredLine: () =>
        | { lineNumber: number; side: AnnotationSide }
        | undefined,
    ) => {
      if (!user) return null;

      const button = document.createElement("button");
      button.className =
        "flex items-center justify-center size-5 rounded bg-primary text-primary-foreground hover:bg-primary/90 transition-colors";
      // Static SVG content - safe to use innerHTML
      button.innerHTML = `<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/><path d="M12 7v6"/><path d="M9 10h6"/></svg>`;
      button.addEventListener("click", () => {
        // Don't open new comment if there's unsaved content
        if (hasUnsavedContentRef.current) {
          return;
        }
        const hovered = getHoveredLine();
        if (hovered) {
          // Clear any editing state
          setEditingCommentId(null);
          setEditBody("");
          // Default to "additions" side if not specified
          const side = hovered.side ?? "additions";
          setActiveSelection({
            start: hovered.lineNumber,
            end: hovered.lineNumber,
            side,
          });
        }
      });
      return button;
    },
    [user],
  );

  if (!hasContent) {
    return (
      <div className="flex h-full flex-col">
        <DiffFileHeader
          path={filePath}
          status={fileStatus}
          diffStyle={diffStyle}
          onDiffStyleChange={setDiffStyle}
          leadingContent={<SidebarTrigger />}
        />
        <div className="flex flex-1 items-center justify-center p-8 text-muted-foreground">
          <span>No diff content available</span>
        </div>
      </div>
    );
  }

  return (
    <div className="flex h-full flex-col overflow-hidden">
      <DiffFileHeader
        path={filePath}
        status={fileStatus}
        diffStyle={diffStyle}
        onDiffStyleChange={setDiffStyle}
        leadingContent={<SidebarTrigger />}
      />
      <div className="relative flex-1 overflow-auto pb-[35vh]">
        <MultiFileDiff
          oldFile={{ name: fileName, contents: oldContent ?? "" }}
          newFile={{ name: fileName, contents: newContent ?? "" }}
          lineAnnotations={lineAnnotations}
          selectedLines={displaySelection}
          renderAnnotation={renderAnnotation}
          options={{
            diffStyle,
            theme: {
              dark: "tokyo-night",
              light: "tokyo-night-light",
            },
            enableLineSelection: !!user,
            enableHoverUtility: !!user,
            onLineSelectionEnd: handleLineSelectionEnd,
            renderHoverUtility,
          }}
        />
      </div>
    </div>
  );
}

type CommentPanelProps = {
  fileName: string;
  value: string;
  onChange: (value: string) => void;
  onSubmit: () => void;
  onClose: () => void;
  isSubmitting: boolean;
  textareaRef: React.RefObject<HTMLTextAreaElement | null>;
} & (
  | { mode: "create"; selection: LineSelection; comment?: never }
  | { mode: "edit"; comment: ReviewComment; selection?: never }
);

function CommentPanel({
  mode,
  fileName,
  selection,
  comment,
  value,
  onChange,
  onSubmit,
  onClose,
  isSubmitting,
  textareaRef,
}: CommentPanelProps) {
  const isEdit = mode === "edit";

  const lineInfo = isEdit
    ? comment.startLine === comment.endLine
      ? `L${comment.startLine}`
      : `L${comment.startLine}-${comment.endLine}`
    : selection.start === selection.end
      ? `L${selection.start}`
      : `L${selection.start}-${selection.end}`;

  const sideLabel = isEdit
    ? comment.side === "additions"
      ? "New"
      : "Old"
    : selection.side === "additions"
      ? "New"
      : "Old";

  return (
    <div className="flex flex-col gap-2 p-3">
      <Textarea
        ref={textareaRef}
        className="min-h-20 rounded-xl"
        placeholder={isEdit ? "Edit your comment..." : "Write a comment..."}
        value={value}
        onChange={(e) => onChange(e.target.value)}
        disabled={isSubmitting}
      />
      <Toolbar className="justify-between pl-3">
        <div className="flex items-center gap-2 text-muted-foreground text-xs">
          <span className="font-medium text-foreground">{fileName}</span>
          <span>
            {sideLabel} {lineInfo}
          </span>
        </div>
        <ToolbarGroup>
          <ToolbarButton
            render={
              <Button
                variant="ghost"
                size="sm"
                onClick={onClose}
                disabled={isSubmitting}
              >
                Cancel
              </Button>
            }
          />
          <ToolbarButton
            render={
              <Button
                size="sm"
                onClick={onSubmit}
                disabled={!value.trim() || isSubmitting}
              >
                {isSubmitting
                  ? isEdit
                    ? "Saving..."
                    : "Posting..."
                  : isEdit
                    ? "Save"
                    : "Comment"}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </div>
  );
}

interface CommentDisplayProps {
  comment: ReviewComment;
  isEditing: boolean;
  onEdit: () => void;
  onDelete: () => void;
  isSubmitting: boolean;
}

function CommentDisplay({
  comment,
  isEditing,
  onEdit,
  onDelete,
  isSubmitting,
}: CommentDisplayProps) {
  const canEdit = comment.viewerPermissions?.canEdit ?? false;
  const canDelete = comment.viewerPermissions?.canDelete ?? false;

  return (
    <div
      className={`border-l p-3 ${isEditing ? "border-orange-500 bg-orange-500/10" : "border-primary bg-muted/50"}`}
    >
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-2 text-muted-foreground text-xs">
          <Avatar>
            <AvatarFallback>
              {getInitials(comment.author?.username)}
            </AvatarFallback>
            <AvatarImage src={comment.author?.avatarUrl} />
          </Avatar>
          <span className="font-medium text-foreground">
            {comment.author?.username ?? "Unknown"}
          </span>
          <span>
            {comment.startLine === comment.endLine
              ? `Line ${comment.startLine}`
              : `Lines ${comment.startLine}-${comment.endLine}`}
          </span>
          {isEditing && <Badge variant="warning">Editing</Badge>}
        </div>
        {(canEdit || canDelete) && !isEditing && (
          <Toolbar className="border-none">
            {canEdit && (
              <Button
                variant="ghost"
                size="icon-xs"
                onClick={onEdit}
                disabled={isSubmitting}
                title="Edit comment"
              >
                <PencilIcon />
              </Button>
            )}
            {canDelete && (
              <Popover>
                <PopoverTrigger
                  render={
                    <Button
                      variant="ghost"
                      size="icon-xs"
                      disabled={isSubmitting}
                      title="Delete comment"
                    />
                  }
                >
                  <TrashIcon />
                </PopoverTrigger>
                <PopoverPopup
                  tooltipStyle
                  side="inline-start"
                  align="center"
                  className="rounded-xl"
                  style={{ padding: 0 }}
                >
                  <Toolbar className="gap-1 border-none p-1">
                    <PopoverClose
                      render={
                        <Button variant="ghost" size="sm">
                          Cancel
                        </Button>
                      }
                    />
                    <PopoverClose
                      render={
                        <Button
                          variant="destructive"
                          size="sm"
                          onClick={onDelete}
                        >
                          Delete
                        </Button>
                      }
                    />
                  </Toolbar>
                </PopoverPopup>
              </Popover>
            )}
          </Toolbar>
        )}
      </div>
      <div className="mt-2 text-sm">
        <Markdown>{comment.body}</Markdown>
      </div>
    </div>
  );
}
