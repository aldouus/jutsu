"use client";

import {
  ArrowLeftIcon,
  ChevronLeftIcon,
  ChevronRightIcon,
  CircleDotIcon,
  CodeIcon,
  GitCommitHorizontalIcon,
  GitPullRequestIcon,
  HomeIcon,
  SettingsIcon,
  Star,
} from "lucide-react";
import Link from "next/link";
import { useEffect, useState, useTransition } from "react";
import { useLoginPanel } from "@/components/auth/login-panel";
import { useRegisterPanel } from "@/components/auth/register-panel";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Button } from "@/components/ui/button";

declare global {
  interface Window {
    __JUTSU_USER__?: {
      id: string;
      username: string;
      avatarUrl?: string;
    };
  }
}

export function HomeButton() {
  return (
    <Button
      key="home"
      variant="ghost"
      size="icon-sm"
      title="Home"
      render={
        <Link href="/">
          <HomeIcon className="size-4" />
        </Link>
      }
    />
  );
}

export function BackButton() {
  return (
    <Button
      key="back"
      variant="ghost"
      size="icon-sm"
      title="Go back"
      onClick={() => window.history.back()}
    >
      <ArrowLeftIcon className="size-4" />
    </Button>
  );
}

interface FileNavigationProps {
  onPrevious?: () => void;
  onNext?: () => void;
  previousHref?: string;
  nextHref?: string;
  hasPrevious: boolean;
  hasNext: boolean;
}

export function FileNavigation({
  onPrevious,
  onNext,
  previousHref,
  nextHref,
  hasPrevious,
  hasNext,
}: FileNavigationProps) {
  return (
    <>
      <Button
        key="prev-file"
        variant="ghost"
        size="sm"
        onClick={previousHref ? undefined : onPrevious}
        disabled={!hasPrevious}
        render={
          previousHref && hasPrevious ? <Link href={previousHref} /> : undefined
        }
      >
        <ChevronLeftIcon className="size-4" />
        <span className="hidden sm:inline">Previous File</span>
      </Button>

      <Button
        key="next-file"
        variant="ghost"
        size="sm"
        onClick={nextHref ? undefined : onNext}
        disabled={!hasNext}
        render={nextHref && hasNext ? <Link href={nextHref} /> : undefined}
      >
        <span className="hidden sm:inline">Next File</span>
        <ChevronRightIcon className="size-4" />
      </Button>
    </>
  );
}

interface RepoButtonsProps {
  repoPath: string;
}

export function RepoButtons({ repoPath }: RepoButtonsProps) {
  return (
    <>
      <Button
        key="code"
        variant="ghost"
        size="sm"
        render={<Link href={`/${repoPath}`} />}
      >
        <CodeIcon className="size-4" />
        <span className="hidden sm:inline">Code</span>
      </Button>

      <Button
        key="pulls"
        variant="ghost"
        size="sm"
        render={<Link href={`/${repoPath}/pulls`} />}
      >
        <GitPullRequestIcon className="size-4" />
        <span className="hidden sm:inline">PRs</span>
      </Button>

      <Button
        key="issues"
        variant="ghost"
        size="sm"
        render={<Link href={`/${repoPath}/issues`} />}
      >
        <CircleDotIcon className="size-4" />
        <span className="hidden sm:inline">Issues</span>
      </Button>

      <Button
        key="changes"
        variant="ghost"
        size="sm"
        render={<Link href={`/${repoPath}/changes`} />}
      >
        <GitCommitHorizontalIcon className="size-4" />
        <span className="hidden sm:inline">Changes</span>
      </Button>

      <Button
        key="settings"
        variant="ghost"
        size="sm"
        render={<Link href={`/${repoPath}/settings`} />}
      >
        <SettingsIcon className="size-4" />
        <span className="hidden sm:inline">Settings</span>
      </Button>
    </>
  );
}

export interface AuthButtonsProps {
  user?: {
    id: string;
    username: string;
    avatarUrl?: string;
  } | null;
}

export function AuthButtons({ user: serverUser }: AuthButtonsProps) {
  const [clientUser, setClientUser] =
    useState<AuthButtonsProps["user"]>(undefined);

  useEffect(() => {
    if (typeof window !== "undefined" && window.__JUTSU_USER__) {
      setClientUser(window.__JUTSU_USER__);
    }
  }, []);

  const user = serverUser ?? clientUser;

  if (user) {
    return (
      <Button
        key="profile"
        variant="ghost"
        size="icon"
        render={<Link href="/settings/profile" />}
      >
        <Avatar className="size-7">
          {user.avatarUrl && <AvatarImage src={user.avatarUrl} />}
          <AvatarFallback>
            {user.username.slice(0, 2).toUpperCase()}
          </AvatarFallback>
        </Avatar>
      </Button>
    );
  }

  return <AuthButtonsLoggedOut />;
}

function AuthButtonsLoggedOut() {
  const { open: openLogin } = useLoginPanel();
  const { open: openRegister } = useRegisterPanel();

  return (
    <>
      <Button key="signin" variant="ghost" size="sm" onClick={openLogin}>
        <span className="sm:hidden">In</span>
        <span className="hidden sm:inline">Sign in</span>
      </Button>
      <Button key="signup" size="sm" onClick={openRegister}>
        <span className="sm:hidden">Up</span>
        <span className="hidden sm:inline">Sign up</span>
      </Button>
    </>
  );
}

export interface StarButtonProps {
  repositoryId: string;
  isStarred: boolean;
  starId?: string;
  onStar: (repositoryId: string) => Promise<void>;
  onUnstar: (starId: string) => Promise<void>;
}

export function StarButton({
  repositoryId,
  isStarred,
  starId,
  onStar,
  onUnstar,
}: StarButtonProps) {
  const [isPending, startTransition] = useTransition();
  const [optimisticStarred, setOptimisticStarred] = useState(isStarred);

  useEffect(() => {
    setOptimisticStarred(isStarred);
  }, [isStarred]);

  const handleClick = () => {
    setOptimisticStarred(!optimisticStarred);
    startTransition(async () => {
      if (isStarred && starId) {
        await onUnstar(starId);
      } else {
        await onStar(repositoryId);
      }
    });
  };

  return (
    <Button
      key="star"
      variant="ghost"
      size="sm"
      onClick={handleClick}
      disabled={isPending}
    >
      <Star
        className={`size-4 ${optimisticStarred ? "fill-yellow-400 text-yellow-400" : ""}`}
      />
      <span className="hidden sm:inline">
        {optimisticStarred ? "Starred" : "Star"}
      </span>
    </Button>
  );
}
