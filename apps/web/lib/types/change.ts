export type FileStatus = "added" | "modified" | "deleted";

export interface ChangeAuthor {
  id?: string;
  username?: string;
  name?: string;
  email: string;
  avatarUrl?: string;
}

export interface ChangedFile {
  path: string;
  status: FileStatus;
  additions?: number;
  deletions?: number;
}

export interface Change {
  changeId: string;
  commitId: string;
  description: string;
  authors: ChangeAuthor[];
  timestamp: string;
  files: ChangedFile[];
}

export interface Bookmark {
  id: string;
  name: string;
  headCommitId?: string;
  commitCount?: number;
}

export type ConventionalCommitType =
  | "feat"
  | "fix"
  | "deps"
  | "refactor"
  | "chore"
  | "docs"
  | "test"
  | "style"
  | "perf"
  | "ci"
  | "build"
  | "revert";

export function parseConventionalCommit(description: string): {
  type: ConventionalCommitType | null;
  scope: string | null;
  message: string;
} {
  const match = description.match(
    /^(feat|fix|deps|refactor|chore|docs|test|style|perf|ci|build|revert)(?:\(([^)]+)\))?:\s*(.+)/i,
  );

  const typeMatch = match?.[1];
  const messageMatch = match?.[3];

  if (!match || !typeMatch || !messageMatch) {
    return { type: null, scope: null, message: description };
  }

  return {
    type: typeMatch.toLowerCase() as ConventionalCommitType,
    scope: match[2] ?? null,
    message: messageMatch,
  };
}

export function getConventionalCommitColor(
  type: ConventionalCommitType,
): "success" | "warning" | "error" | "info" | "secondary" {
  switch (type) {
    case "feat":
      return "success";
    case "fix":
      return "error";
    case "deps":
    case "refactor":
    case "chore":
      return "secondary";
    case "docs":
    case "test":
    case "style":
      return "info";
    case "perf":
    case "ci":
    case "build":
      return "warning";
    case "revert":
      return "error";
    default:
      return "secondary";
  }
}
