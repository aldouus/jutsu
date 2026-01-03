"use client";

import { ChevronDownIcon } from "lucide-react";
import Link from "next/link";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";

interface RepositoryHeaderProps {
  owner: {
    username: string;
    avatarUrl?: string;
  };
  repoName: string;
}

export function RepositoryHeader({ owner, repoName }: RepositoryHeaderProps) {
  return (
    <div className="flex items-center gap-2 border-b px-3 py-2">
      <Avatar className="size-5">
        {owner.avatarUrl && <AvatarImage src={owner.avatarUrl} />}
        <AvatarFallback className="text-[10px]">
          {owner.username.slice(0, 2).toUpperCase()}
        </AvatarFallback>
      </Avatar>
      <div className="flex min-w-0 flex-1 flex-col">
        <span className="text-muted-foreground text-[10px]">
          Current Repository
        </span>
        <Link
          href={`/${owner.username}/${repoName}`}
          className="flex items-center gap-1 truncate font-medium text-sm hover:underline"
        >
          {owner.username}/{repoName}
          <ChevronDownIcon className="size-3.5 shrink-0 opacity-50" />
        </Link>
      </div>
    </div>
  );
}
