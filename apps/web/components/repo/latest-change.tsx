import { GitCommitIcon, HistoryIcon } from "lucide-react";
import Link from "next/link";
import { Avatar, AvatarFallback } from "@/components/ui/avatar";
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

  return (
    <div className="flex items-center gap-3 rounded-t-lg border-x border-t bg-muted/30 px-4 py-2.5">
      <Avatar className="size-6">
        <AvatarFallback className="text-xs">
          {change.authorUsername?.slice(0, 2).toUpperCase() ?? "?"}
        </AvatarFallback>
      </Avatar>

      <span className="font-medium text-sm">
        {change.authorUsername ?? "Unknown"}
      </span>

      <Link
        href={changeUrl}
        className="flex-1 truncate text-sm hover:text-primary hover:underline"
      >
        {firstLine}
      </Link>

      <Link
        href={changeUrl}
        className="flex items-center gap-1 font-mono text-muted-foreground text-xs hover:text-primary hover:underline"
      >
        <GitCommitIcon className="size-3" />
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
        <span>{totalChanges} changes</span>
      </Link>
    </div>
  );
}
