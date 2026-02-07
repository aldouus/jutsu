"use server";

import { Effect } from "effect";
import { revalidatePath } from "next/cache";
import { createIssue, deleteIssue, updateIssue } from "@/lib/dal/repos/issue";

interface ActionResult {
  success: boolean;
  error?: string;
  issueId?: string;
}

export async function createIssueAction(
  repositoryId: string,
  ownerUsername: string,
  repoName: string,
  data: { title: string },
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    createIssue({
      repository_id: repositoryId,
      title: data.title,
      status: "open",
    }),
  );

  if (result._tag === "Success") {
    revalidatePath(`/${ownerUsername}/${repoName}/issues`);
    return { success: true, issueId: result.value?.id };
  }

  return { success: false, error: "Failed to create issue" };
}

export async function updateIssueAction(
  issueId: string,
  ownerUsername: string,
  repoName: string,
  data: { title?: string; status?: string },
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(updateIssue(issueId, data));

  if (result._tag === "Success") {
    revalidatePath(`/${ownerUsername}/${repoName}/issues`);
    return { success: true };
  }

  return { success: false, error: "Failed to update issue" };
}

export async function closeIssueAction(
  issueId: string,
  ownerUsername: string,
  repoName: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    updateIssue(issueId, {
      status: "closed",
      closed_at: new Date().toISOString(),
    }),
  );

  if (result._tag === "Success") {
    revalidatePath(`/${ownerUsername}/${repoName}/issues`);
    return { success: true };
  }

  return { success: false, error: "Failed to close issue" };
}

export async function reopenIssueAction(
  issueId: string,
  ownerUsername: string,
  repoName: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    updateIssue(issueId, { status: "open" }),
  );

  if (result._tag === "Success") {
    revalidatePath(`/${ownerUsername}/${repoName}/issues`);
    return { success: true };
  }

  return { success: false, error: "Failed to reopen issue" };
}

export async function deleteIssueAction(
  issueId: string,
  ownerUsername: string,
  repoName: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(deleteIssue(issueId));

  if (result._tag === "Success") {
    revalidatePath(`/${ownerUsername}/${repoName}/issues`);
    return { success: true };
  }

  return { success: false, error: "Failed to delete issue" };
}
