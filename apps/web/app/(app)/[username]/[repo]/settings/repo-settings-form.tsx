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
import {
  Card,
  CardContent,
  CardDescription,
  CardFooter,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Field, FieldDescription, FieldLabel } from "@/components/ui/field";
import { Input } from "@/components/ui/input";
import {
  Select,
  SelectItem,
  SelectPopup,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { Separator } from "@/components/ui/separator";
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
    <div className="flex flex-col gap-6">
      <Card>
        <CardHeader>
          <CardTitle>General</CardTitle>
          <CardDescription>
            Update your repository name, description, and visibility settings.
          </CardDescription>
        </CardHeader>
        <form onSubmit={handleSubmit}>
          <CardContent className="flex flex-col gap-6">
            <Field>
              <FieldLabel>Repository name</FieldLabel>
              <Input
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder="my-repository"
                required
              />
              <FieldDescription>
                Changing the name will update the repository URL.
              </FieldDescription>
            </Field>

            <Field>
              <FieldLabel>Description</FieldLabel>
              <Textarea
                value={description}
                onChange={(e) => setDescription(e.target.value)}
                placeholder="A short description of your repository"
              />
              <FieldDescription>
                A brief description of what this repository contains.
              </FieldDescription>
            </Field>

            <Field>
              <FieldLabel>Visibility</FieldLabel>
              <Select value={visibility} onValueChange={setVisibility}>
                <SelectTrigger>
                  <SelectValue />
                </SelectTrigger>
                <SelectPopup>
                  <SelectItem value="public">Public</SelectItem>
                  <SelectItem value="private">Private</SelectItem>
                </SelectPopup>
              </Select>
              <FieldDescription>
                Public repositories are visible to everyone. Private
                repositories are only visible to you and collaborators.
              </FieldDescription>
            </Field>

            {error && (
              <p className="text-destructive-foreground text-sm">{error}</p>
            )}
          </CardContent>
          <CardFooter>
            <Button type="submit" disabled={isPending || !hasChanges}>
              {isPending ? "Saving..." : "Save changes"}
            </Button>
          </CardFooter>
        </form>
      </Card>

      <Separator />

      <Card className="border-destructive/50">
        <CardHeader>
          <CardTitle className="text-destructive-foreground">
            Danger Zone
          </CardTitle>
          <CardDescription>
            Irreversible and destructive actions.
          </CardDescription>
        </CardHeader>
        <CardContent className="flex flex-col gap-4">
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
                Delete repository
              </AlertDialogTrigger>
              <AlertDialogContent>
                <AlertDialogHeader>
                  <AlertDialogTitle>Delete repository</AlertDialogTitle>
                  <AlertDialogDescription>
                    This action cannot be undone. This will permanently delete
                    the{" "}
                    <strong>
                      {ownerUsername}/{repository.name}
                    </strong>{" "}
                    repository, including all commits, issues, and pull
                    requests.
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
        </CardContent>
      </Card>
    </div>
  );
}
