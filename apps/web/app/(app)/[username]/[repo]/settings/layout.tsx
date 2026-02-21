import { Suspense, type ReactNode } from "react";
import { SettingsNav } from "./settings-nav";

interface LayoutProps {
  children: ReactNode;
}

export default function RepoSettingsLayout({ children }: LayoutProps) {
  return (
    <main className="container mx-auto max-w-2xl px-6 py-10">
      <h1 className="mb-6 font-semibold text-2xl tracking-tight">Settings</h1>
      <Suspense>
        <SettingsNav />
      </Suspense>
      {children}
    </main>
  );
}
