"use client";

import { SettingsIcon, ZapIcon } from "lucide-react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { BarButton } from "@/components/layout/bottom-bar/bar-button";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { cn } from "@/lib/utils";

interface SettingsNavProps {
  username: string;
  repo: string;
}

const items = [
  { label: "General", icon: SettingsIcon, segment: "" },
  { label: "Actions", icon: ZapIcon, segment: "/actions" },
] as const;

export function SettingsNav({ username, repo }: SettingsNavProps) {
  const pathname = usePathname();
  const basePath = `/${username}/${repo}/settings`;

  useBottomBarLayout({
    center: (
      <>
        {items.map(({ label, icon, segment }) => (
          <BarButton
            key={label}
            label={label}
            icon={icon}
            render={<Link href={`${basePath}${segment}`} />}
          />
        ))}
      </>
    ),
  });

  return (
    <nav className="mb-10 flex gap-1 border-b border-border">
      {items.map(({ label, icon: Icon, segment }) => {
        const href = `${basePath}${segment}`;
        const isActive = segment
          ? pathname.startsWith(href)
          : pathname === basePath || pathname === `${basePath}/`;

        return (
          <Link
            key={label}
            href={href}
            className={cn(
              "-mb-px flex items-center gap-2 border-b-2 px-4 py-2.5 text-sm transition-colors",
              isActive
                ? "border-foreground font-medium text-foreground"
                : "border-transparent text-muted-foreground hover:border-border hover:text-foreground",
            )}
          >
            <Icon className="size-4" />
            {label}
          </Link>
        );
      })}
    </nav>
  );
}
