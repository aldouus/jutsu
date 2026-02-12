"use client";

import { ChevronDownIcon } from "lucide-react";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import { CopyButton } from "@/components/ui/copy-button";
import { Input } from "@/components/ui/input";
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from "@/components/ui/popover";
import { Tabs, TabsList, TabsPanel, TabsTab } from "@/components/ui/tabs";

type CloneTab = "https" | "ssh";

interface CloneDropdownProps {
  cloneUrl: string;
  sshUrl: string;
}

export function CloneDropdown({ cloneUrl, sshUrl }: CloneDropdownProps) {
  const [activeTab, setActiveTab] = useState<CloneTab>("ssh");
  const url = activeTab === "https" ? cloneUrl : sshUrl;

  return (
    <Popover>
      <PopoverTrigger
        render={
          <Button variant="default" size="sm">
            Code
            <ChevronDownIcon className="size-4" />
          </Button>
        }
      />
      <PopoverContent align="end" className="rounded-2xl">
        <div className="space-y-3">
          <Tabs
            value={activeTab}
            onValueChange={(value) => setActiveTab(value as CloneTab)}
          >
            <TabsList>
              <TabsTab value="ssh">SSH</TabsTab>
              <TabsTab value="https">HTTPS</TabsTab>
            </TabsList>
            <TabsPanel value="ssh" />
            <TabsPanel value="https" />
          </Tabs>
          <div className="flex gap-2">
            <div className="relative min-w-0 flex-1">
              <Input
                readOnly
                value={url}
                className="h-7 w-full font-mono text-xs"
              />
              <span
                aria-hidden
                className="invisible block h-0 overflow-hidden whitespace-pre px-2 font-mono text-xs"
              >
                {cloneUrl.length > sshUrl.length ? cloneUrl : sshUrl}
              </span>
            </div>
            <CopyButton value={url} />
          </div>

          <p className="text-muted-foreground text-sm">
            {activeTab === "https"
              ? "Use jj or git to clone this repository."
              : "Use a password-protected SSH key."}
          </p>
        </div>
      </PopoverContent>
    </Popover>
  );
}
