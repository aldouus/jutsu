import type { Metadata } from "next";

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

export default function ActionsSettingsPage() {
  return (
    <div className="flex h-64 items-center justify-center">
      <p className="text-muted-foreground text-sm">Coming soon</p>
    </div>
  );
}
