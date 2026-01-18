"use client";

import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import type { ChangeAuthor } from "@/lib/types/change";

interface AuthorInfoProps {
  authors: ChangeAuthor[];
  timestamp: string;
}

function formatTimeAgo(dateString: string): string {
  const date = new Date(dateString);
  const now = new Date();
  const seconds = Math.floor((now.getTime() - date.getTime()) / 1000);

  if (seconds < 60) return `${seconds} seconds ago`;
  const minutes = Math.floor(seconds / 60);
  if (minutes < 60) return `${minutes} minute${minutes !== 2 ? "s" : ""} ago`;
  const hours = Math.floor(minutes / 60);
  if (hours < 24) return `${hours} hour${hours !== 1 ? "s" : ""} ago`;
  const days = Math.floor(hours / 24);
  if (days < 30) return `${days} day${days !== 1 ? "s" : ""} ago`;
  const months = Math.floor(days / 30);
  if (months < 12) return `${months} month${months !== 1 ? "s" : ""} ago`;
  const years = Math.floor(months / 12);
  return `${years} year${years !== 1 ? "s" : ""} ago`;
}

function formatDate(dateString: string): string {
  const date = new Date(dateString);
  return date.toLocaleString("en-US", {
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
    hour12: false,
  });
}

export function AuthorInfo({ authors, timestamp }: AuthorInfoProps) {
  const safeAuthors = Array.isArray(authors) ? authors : [];

  return (
    <div className="space-y-2 px-3 py-2">
      <div className="flex items-center justify-between">
        <span className="text-[10px] text-muted-foreground uppercase tracking-wide">
          Author(s):
        </span>
        <div className="text-right">
          <div className="font-medium text-xs">{formatTimeAgo(timestamp)}</div>
          <div className="text-[10px] text-muted-foreground">
            {formatDate(timestamp)}
          </div>
        </div>
      </div>
      <div className="space-y-1.5">
        {safeAuthors.map((author) => {
          const displayName = author.username ?? author.name ?? "Unknown";
          return (
            <div key={author.email} className="flex items-center gap-2">
              <Avatar className="size-5">
                {author.avatarUrl && <AvatarImage src={author.avatarUrl} />}
                <AvatarFallback className="text-[10px]">
                  {displayName.slice(0, 2).toUpperCase()}
                </AvatarFallback>
              </Avatar>
              <div className="min-w-0 flex-1">
                <span className="font-medium text-sm">{displayName}</span>{" "}
                <span className="text-muted-foreground text-xs">
                  &lt;{author.email}&gt;
                </span>
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}
