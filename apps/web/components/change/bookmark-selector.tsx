"use client";

import { GitBranchIcon } from "lucide-react";
import {
  Select,
  SelectItem,
  SelectPopup,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import type { Bookmark } from "@/lib/types/change";

interface BookmarkSelectorProps {
  bookmarks: Bookmark[];
  currentBookmark?: string;
  onBookmarkChange: (bookmarkId: string | undefined) => void;
}

export function BookmarkSelector({
  bookmarks,
  currentBookmark,
  onBookmarkChange,
}: BookmarkSelectorProps) {
  return (
    <div className="flex items-center gap-2 border-b px-3 py-2">
      <GitBranchIcon className="size-4 text-muted-foreground" />
      <div className="flex min-w-0 flex-1 flex-col">
        <span className="text-muted-foreground text-[10px]">
          Current Bookmark
        </span>
        <Select value={currentBookmark} onValueChange={onBookmarkChange}>
          <SelectTrigger
            size="sm"
            className="h-7 min-w-0 border-0 bg-transparent p-0 shadow-none"
          >
            <SelectValue />
          </SelectTrigger>
          <SelectPopup>
            {bookmarks.map((bookmark) => (
              <SelectItem key={bookmark.id} value={bookmark.id}>
                {bookmark.name}
              </SelectItem>
            ))}
          </SelectPopup>
        </Select>
      </div>
    </div>
  );
}
