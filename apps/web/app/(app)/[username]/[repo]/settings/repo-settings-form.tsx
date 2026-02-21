"use client";

import { useRouter } from "next/navigation";
import { useState, useTransition } from "react";
import {
  AlertDialog,
  AlertDialogClose,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
  AlertDialogTrigger,
} from "@/components/ui/alert-dialog";
import { Button } from "@/components/ui/button";
import { Field, FieldDescription, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import {
  Select,
  SelectItem,
  SelectPopup,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { Textarea } from "@/components/ui/textarea";
import { deleteRepositoryAction, updateRepositoryAction } from "./actions";

interface Repository {
  id?: string;
  name?: string;
  description?: string;
  visibility?: "public" | "private";
  url?: string;
}

interface RepoSettingsFormProps {
  repository: Repository;
  ownerUsername: string;
}

export function RepoSettingsForm({
  repository,
  ownerUsername,
}: RepoSettingsFormProps) {
  const router = useRouter();
  const [isPending, startTransition] = useTransition();
  const [isDeleting, startDeleteTransition] = useTransition();

  const [name, setName] = useState(repository.name ?? "");
  const [description, setDescription] = useState(repository.description ?? "");
  const [visibility, setVisibility] = useState<"public" | "private">(
    repository.visibility ?? "public",
  );
  const [error, setError] = useState<string | null>(null);
  const [confirmName, setConfirmName] = useState("");

  const hasChanges =
    name !== (repository.name ?? "") ||
    description !== (repository.description ?? "") ||
    visibility !== (repository.visibility ?? "public");

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    const repoId = repository.id;
    if (!repoId) return;

    startTransition(async () => {
      const result = await updateRepositoryAction(
        repoId,
        ownerUsername,
        repository.name ?? "",
        {
          name: name !== repository.name ? name : undefined,
          description:
            description !== repository.description ? description : undefined,
          visibility:
            visibility !== repository.visibility ? visibility : undefined,
        },
      );

      if (!result.success) {
        setError(result.error ?? "Failed to update repository");
      } else if (result.newUrl) {
        router.push(result.newUrl);
      }
    });
  };

  const handleDelete = () => {
    const repoId = repository.id;
    if (!repoId) return;

    startDeleteTransition(async () => {
      const result = await deleteRepositoryAction(repoId, ownerUsername);
      if (!result.success) {
        setError(result.error ?? "Failed to delete repository");
      }
    });
  };

  const canDelete = confirmName === `${ownerUsername}/${repository.name}`;

  return (
    <div className="space-y-10">
      <form onSubmit={handleSubmit} className="space-y-10">
        <section>
          <h2 className="mb-4 font-medium text-lg">Repository Name</h2>
          <Field>
            <FieldLabel>Name</FieldLabel>
            <Input
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="my-repository"
              required
              disabled={isPending}
            />
            <FieldDescription>
              Changing the name will update the repository URL.
            </FieldDescription>
          </Field>
        </section>

        <hr className="border-border" />

        <section>
          <h2 className="mb-4 font-medium text-lg">Description</h2>
          <Field>
            <FieldLabel>About</FieldLabel>
            <Textarea
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="A short description of your repository"
              disabled={isPending}
            />
            <FieldDescription>
              A brief description of what this repository contains.
            </FieldDescription>
          </Field>
        </section>

        <hr className="border-border" />

        <section>
          <h2 className="mb-4 font-medium text-lg">Visibility</h2>
          <Field className="max-w-48">
            <FieldLabel>Who can see this repository</FieldLabel>
            <Select value={visibility} onValueChange={setVisibility}>
              <SelectTrigger disabled={isPending}>
                <SelectValue />
              </SelectTrigger>
              <SelectPopup>
                <SelectItem value="public">Public</SelectItem>
                <SelectItem value="private">Private</SelectItem>
              </SelectPopup>
            </Select>
            <FieldDescription>
              Public repositories are visible to everyone. Private repositories
              are only visible to you and collaborators.
            </FieldDescription>
          </Field>
        </section>

        {error && (
          <p className="text-destructive-foreground text-sm">{error}</p>
        )}

        <Button type="submit" disabled={isPending || !hasChanges}>
          {isPending ? "Saving..." : "Save Changes"}
        </Button>
      </form>

      <hr className="border-border" />

      <section>
        <h2 className="mb-4 font-medium text-lg text-destructive-foreground">
          Danger Zone
        </h2>
        <p className="mb-4 text-muted-foreground text-sm">
          Irreversible and destructive actions.
        </p>
        <div className="flex items-center justify-between gap-4">
          <div>
            <p className="font-medium text-sm">Delete this repository</p>
            <p className="text-muted-foreground text-sm">
              Once deleted, a repository cannot be recovered.
            </p>
          </div>
          <AlertDialog>
            <AlertDialogTrigger
              render={<Button variant="destructive-outline" />}
            >
              Delete
            </AlertDialogTrigger>
            <AlertDialogContent>
              <AlertDialogHeader>
                <AlertDialogTitle>Delete repository</AlertDialogTitle>
                <AlertDialogDescription>
                  This action cannot be undone. This will permanently delete the{" "}
                  <strong>
                    {ownerUsername}/{repository.name}
                  </strong>{" "}
                  repository, including all commits, issues, and pull requests.
                </AlertDialogDescription>
              </AlertDialogHeader>
              <Field>
                <FieldLabel>
                  Type{" "}
                  <span className="font-mono font-semibold">
                    {ownerUsername}/{repository.name}
                  </span>{" "}
                  to confirm
                </FieldLabel>
                <Input
                  value={confirmName}
                  onChange={(e) => setConfirmName(e.target.value)}
                  placeholder={`${ownerUsername}/${repository.name}`}
                />
              </Field>
              <AlertDialogFooter>
                <AlertDialogClose render={<Button variant="outline" />}>
                  Cancel
                </AlertDialogClose>
                <Button
                  variant="destructive"
                  onClick={handleDelete}
                  disabled={!canDelete || isDeleting}
                >
                  {isDeleting ? "Deleting..." : "Delete repository"}
                </Button>
              </AlertDialogFooter>
            </AlertDialogContent>
          </AlertDialog>
        </div>
      </section>
    </div>
  );
}
