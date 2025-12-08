import { getHealthCheck } from "@/lib/dal/system/health";

export default async function Home() {
  const data = await getHealthCheck();

  return (
    <main className="flex min-h-screen w-full items-center justify-center">
      <h1>{data.message}</h1>
    </main>
  );
}
