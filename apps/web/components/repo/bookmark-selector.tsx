"use client";

import { CheckIcon, ChevronDownIcon } from "lucide-react";
import { useRouter } from "next/navigation";
import { useCallback, useMemo } from "react";
import { Button } from "@/components/ui/button";
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from "@/components/ui/popover";

interface Bookmark {
  id: string;
  name: string;
  headCommitId?: string;
}

interface BookmarkSelectorProps {
  bookmarks: Bookmark[];
  currentBookmark?: string;
  owner: string;
  repo: string;
}

export function BookmarkSelector({
  bookmarks,
  currentBookmark,
  owner,
  repo,
}: BookmarkSelectorProps) {
  const router = useRouter();

  const safeBookmarks = Array.isArray(bookmarks) ? bookmarks : [];

  const selected = useMemo(
    () =>
      safeBookmarks.find(
        (b) => b.name.replace(/\s+/g, "-") === currentBookmark,
      ) ??
      safeBookmarks.find((b) => b.name === currentBookmark) ??
      safeBookmarks[0],
    [safeBookmarks, currentBookmark],
  );

  const handleSelect = useCallback(
    (bookmark: Bookmark) => {
      const slug = encodeURIComponent(bookmark.name.replace(/\s+/g, "-"));
      router.push(`/${owner}/${repo}/${slug}`);
    },
    [router, owner, repo],
  );

  if (safeBookmarks.length === 0) {
    return (
      <Button variant="outline" size="sm" disabled>
        No bookmarks
      </Button>
    );
  }

  return (
    <Popover>
      <PopoverTrigger
        render={
          <Button variant="outline" size="sm">
            {selected?.name ?? "main"}
            <ChevronDownIcon className="size-3.5 text-muted-foreground" />
          </Button>
        }
      />
      <PopoverContent align="start" className="w-56 p-0">
        <ul className="max-h-64 overflow-y-auto py-1">
          {safeBookmarks.map((bookmark) => (
            <li key={bookmark.id}>
              <button
                type="button"
                className="flex w-full items-center gap-2 px-2 py-1.5 text-left text-sm transition-colors hover:bg-muted/50"
                onClick={() => handleSelect(bookmark)}
              >
                <span className="w-4 shrink-0">
                  {bookmark.name === selected?.name && (
                    <CheckIcon className="size-3.5" />
                  )}
                </span>
                <span className="truncate">{bookmark.name}</span>
              </button>
            </li>
          ))}
        </ul>
      </PopoverContent>
    </Popover>
  );
}
