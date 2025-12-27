import { Effect } from "effect";
import { connection } from "next/server";
import { Suspense } from "react";
import { getUserByUsername } from "@/lib/dal/accounts/user";

async function UserContent({
  params,
}: {
  params: Promise<{ username: string }>;
}) {
  await connection();
  const { username } = await params;
  const user = await Effect.runPromise(getUserByUsername(username));
  return <pre>{JSON.stringify(user, null, 2)}</pre>;
}

export default function Page({
  params,
}: {
  params: Promise<{ username: string }>;
}) {
  return (
    <main>
      <Suspense fallback={null}>
        <UserContent params={params} />
      </Suspense>
    </main>
  );
}
