import { Effect } from "effect";
import { notFound } from "next/navigation";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";

export default async function Page({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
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

  return (
    <main>
      <pre>{JSON.stringify(data, null, 2)}</pre>
    </main>
  );
}
