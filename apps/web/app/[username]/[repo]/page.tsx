import { Effect } from "effect";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";

async function RepoContent({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
  await connection();
  const { username, repo } = await params;
  const data = await Effect.runPromise(
    getRepositoryBySlug(username, repo).pipe(
      Effect.catchTag("ApiError", (e) => {
        if (e.status === 404) {
          notFound();
        }

        return Effect.fail(e);
      }),
    ),
  );

  return <pre>{JSON.stringify(data, null, 2)}</pre>;
}

export default function Page({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
  return (
    <main>
      <Suspense fallback={null}>
        <RepoContent params={params} />
      </Suspense>
    </main>
  );
}
