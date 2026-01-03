import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo } = await params;
  return {
    title: `Settings - ${username}/${repo}`,
    description: `Repository settings for ${username}/${repo}`,
  };
}

async function SettingsContent({ params }: PageProps) {
  await connection();
  const { username, repo } = await params;

  const repository = await Effect.runPromise(
    getRepositoryBySlug(username, repo).pipe(
      Effect.catchTag("ApiError", (e) => {
        if (e.status === 404) {
          notFound();
        }
        return Effect.fail(e);
      }),
    ),
  );

  return (
    <main className="container mx-auto max-w-4xl p-6">
      <h1 className="mb-6 font-semibold text-2xl">Repository Settings</h1>
      <pre className="rounded-lg bg-muted p-4 text-sm">
        {JSON.stringify(repository, null, 2)}
      </pre>
    </main>
  );
}

export default function RepoSettingsPage({ params }: PageProps) {
  return (
    <Suspense fallback={<div className="p-6">Loading settings...</div>}>
      <SettingsContent params={params} />
    </Suspense>
  );
}
