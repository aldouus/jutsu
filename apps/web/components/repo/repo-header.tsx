"use client";

import { BookOpenIcon, LockIcon } from "lucide-react";
import Link from "next/link";
import { Badge } from "@/components/ui/badge";

interface RepoHeaderProps {
  owner: string;
  name: string;
  description?: string;
  visibility: "public" | "private";
}

export function RepoHeader({
  owner,
  name,
  description,
  visibility,
}: RepoHeaderProps) {
  return (
    <div className="space-y-2">
      <div className="flex items-center gap-2">
        <BookOpenIcon className="size-4 text-muted-foreground" />
        <h1 className="text-xl">
          <Link href={`/${owner}`} className="text-primary hover:underline">
            {owner}
          </Link>
          <span className="mx-1 text-muted-foreground">/</span>
          <Link
            href={`/${owner}/${name}`}
            className="font-semibold text-primary hover:underline"
          >
            {name}
          </Link>
        </h1>
        <Badge variant={visibility === "private" ? "secondary" : "outline"}>
          {visibility === "private" && <LockIcon className="mr-1 size-3" />}
          {visibility}
        </Badge>
      </div>
      {description && (
        <p className="text-muted-foreground text-sm">{description}</p>
      )}
    </div>
  );
}
