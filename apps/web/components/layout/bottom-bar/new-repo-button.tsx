"use client";

import { PlusIcon } from "lucide-react";
import { useCreateRepoPanel } from "@/components/profile";
import { Button } from "@/components/ui/button";

export function NewRepoButton() {
  const { open } = useCreateRepoPanel();

  return (
    <Button key="new-repo" size="sm" onClick={open}>
      <PlusIcon className="size-4" />
      <span>New repository</span>
    </Button>
  );
}
