import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { RunnerList } from "@/components/actions/runner-list";
import { RegistrationTokenDialog } from "@/components/actions/registration-token-dialog";
import { SecretList } from "@/components/actions/secret-list";
import { VariableList } from "@/components/actions/variable-list";
import { resolveRepositoryBySlug } from "@/lib/dal/cached";
import {
  listRunners,
  listSecrets,
  listVariables,
} from "@/lib/dal/repos/actions";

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
    title: `Actions Settings · ${username}/${repo}`,
  };
}

async function ActionsSettingsContent({ params }: PageProps) {
  await connection();
  const { username, repo } = await params;

  const { data: repository, error: repoError } =
    await resolveRepositoryBySlug(username, repo);

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const [runnersResult, secretsResult, variablesResult] =
    await Effect.runPromise(
      Effect.all(
        [
          listRunners({
            owner_type: "repository",
            owner_id: repository.id,
          }).pipe(
            Effect.map((data) => ({ data, error: null })),
            Effect.catchAll((e) =>
              Effect.succeed({ data: null, error: String(e) }),
            ),
          ),
          listSecrets({
            owner_type: "repository",
            owner_id: repository.id,
          }).pipe(
            Effect.map((data) => ({ data, error: null })),
            Effect.catchAll((e) =>
              Effect.succeed({ data: null, error: String(e) }),
            ),
          ),
          listVariables({
            owner_type: "repository",
            owner_id: repository.id,
          }).pipe(
            Effect.map((data) => ({ data, error: null })),
            Effect.catchAll((e) =>
              Effect.succeed({ data: null, error: String(e) }),
            ),
          ),
        ] as const,
        { concurrency: "unbounded" },
      ),
    );

  const unwrap = (result: { data: unknown }) => {
    const raw = result.data;
    const inner =
      raw && typeof raw === "object" && "data" in raw
        ? (raw as { data: unknown }).data
        : raw;
    return Array.isArray(inner) ? inner : [];
  };

  const runners = unwrap(runnersResult);
  const secrets = unwrap(secretsResult);
  const variables = unwrap(variablesResult);

  return (
    <div className="space-y-10">
        <section>
          <div className="mb-4 flex items-center justify-between">
            <h2 className="font-medium text-lg">Runners</h2>
            <RegistrationTokenDialog
              ownerType="repository"
              ownerId={repository.id}
            />
          </div>
          <RunnerList runners={runners} />
        </section>

        <hr className="border-border" />

        <section>
          <SecretList
            secrets={secrets}
            ownerType="repository"
            ownerId={repository.id}
          />
        </section>

        <hr className="border-border" />

        <section>
          <VariableList
            variables={variables}
            ownerType="repository"
            ownerId={repository.id}
          />
        </section>
      </div>
  );
}

function ActionsSettingsLoading() {
  return (
    <div className="space-y-10">
      <div>
        <div className="mb-4 h-5 w-24 animate-pulse rounded bg-muted" />
        <div className="h-32 w-full animate-pulse rounded-lg bg-muted" />
      </div>
      <hr className="border-border" />
      <div>
        <div className="mb-4 h-5 w-24 animate-pulse rounded bg-muted" />
        <div className="h-32 w-full animate-pulse rounded-lg bg-muted" />
      </div>
      <hr className="border-border" />
      <div>
        <div className="mb-4 h-5 w-24 animate-pulse rounded bg-muted" />
        <div className="h-32 w-full animate-pulse rounded-lg bg-muted" />
      </div>
    </div>
  );
}

export default function ActionsSettingsPage({ params }: PageProps) {
  return (
    <Suspense fallback={<ActionsSettingsLoading />}>
      <ActionsSettingsContent params={params} />
    </Suspense>
  );
}
