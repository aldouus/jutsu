import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { SetBottomBar } from "@/components/layout";
import { CloneDropdown } from "@/components/repo";
import { Skeleton } from "@/components/ui/skeleton";
import { getCloneUrl, getSshCloneUrl } from "@/lib/constants";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";
import { RepoSettingsForm } from "./repo-settings-form";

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

  const cloneUrl = getCloneUrl(username, repo);
  const sshUrl = getSshCloneUrl(username, repo);

  return (
    <main className="container mx-auto max-w-[1400px] p-6">
      <SetBottomBar
        center={<CloneDropdown cloneUrl={cloneUrl} sshUrl={sshUrl} />}
      />
      <h1 className="mb-6 font-semibold text-2xl">Repository Settings</h1>
      <RepoSettingsForm repository={repository} ownerUsername={username} />
    </main>
  );
}

function SettingsLoading() {
  return (
    <main className="container mx-auto max-w-[1400px] p-6">
      <Skeleton className="mb-6 h-8 w-48" />
      <div className="flex flex-col gap-6">
        <Skeleton className="h-80 w-full rounded-2xl" />
        <Skeleton className="h-px w-full" />
        <Skeleton className="h-40 w-full rounded-2xl" />
      </div>
    </main>
  );
}

export default function RepoSettingsPage({ params }: PageProps) {
  return (
    <Suspense fallback={<SettingsLoading />}>
      <SettingsContent params={params} />
    </Suspense>
  );
}
