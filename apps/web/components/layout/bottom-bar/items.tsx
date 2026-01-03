"use client";

import {
  ChevronLeftIcon,
  ChevronRightIcon,
  CodeIcon,
  HomeIcon,
  SettingsIcon,
} from "lucide-react";
import Link from "next/link";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Button } from "@/components/ui/button";

export function HomeButton() {
  return (
    <Button variant="ghost" size="sm" render={<Link href="/" />}>
      <HomeIcon className="size-4" />
      <span>Home</span>
    </Button>
  );
}

interface FileNavigationProps {
  onPrevious: () => void;
  onNext: () => void;
  hasPrevious: boolean;
  hasNext: boolean;
}

export function FileNavigation({
  onPrevious,
  onNext,
  hasPrevious,
  hasNext,
}: FileNavigationProps) {
  return (
    <>
      <Button
        variant="ghost"
        size="sm"
        onClick={onPrevious}
        disabled={!hasPrevious}
      >
        <ChevronLeftIcon className="size-4" />
        <span>Previous File</span>
      </Button>

      <Button variant="ghost" size="sm" onClick={onNext} disabled={!hasNext}>
        <span>Next File</span>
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
      <Button variant="ghost" size="sm" render={<Link href={`/${repoPath}`} />}>
        <CodeIcon className="size-4" />
        <span>Code</span>
      </Button>

      <Button
        variant="ghost"
        size="sm"
        render={<Link href={`/${repoPath}/settings`} />}
      >
        <SettingsIcon className="size-4" />
        <span>Settings</span>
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

export function AuthButtons({ user }: AuthButtonsProps) {
  if (user) {
    return (
      <Button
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

  return (
    <>
      <Button variant="ghost" size="sm" render={<Link href="/login" />}>
        Sign in
      </Button>
      <Button size="sm" render={<Link href="/register" />}>
        Sign up
      </Button>
    </>
  );
}
