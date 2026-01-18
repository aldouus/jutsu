"use client";

import { GitPullRequestIcon, HomeIcon, SettingsIcon } from "lucide-react";
import Link from "next/link";
import { AuthButtons } from "@/components/layout/bottom-bar/items";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { Button } from "@/components/ui/button";
import { CloneDropdown } from "./clone-dropdown";
import { RepoStarButton } from "./star-button";

interface RepoBottomBarProps {
  owner: string;
  repo: string;
  cloneUrl: string;
  repositoryId: string;
  isLoggedIn: boolean;
  isStarred: boolean;
  user?: { id: string; username: string; avatarUrl?: string } | null;
  onStar: (
    repositoryId: string,
  ) => Promise<{ success: boolean; error?: string }>;
  onUnstar: (
    repositoryId: string,
  ) => Promise<{ success: boolean; error?: string }>;
}

export function RepoBottomBar({
  owner,
  repo,
  cloneUrl,
  repositoryId,
  isLoggedIn,
  isStarred,
  user,
  onStar,
  onUnstar,
}: RepoBottomBarProps) {
  const repoPath = `${owner}/${repo}`;

  useBottomBarLayout({
    left: (
      <>
        <Button key="home" variant="ghost" size="sm" render={<Link href="/" />}>
          <HomeIcon className="size-4" />
          <span>Home</span>
        </Button>
        {isLoggedIn && (
          <Button
            key="new-pr"
            variant="ghost"
            size="sm"
            render={<Link href={`/${repoPath}/pulls`} />}
          >
            <GitPullRequestIcon className="size-4" />
            <span>Pull Requests</span>
          </Button>
        )}
        <Button
          key="settings"
          variant="ghost"
          size="sm"
          render={<Link href={`/${repoPath}/settings`} />}
        >
          <SettingsIcon className="size-4" />
          <span>Settings</span>
        </Button>
      </>
    ),
    center: (
      <>
        {isLoggedIn && (
          <RepoStarButton
            repositoryId={repositoryId}
            isStarred={isStarred}
            onStar={onStar}
            onUnstar={onUnstar}
          />
        )}
        <CloneDropdown cloneUrl={cloneUrl} />
      </>
    ),
    right: <AuthButtons user={user} />,
  });

  return null;
}
