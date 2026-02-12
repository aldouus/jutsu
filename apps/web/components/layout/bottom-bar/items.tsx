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
import { BarButton } from "./bar-button";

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
      <BarButton
        label="Previous File"
        icon={ChevronLeftIcon}
        onClick={previousHref ? undefined : onPrevious}
        disabled={!hasPrevious}
        render={
          previousHref && hasPrevious ? <Link href={previousHref} /> : undefined
        }
      />
      <BarButton
        label="Next File"
        icon={ChevronRightIcon}
        onClick={nextHref ? undefined : onNext}
        disabled={!hasNext}
        render={nextHref && hasNext ? <Link href={nextHref} /> : undefined}
      />
    </>
  );
}

interface RepoButtonsProps {
  repoPath: string;
}

const repoButtonConfig = [
  { key: "code", label: "Code", icon: CodeIcon, path: "" },
  { key: "pulls", label: "PRs", icon: GitPullRequestIcon, path: "/pulls" },
  { key: "issues", label: "Issues", icon: CircleDotIcon, path: "/issues" },
  {
    key: "changes",
    label: "Changes",
    icon: GitCommitHorizontalIcon,
    path: "/changes",
  },
  {
    key: "settings",
    label: "Settings",
    icon: SettingsIcon,
    path: "/settings",
  },
] as const;

export function RepoButtons({ repoPath }: RepoButtonsProps) {
  return (
    <>
      {repoButtonConfig.map(({ key, label, icon, path }) => (
        <BarButton
          key={key}
          label={label}
          icon={icon}
          render={<Link href={`/${repoPath}${path}`} />}
        />
      ))}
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

  const starLabel = optimisticStarred ? "Starred" : "Star";

  return (
    <BarButton
      label={starLabel}
      icon={({ className }) => (
        <Star
          className={`${className} ${optimisticStarred ? "fill-yellow-400 text-yellow-400" : ""}`}
        />
      )}
      onClick={handleClick}
      disabled={isPending}
    />
  );
}
