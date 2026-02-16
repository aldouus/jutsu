import { GitCommitIcon, HistoryIcon } from "lucide-react";
import Link from "next/link";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import {
  PreviewCard,
  PreviewCardPopup,
  PreviewCardTrigger,
} from "@/components/ui/preview-card";
import { formatRelativeTime } from "@/lib/utils";

interface LatestChangeProps {
  owner: string;
  repo: string;
  bookmarkName?: string;
  change?: {
    changeId: string;
    commitId: string;
    description: string;
    timestamp: string;
    authorUsername?: string;
    authorAvatarUrl?: string;
    authorName?: string;
  };
  totalChanges: number;
}

export function LatestChange({
  owner,
  repo,
  bookmarkName,
  change,
  totalChanges,
}: LatestChangeProps) {
  if (!change) {
    return null;
  }

  const firstLine = change.description.split("\n")[0] || "No description";
  const bookmarkSlug = bookmarkName
    ? encodeURIComponent(bookmarkName.replace(/\s+/g, "-"))
    : null;
  const changeUrl = bookmarkSlug
    ? `/${owner}/${repo}/${bookmarkSlug}/change/${change.changeId}`
    : `/${owner}/${repo}/change/${change.changeId}`;

  const initials = change.authorUsername?.slice(0, 2).toUpperCase() ?? "?";
  const displayName = change.authorName || change.authorUsername;
  const profileUrl = change.authorUsername
    ? `/${change.authorUsername}`
    : undefined;

  return (
    <div className="flex items-center gap-3 border-b bg-muted/30 px-4 py-3">
      {profileUrl ? (
        <PreviewCard>
          <PreviewCardTrigger
            render={
              <Link href={profileUrl} className="flex items-center gap-2" />
            }
          >
            <Avatar className="size-6">
              {change.authorAvatarUrl && (
                <AvatarImage
                  src={change.authorAvatarUrl}
                  alt={change.authorUsername ?? ""}
                />
              )}
              <AvatarFallback className="text-xs">{initials}</AvatarFallback>
            </Avatar>
            <span className="font-semibold text-sm hover:text-primary hover:underline">
              {change.authorUsername ?? "Unknown"}
            </span>
          </PreviewCardTrigger>
          <PreviewCardPopup>
            <div className="flex items-center gap-3">
              <Avatar className="size-12">
                {change.authorAvatarUrl && (
                  <AvatarImage
                    src={change.authorAvatarUrl}
                    alt={change.authorUsername ?? ""}
                  />
                )}
                <AvatarFallback>{initials}</AvatarFallback>
              </Avatar>
              <div className="min-w-0">
                {displayName && (
                  <p className="truncate font-semibold text-sm">
                    {displayName}
                  </p>
                )}
                {change.authorUsername && (
                  <p className="truncate text-muted-foreground text-sm">
                    @{change.authorUsername}
                  </p>
                )}
              </div>
            </div>
          </PreviewCardPopup>
        </PreviewCard>
      ) : (
        <>
          <Avatar className="size-6">
            <AvatarFallback className="text-xs">{initials}</AvatarFallback>
          </Avatar>
          <span className="font-semibold text-sm">
            {change.authorUsername ?? "Unknown"}
          </span>
        </>
      )}

      <Link
        href={changeUrl}
        className="flex-1 truncate text-sm hover:text-primary hover:underline"
      >
        {firstLine}
      </Link>

      <Link
        href={changeUrl}
        className="flex items-center gap-1.5 font-mono text-muted-foreground text-xs hover:text-primary hover:underline"
      >
        <GitCommitIcon className="size-3.5" />
        {change.changeId.slice(0, 7)}
      </Link>

      <span className="text-muted-foreground text-xs">
        {formatRelativeTime(change.timestamp)}
      </span>

      <Link
        href={`/${owner}/${repo}/changes`}
        className="flex items-center gap-1.5 text-muted-foreground text-xs hover:text-primary"
      >
        <HistoryIcon className="size-3.5" />
        <span>
          {totalChanges.toLocaleString()} change{totalChanges !== 1 ? "s" : ""}
        </span>
      </Link>
    </div>
  );
}
