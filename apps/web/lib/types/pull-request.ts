import type { FileStatus } from "./change";

export type PullRequestStatus = "open" | "closed" | "merged";

export interface PullRequest {
  id: string;
  number?: number;
  title: string;
  description?: string;
  status: PullRequestStatus;
  authorId: string;
  repositoryId: string;
  sourceBookmarkId: string;
  targetBookmarkId: string;
  sourceBookmarkName?: string;
  targetBookmarkName?: string;
  mergedAt?: string;
  mergedBy?: string;
  closedAt?: string;
  insertedAt: string;
  updatedAt: string;
}

export interface PullRequestCommit {
  sha: string;
  message: string;
  authorName: string;
  authorEmail: string;
  authoredAt: string;
}

export interface PullRequestFile {
  path: string;
  status: FileStatus;
}

export interface PullRequestFileDiff {
  path: string;
  oldContent: string;
  newContent: string;
}

export interface ReviewComment {
  id: string;
  pullRequestId: string;
  authorId: string;
  filePath: string;
  startLine: number;
  endLine: number;
  side: "additions" | "deletions";
  body: string;
  insertedAt: string;
  updatedAt: string;
  author?: {
    id: string;
    username: string;
    avatarUrl?: string;
  };
  reactions?: Reaction[];
  viewerPermissions?: {
    canEdit: boolean;
    canDelete: boolean;
  };
}

export interface Reaction {
  id: string;
  emoji: string;
  userId: string;
  user?: {
    id: string;
    username: string;
  };
}

export interface CreateReviewCommentInput {
  pull_request_id: string;
  file_path: string;
  start_line: number;
  end_line: number;
  side: "additions" | "deletions";
  body: string;
}

export interface UpdateReviewCommentInput {
  comment_id: string;
  body: string;
}

export interface DeleteReviewCommentInput {
  comment_id: string;
}

export interface PullRequestComment {
  id: string;
  pullRequestId: string;
  authorId: string;
  body: string;
  insertedAt: string;
  updatedAt: string;
  author?: {
    id: string;
    username: string;
    avatarUrl?: string;
  };
}

export interface CreatePullRequestCommentInput {
  pull_request_id: string;
  body: string;
}

export interface UpdatePullRequestCommentInput {
  comment_id: string;
  body: string;
}

export interface DeletePullRequestCommentInput {
  comment_id: string;
}
