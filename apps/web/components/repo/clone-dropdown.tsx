"use client";

import { ChevronDownIcon } from "lucide-react";
import { Button } from "@/components/ui/button";
import { CopyButton } from "@/components/ui/copy-button";
import { Input } from "@/components/ui/input";
import {
  Popover,
  PopoverContent,
  PopoverTrigger,
} from "@/components/ui/popover";
import { ScrollArea } from "../ui/scroll-area";

interface CloneDropdownProps {
  cloneUrl: string;
}

export function CloneDropdown({ cloneUrl }: CloneDropdownProps) {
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
          <div className="space-y-1.5">
            <p className="-mb-1 font-medium text-md">Clone with HTTPS</p>
            <p className="text-muted-foreground text-sm">
              Use jj or git to clone this repository.
            </p>
          </div>
          <div className="flex gap-2">
            <Input
              readOnly
              value={cloneUrl}
              className="h-7 max-w-[56ch] font-mono text-xs"
            />
            <CopyButton value={cloneUrl} />
          </div>
          <code className="block max-w-[56ch] rounded bg-muted p-2 font-mono text-xs">
            <ScrollArea className="max-w-[56ch]">
              jj git clone {cloneUrl}
            </ScrollArea>
          </code>
        </div>
      </PopoverContent>
    </Popover>
  );
}
