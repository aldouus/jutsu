"use client";

import { PanelLeftIcon } from "lucide-react";
import type { ReactNode } from "react";
import { useState } from "react";
import { Button } from "@/components/ui/button";
import {
  Drawer,
  DrawerContent,
  DrawerHeader,
  DrawerTitle,
} from "@/components/ui/drawer";
import { useIsMobile } from "@/hooks/use-mobile";

interface FilesLayoutProps {
  sidebar: ReactNode;
  children: ReactNode;
}

export function FilesLayout({ sidebar, children }: FilesLayoutProps) {
  const isMobile = useIsMobile();
  const [drawerOpen, setDrawerOpen] = useState(false);

  if (!isMobile) {
    return (
      <div className="flex min-h-0 flex-1">
        <aside className="w-64 shrink-0 overflow-auto border-r bg-muted/20">
          {sidebar}
        </aside>
        <main className="min-w-0 flex-1 overflow-auto">{children}</main>
      </div>
    );
  }

  return (
    <div className="flex min-h-0 flex-1 flex-col">
      <div className="flex items-center border-b px-3 py-2">
        <Button variant="ghost" size="sm" onClick={() => setDrawerOpen(true)}>
          <PanelLeftIcon className="size-4" />
          Files
        </Button>
      </div>
      <Drawer direction="left" open={drawerOpen} onOpenChange={setDrawerOpen}>
        <DrawerContent showHandle={false}>
          <DrawerHeader>
            <DrawerTitle>Files</DrawerTitle>
          </DrawerHeader>
          <div className="flex-1 overflow-auto">{sidebar}</div>
        </DrawerContent>
      </Drawer>
      <main className="min-w-0 flex-1 overflow-auto">{children}</main>
    </div>
  );
}
