"use server";

import { Effect } from "effect";
import { revalidatePath, revalidateTag } from "next/cache";
import { redirect } from "next/navigation";
import { deleteRepository, updateRepository } from "@/lib/dal/repos/repository";

interface UpdateRepoData {
  name?: string;
  description?: string;
  visibility?: "public" | "private";
}

interface ActionResult {
  success: boolean;
  error?: string;
  newUrl?: string;
}

export async function updateRepositoryAction(
  repoId: string,
  ownerUsername: string,
  currentName: string,
  data: UpdateRepoData,
): Promise<ActionResult> {
  const body: UpdateRepoData & { url?: string } = { ...data };

  if (data.name && data.name !== currentName) {
    body.url = `${ownerUsername}/${data.name}`;
  }

  const result = await Effect.runPromiseExit(updateRepository(repoId, body));

  if (result._tag === "Success") {
    const newRepoName = data.name || currentName;
    revalidatePath(`/${ownerUsername}/${newRepoName}`);
    revalidatePath(`/${ownerUsername}/${newRepoName}/settings`);
    revalidateTag(`repo-${ownerUsername}-${newRepoName}`, "minutes");
    if (currentName !== newRepoName) {
      revalidateTag(`repo-${ownerUsername}-${currentName}`, "minutes");
    }
    revalidateTag("repositories", "minutes");
    revalidateTag("api-cache", "default");

    if (data.name && data.name !== currentName) {
      return {
        success: true,
        newUrl: `/${ownerUsername}/${newRepoName}/settings`,
      };
    }

    return { success: true };
  }

  return { success: false, error: "Failed to update repository" };
}

export async function deleteRepositoryAction(
  repoId: string,
  ownerUsername: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(deleteRepository(repoId));

  if (result._tag === "Success") {
    revalidateTag("api-cache", "default");
    redirect(`/${ownerUsername}`);
  }

  return { success: false, error: "Failed to delete repository" };
}
