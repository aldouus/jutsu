import { DiffsProvider } from "@/components/diffs/diffs-provider";

export default function AppLayout({ children }: { children: React.ReactNode }) {
  return (
    <DiffsProvider>
      <div className="grid min-h-screen content-center">{children}</div>
    </DiffsProvider>
  );
}
