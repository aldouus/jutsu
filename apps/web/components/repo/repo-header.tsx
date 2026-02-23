"use client";

import { LockIcon } from "lucide-react";
import Link from "next/link";
import { ProfileAvatar } from "@/components/users/profile-avatar";
import { Badge } from "@/components/ui/badge";

interface OwnerData {
  avatar_urls?: { [key: string]: string };
  first_name?: string;
  last_name?: string;
  username?: string;
}

interface RepoHeaderProps {
  owner: string;
  name: string;
  description?: string;
  visibility: "public" | "private";
  ownerData?: OwnerData;
}

export function RepoHeader({
  owner,
  name,
  description,
  visibility,
  ownerData,
}: RepoHeaderProps) {
  return (
    <div className="space-y-2">
      <div className="flex items-center gap-2">
        <ProfileAvatar data={ownerData ?? { username: owner }} />
        <h1 className="text-2xl tracking-tight">
          <Link
            href={`/${owner}`}
            className="font-medium text-primary hover:underline"
          >
            {owner}
          </Link>
          <span className="mx-1.5 text-muted-foreground/60">/</span>
          <Link
            href={`/${owner}/${name}`}
            className="font-bold text-primary hover:underline"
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
