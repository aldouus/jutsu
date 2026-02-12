"use client";

import { PlusIcon } from "lucide-react";
import { useRouter } from "next/navigation";
import { useEffect, useRef, useState, useTransition } from "react";
import { createRepoAction } from "@/app/(app)/[username]/actions";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { Field, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { toastManager } from "@/components/ui/toast";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";

interface CreateRepoPanelProps {
  onClose: () => void;
}

export function CreateRepoPanel({ onClose }: CreateRepoPanelProps) {
  const router = useRouter();
  const nameInputRef = useRef<HTMLInputElement>(null);
  const [isPending, startTransition] = useTransition();

  const [name, setName] = useState("");
  const [description, setDescription] = useState("");
  const [visibility, setVisibility] = useState<"public" | "private">("public");

  useEffect(() => {
    nameInputRef.current?.focus();
  }, []);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();

    if (!name.trim()) {
      toastManager.add({ title: "Repository name is required", type: "error" });
      return;
    }

    startTransition(async () => {
      const result = await createRepoAction({
        name: name.trim(),
        description: description.trim() || undefined,
        visibility,
      });

      if (result.success && result.repoUrl) {
        onClose();
        router.push(result.repoUrl);
      } else {
        toastManager.add({
          title: result.error ?? "Failed to create repository",
          type: "error",
        });
      }
    });
  };

  return (
    <form onSubmit={handleSubmit} className="flex flex-col gap-3 p-3">
      <div className="flex items-center gap-3">
        <Field className="flex-1">
          <FieldLabel className="sr-only">Repository name</FieldLabel>
          <Input
            ref={nameInputRef}
            type="text"
            placeholder="Repository name"
            value={name}
            onChange={(e) => setName(e.target.value)}
            disabled={isPending}
          />
        </Field>

        <Field className="flex-1">
          <FieldLabel className="sr-only">Description</FieldLabel>
          <Input
            type="text"
            placeholder="Description (optional)"
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            disabled={isPending}
          />
        </Field>

        <Field className="w-32">
          <FieldLabel className="sr-only">Visibility</FieldLabel>
          <Select
            value={visibility}
            onValueChange={(v) => setVisibility(v as "public" | "private")}
            disabled={isPending}
          >
            <SelectTrigger>
              <SelectValue />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value="public">Public</SelectItem>
              <SelectItem value="private">Private</SelectItem>
            </SelectContent>
          </Select>
        </Field>
      </div>

      <Toolbar className="justify-end">
        <ToolbarGroup>
          <ToolbarButton
            render={
              <Button
                variant="ghost"
                size="sm"
                type="button"
                onClick={onClose}
                disabled={isPending}
              >
                Cancel
              </Button>
            }
          />
          <ToolbarButton
            render={
              <Button size="sm" type="submit" disabled={isPending}>
                <PlusIcon className="size-4" />
                {isPending ? "Creating..." : "Create repository"}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </form>
  );
}

export function useCreateRepoPanel() {
  const { setPanelContent } = useBottomBar();
  const [isOpen, setIsOpen] = useState(false);

  const open = () => setIsOpen(true);
  const close = () => setIsOpen(false);

  useEffect(() => {
    if (isOpen) {
      setPanelContent(<CreateRepoPanel onClose={close} />);
    } else {
      setPanelContent(null);
    }

    return () => {
      setPanelContent(null);
    };
  }, [isOpen, setPanelContent, close]);

  useEffect(() => {
    const handler = () => open();
    window.addEventListener("openCreateRepoPanel", handler);
    return () => window.removeEventListener("openCreateRepoPanel", handler);
  }, [open]);

  return { isOpen, open, close };
}
