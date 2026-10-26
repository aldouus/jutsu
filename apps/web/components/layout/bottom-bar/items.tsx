"use client";

import { ContextMenu } from "@base-ui-components/react/context-menu";
import {
  ArrowLeftIcon,
  ChevronLeftIcon,
  ChevronRightIcon,
  CircleDotIcon,
  CodeIcon,
  GitCommitHorizontalIcon,
  GitPullRequestIcon,
  HomeIcon,
  LogOutIcon,
  PlayIcon,
  SettingsIcon,
  Star,
  UserIcon,
} from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState, useTransition } from "react";
import { logoutAction } from "@/app/(app)/settings/profile/actions";
import { useLoginPanel } from "@/components/auth/login-panel";
import { useRegisterPanel } from "@/components/auth/register-panel";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Button } from "@/components/ui/button";
import { toastManager } from "@/components/ui/toast";
import { BarButton } from "./bar-button";
import { useBottomBarCompact } from "./size-context";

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
  const compact = useBottomBarCompact();
  return (
    <Button
      key="home"
      variant="ghost"
      size={compact ? "icon-xs" : "icon-sm"}
      title="Home"
      render={
        <Link href="/">
          <HomeIcon className={compact ? "size-3.5" : "size-4"} />
        </Link>
      }
    />
  );
}

export function BackButton() {
  const compact = useBottomBarCompact();
  return (
    <Button
      key="back"
      variant="ghost"
      size={compact ? "icon-xs" : "icon-sm"}
      title="Go back"
      onClick={() => window.history.back()}
    >
      <ArrowLeftIcon className={compact ? "size-3.5" : "size-4"} />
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
  const router = useRouter();
  return (
    <>
      <BarButton
        label="Previous"
        icon={ChevronLeftIcon}
        onClick={previousHref ? () => router.push(previousHref) : onPrevious}
        disabled={!hasPrevious}
      />
      <BarButton
        label="Next"
        icon={ChevronRightIcon}
        iconPosition="end"
        onClick={nextHref ? () => router.push(nextHref) : onNext}
        disabled={!hasNext}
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
    key: "actions",
    label: "Actions",
    icon: PlayIcon,
    path: "/actions",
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

export function SettingsButton() {
  return (
    <BarButton
      key="settings"
      label="Settings"
      icon={SettingsIcon}
      render={<Link href="/settings/profile" />}
    />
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
  const router = useRouter();
  const [, startLogoutTransition] = useTransition();

  useEffect(() => {
    if (typeof window !== "undefined" && window.__JUTSU_USER__) {
      setClientUser(window.__JUTSU_USER__);
    }
  }, []);

  const handleLogout = () => {
    startLogoutTransition(async () => {
      const result = await logoutAction();
      if (!result.success) {
        toastManager.add({
          title: result.error ?? "Logout failed. Please try again.",
          type: "error",
        });
        return;
      }
      delete window.__JUTSU_USER__;
      window.location.href = "/";
    });
  };

  const user = serverUser ?? clientUser;

  const compact = useBottomBarCompact();

  if (user) {
    return (
      <ContextMenu.Root>
        <ContextMenu.Trigger className="inline-flex">
          <Button
            key="profile"
            variant="ghost"
            size={compact ? "icon-sm" : "icon"}
            render={<Link href={`/${user.username}`} />}
          >
            <Avatar className={compact ? "size-5" : "size-7"}>
              {user.avatarUrl && <AvatarImage src={user.avatarUrl} />}
              <AvatarFallback>
                {user.username.slice(0, 2).toUpperCase()}
              </AvatarFallback>
            </Avatar>
          </Button>
        </ContextMenu.Trigger>
        <ContextMenu.Portal>
          <ContextMenu.Positioner className="z-[10000]" sideOffset={8}>
            <ContextMenu.Popup className="min-w-40 rounded-lg border bg-popover p-1 shadow-lg">
              <ContextMenu.Item
                className="flex cursor-default select-none items-center gap-2 rounded-sm px-2 py-1 text-sm outline-none data-highlighted:bg-accent data-highlighted:text-accent-foreground"
                onClick={() => router.push(`/${user.username}`)}
              >
                <UserIcon className="size-4" />
                Profile
              </ContextMenu.Item>
              <ContextMenu.Item
                className="flex cursor-default select-none items-center gap-2 rounded-sm px-2 py-1 text-sm outline-none data-highlighted:bg-accent data-highlighted:text-accent-foreground"
                onClick={() => router.push("/settings/profile")}
              >
                <SettingsIcon className="size-4" />
                Settings
              </ContextMenu.Item>
              <ContextMenu.Separator className="mx-2 my-1 h-px bg-border" />
              <ContextMenu.Item
                className="flex cursor-default select-none items-center gap-2 rounded-sm px-2 py-1 text-destructive-foreground text-sm outline-none data-highlighted:bg-accent data-highlighted:text-accent-foreground"
                onClick={handleLogout}
              >
                <LogOutIcon className="size-4" />
                Log out
              </ContextMenu.Item>
            </ContextMenu.Popup>
          </ContextMenu.Positioner>
        </ContextMenu.Portal>
      </ContextMenu.Root>
    );
  }

  return <AuthButtonsLoggedOut />;
}

function AuthButtonsLoggedOut() {
  const { open: openLogin } = useLoginPanel();
  const { open: openRegister } = useRegisterPanel();
  const compact = useBottomBarCompact();
  const size = compact ? "xs" : "sm";

  return (
    <>
      <Button key="signin" variant="ghost" size={size} onClick={openLogin}>
        <span className="sm:hidden">In</span>
        <span className="hidden sm:inline">Sign in</span>
      </Button>
      <Button key="signup" size={size} onClick={openRegister}>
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
