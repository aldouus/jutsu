"use client";

import {
  Sidebar,
  SidebarContent,
  SidebarHeader,
  SidebarRail,
} from "@/components/ui/sidebar";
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
    <Sidebar collapsible="offcanvas" className="border-r">
      <SidebarHeader className="border-b p-0">
        <RepositoryHeader owner={owner} repoName={repoName} />
      </SidebarHeader>

      <SidebarContent className="overflow-hidden">
        <Tabs defaultValue="change" className="flex h-full flex-col">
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
            className="flex flex-1 flex-col overflow-y-auto"
          >
            <AuthorInfo authors={change.authors} timestamp={change.timestamp} />
            <ChangeDescription description={change.description} />
            <IdDisplay label="Commit ID" value={change.commitId} />
            <IdDisplay label="Change ID" value={change.changeId} />
            <FileList
              files={change.files}
              selectedFile={selectedFile}
              onSelectFile={onSelectFile}
            />
          </TabsPanel>

          <TabsPanel value="revisions" className="flex-1 overflow-y-auto">
            <div className="p-3 text-muted-foreground text-sm">
              Revision history will be displayed here.
            </div>
          </TabsPanel>
        </Tabs>
      </SidebarContent>
      <SidebarRail />
    </Sidebar>
  );
}
