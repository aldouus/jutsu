import { Effect } from "effect";
import { getHealthPing } from "@/lib/dal/system/health";

export default async function Home() {
  const data = await Effect.runPromise(getHealthPing());

  return (
    <main className="flex min-h-screen w-full items-center justify-center">
      <pre>{JSON.stringify(data, null, 2)}</pre>
    </main>
  );
}
