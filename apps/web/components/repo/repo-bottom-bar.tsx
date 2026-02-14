"use client";

import {
  AuthButtons,
  BackButton,
  HomeButton,
  RepoButtons,
} from "@/components/layout/bottom-bar/items";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { BookmarkSelector } from "./bookmark-selector";
import { CloneDropdown } from "./clone-dropdown";
import { RepoStarButton } from "./star-button";

interface Bookmark {
  id: string;
  name: string;
  headCommitId?: string;
}

interface RepoBottomBarProps {
  owner: string;
  repo: string;
  cloneUrl: string;
  sshUrl: string;
  repositoryId: string;
  isLoggedIn: boolean;
  isStarred: boolean;
  bookmarks: Bookmark[];
  currentBookmark?: string;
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
  sshUrl,
  repositoryId,
  isLoggedIn,
  isStarred,
  bookmarks,
  currentBookmark,
  user,
  onStar,
  onUnstar,
}: RepoBottomBarProps) {
  const repoPath = `${owner}/${repo}`;

  useBottomBarLayout({
    left: (
      <>
        <HomeButton />
        <BackButton />
        <RepoButtons repoPath={repoPath} />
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
        <CloneDropdown cloneUrl={cloneUrl} sshUrl={sshUrl} />
        <BookmarkSelector
          bookmarks={bookmarks}
          currentBookmark={currentBookmark}
          owner={owner}
          repo={repo}
        />
      </>
    ),
    right: <AuthButtons user={user} />,
  });

  return null;
}
