import { Effect } from "effect";
import { getUserByUsername } from "@/lib/dal/accounts/user";

export default async function Page({
  params,
}: {
  params: Promise<{ username: string }>;
}) {
  const { username } = await params;
  const user = await Effect.runPromise(getUserByUsername(username));
  return (
    <main>
      <pre>{JSON.stringify(user, null, 2)}</pre>
    </main>
  );
}
