"use client";
import { WorkerPoolContextProvider } from "@pierre/diffs/react";
import { registerThemes } from "@/lib/diff-registry";

registerThemes();

export function DiffsProvider({ children }: { children: React.ReactNode }) {
  return (
    <WorkerPoolContextProvider
      poolOptions={{
        workerFactory: () =>
          new Worker(
            new URL("@pierre/diffs/worker/worker.js", import.meta.url),
            { type: "module" },
          ),
        poolSize: 4,
      }}
      highlighterOptions={{
        theme: { dark: "tokyo-night", light: "tokyo-night-light" },
        tokenizeMaxLineLength: 10_000,
      }}
    >
      {children}
    </WorkerPoolContextProvider>
  );
}
