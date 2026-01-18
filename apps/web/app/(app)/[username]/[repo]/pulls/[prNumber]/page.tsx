import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound, redirect } from "next/navigation";
import { connection } from "next/server";
import { getCachedRepositoryBySlug } from "@/lib/dal/cached";
import {
  getPullRequestByNumber,
  getPullRequestFiles,
} from "@/lib/dal/repos/pull-request";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
    prNumber: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo, prNumber } = await params;

  return {
    title: `PR #${prNumber} - ${username}/${repo}`,
    description: `View pull request #${prNumber} in ${username}/${repo}`,
  };
}

export default async function PullRequestPage({ params }: PageProps) {
  await connection();
  const { username, repo, prNumber } = await params;
  const prNum = Number.parseInt(prNumber, 10);

  if (Number.isNaN(prNum)) {
    notFound();
  }

  const { data: repository, error: repoError } =
    await getCachedRepositoryBySlug(username, repo);

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const pullRequest = await Effect.runPromise(
    getPullRequestByNumber(repository.id, prNum).pipe(
      Effect.catchAll(() => Effect.succeed(null)),
    ),
  );

  if (!pullRequest) {
    notFound();
  }

  const prId = pullRequest.id ?? "";

  const filesResult = await Effect.runPromise(
    getPullRequestFiles(prId).pipe(
      Effect.catchAll(() =>
        Effect.succeed({
          files: [] as Array<{
            path: string;
            status: "added" | "modified" | "deleted";
          }>,
        }),
      ),
    ),
  );

  const files = filesResult.files;
  const firstFile = files[0];

  if (firstFile) {
    redirect(`/${username}/${repo}/pulls/${prNumber}/files/${firstFile.path}`);
  }

  redirect(`/${username}/${repo}/pulls`);
}
