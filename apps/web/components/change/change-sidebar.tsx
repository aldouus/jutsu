"use client";

import { ScrollArea } from "@/components/ui/scroll-area";
import { Tabs, TabsList, TabsPanel, TabsTab } from "@/components/ui/tabs";
import type { Change } from "@/lib/types/change";
import { AuthorInfo } from "./author-info";
import { ChangeDescription } from "./change-description";
import { FileList } from "./file-list";
import { IdDisplay } from "./id-display";
import { RepositoryHeader } from "./repository-header";

interface ChangeSidebarProps {
  owner: {
    username: string;
    avatarUrl?: string;
  };
  repoName: string;
  change: Change;
  selectedFile?: string;
  onSelectFile: (path: string) => void;
}

export function ChangeSidebar({
  owner,
  repoName,
  change,
  selectedFile,
  onSelectFile,
}: ChangeSidebarProps) {
  return (
    <div className="flex h-full w-52 flex-col border-r bg-background">
      <RepositoryHeader owner={owner} repoName={repoName} />

      <Tabs defaultValue="change" className="flex flex-1 flex-col">
        <TabsList variant="underline" className="shrink-0 px-3">
          <TabsTab value="change" className="px-2 text-xs">
            Change
            <code className="ml-1 font-mono text-[10px] text-muted-foreground">
              {change.changeId.slice(0, 8)}
            </code>
          </TabsTab>
          <TabsTab value="revisions" className="px-2 text-xs">
            Revisions
          </TabsTab>
        </TabsList>

        <TabsPanel
          value="change"
          className="flex flex-1 flex-col overflow-hidden"
        >
          <ScrollArea orientation="vertical" className="flex-1">
            <AuthorInfo authors={change.authors} timestamp={change.timestamp} />
            <ChangeDescription description={change.description} />
            <IdDisplay label="Commit ID" value={change.commitId} />
            <IdDisplay label="Change ID" value={change.changeId} />
            <FileList
              files={change.files}
              selectedFile={selectedFile}
              onSelectFile={onSelectFile}
            />
          </ScrollArea>
        </TabsPanel>

        <TabsPanel value="revisions" className="flex-1 overflow-hidden">
          <ScrollArea orientation="vertical" className="h-full">
            <div className="p-3 text-muted-foreground text-sm">
              Revision history will be displayed here.
            </div>
          </ScrollArea>
        </TabsPanel>
      </Tabs>
    </div>
  );
}
