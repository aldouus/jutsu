"use client";

import { Album } from "lucide-react";
import { useRouter } from "next/navigation";
import { useCallback, useMemo } from "react";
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
  owner: string;
  repo: string;
  changeId: string;
}

export function BookmarkSelector({
  bookmarks,
  currentBookmark,
  owner,
  repo,
  changeId,
}: BookmarkSelectorProps) {
  const router = useRouter();

  const safeBookmarks = Array.isArray(bookmarks) ? bookmarks : [];

  const selectedBookmark = useMemo(
    () =>
      safeBookmarks.find(
        (b) => b.name.replace(/\s+/g, "-") === currentBookmark,
      ) ?? safeBookmarks[0],
    [safeBookmarks, currentBookmark],
  );

  const handleBookmarkChange = useCallback(
    (bookmarkId: string | undefined) => {
      if (!bookmarkId) return;
      const bookmark = safeBookmarks.find((b) => b.id === bookmarkId);
      if (!bookmark) return;
      const slug = encodeURIComponent(bookmark.name.replace(/\s+/g, "-"));
      router.push(`/${owner}/${repo}/${slug}/change/${changeId}`);
    },
    [router, owner, repo, changeId, safeBookmarks],
  );

  return (
    <div className="flex items-center gap-2 border-b">
      <Album className="size-4 text-muted-foreground" />
      <div className="flex min-w-0 flex-1 flex-col">
        <span className="text-[10px] text-muted-foreground">
          Current Bookmark
        </span>
        <Select
          value={selectedBookmark?.id}
          onValueChange={handleBookmarkChange}
        >
          <SelectTrigger
            size="sm"
            className="h-7 min-w-0 border-0 bg-transparent p-0 shadow-none"
          >
            <SelectValue />
          </SelectTrigger>
          <SelectPopup>
            {safeBookmarks.map((bookmark) => (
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
