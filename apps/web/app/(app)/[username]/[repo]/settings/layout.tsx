import type { ReactNode } from "react";
import { SettingsNav } from "./settings-nav";

interface LayoutProps {
  children: ReactNode;
  params: Promise<{
    username: string;
    repo: string;
  }>;
}

export default async function RepoSettingsLayout({
  children,
  params,
}: LayoutProps) {
  const { username, repo } = await params;

  return (
    <main className="container mx-auto max-w-2xl px-6 py-10">
      <h1 className="mb-6 font-semibold text-2xl tracking-tight">Settings</h1>
      <SettingsNav username={username} repo={repo} />
      {children}
    </main>
  );
}
