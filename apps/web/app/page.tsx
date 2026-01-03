import { Effect } from "effect";
import { connection } from "next/server";
import { Suspense } from "react";
import { getHealthPing } from "@/lib/dal/system/health";

async function HomeContent() {
  await connection();
  const data = await Effect.runPromise(getHealthPing());

  return <pre>{JSON.stringify(data, null, 2)}</pre>;
}

export default function Home() {
  return (
    <main className="flex min-h-screen w-full items-center justify-center">
      <Suspense fallback={<div>Loading...</div>}>
        <HomeContent />
      </Suspense>
    </main>
  );
}
