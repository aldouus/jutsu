"use client";

import { useMemo } from "react";
import { FileTree } from "@/components/repo/file-tree";
import { ScrollArea } from "@/components/ui/scroll-area";
import { Tabs, TabsList, TabsPanel, TabsTab } from "@/components/ui/tabs";
import type { Change, ChangedFile, FileStatus } from "@/lib/types/change";
import { AuthorInfo } from "./author-info";
import { ChangeDescription } from "./change-description";
import { IdDisplay } from "./id-display";

interface ChangeSidebarProps {
  change: Change;
  files: Pick<ChangedFile, "path" | "status">[];
  owner: string;
  repo: string;
  selectedFile?: string;
  onSelectFile: (path: string) => void;
}

export function ChangeSidebar({
  change,
  files,
  owner,
  repo,
  selectedFile,
  onSelectFile,
}: ChangeSidebarProps) {
  const treeFiles = useMemo(
    () =>
      files.map((f) => ({
        id: f.path,
        path: f.path,
      })),
    [files],
  );

  const fileStatuses = useMemo(
    () => new Map<string, FileStatus>(files.map((f) => [f.path, f.status])),
    [files],
  );

  return (
    <Tabs defaultValue="change" className="flex h-full flex-col">
      <TabsList variant="underline" className="shrink-0 px-3">
        <TabsTab value="change" className="px-2 text-xs">
          Change
          <code className="ml-1 font-mono text-muted-foreground text-xs">
            {change.changeId.slice(0, 8)}
          </code>
        </TabsTab>
        <TabsTab value="revisions" className="px-2 text-xs">
          Revisions
        </TabsTab>
      </TabsList>

      <TabsPanel
        value="change"
        className="flex min-h-0 flex-1 flex-col overflow-hidden"
      >
        <div className="shrink-0 border-b">
          <AuthorInfo authors={change.authors} timestamp={change.timestamp} />
          <ChangeDescription description={change.description} />
          <IdDisplay label="Commit ID" value={change.commitId} />
          <IdDisplay label="Change ID" value={change.changeId} />
        </div>
        <ScrollArea orientation="vertical" className="min-h-0 flex-1">
          <FileTree
            files={treeFiles}
            owner={owner}
            repo={repo}
            selectedPath={selectedFile}
            onFileSelect={(path) => onSelectFile(path)}
            fileStatuses={fileStatuses}
          />
        </ScrollArea>
      </TabsPanel>

      <TabsPanel value="revisions" className="min-h-0 flex-1 overflow-hidden">
        <ScrollArea orientation="vertical" className="min-h-0 flex-1">
          <div className="p-3 text-muted-foreground text-sm">
            Revision history will be displayed here.
          </div>
        </ScrollArea>
      </TabsPanel>
    </Tabs>
  );
}
