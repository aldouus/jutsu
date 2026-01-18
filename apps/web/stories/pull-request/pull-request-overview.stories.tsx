import type { Meta, StoryObj } from "@storybook/nextjs";
import { useCallback, useMemo, useState } from "react";
import {
  BottomBar,
  BottomBarProvider,
  useBottomBarLayout,
} from "@/components/layout";
import {
  AuthButtons,
  HomeButton,
  RepoButtons,
} from "@/components/layout/bottom-bar/items";
import { PullRequestOverview } from "@/components/pull-request/pull-request-overview";
import type {
  CreatePullRequestCommentInput,
  DeletePullRequestCommentInput,
  PullRequest,
  PullRequestComment,
  PullRequestCommit,
  ReviewComment,
  UpdatePullRequestCommentInput,
} from "@/lib/types/pull-request";

const DUMMY_OWNER = {
  username: "acme",
  avatarUrl: undefined,
};

const DUMMY_REPO = "widget-api";

const DUMMY_AUTHOR = {
  id: "user-456",
  username: "developer",
  avatarUrl: undefined,
};

const DUMMY_USER = {
  id: "user-456",
  username: "developer",
  avatarUrl: undefined,
};

const DUMMY_OTHER_USER = {
  id: "user-789",
  username: "reviewer",
  avatarUrl: undefined,
};

const DUMMY_PULL_REQUEST: PullRequest = {
  id: "pr-123",
  title: "Add user authentication with JWT tokens",
  description: `## Summary

This PR implements JWT-based authentication for the API.

### Changes

- Added JWT token generation and validation
- Implemented authentication middleware
- Added login and logout endpoints

### Testing

All new endpoints have been tested manually and with the existing test suite.

\`\`\`typescript
const token = generateToken({ userId: "123", username: "test" });
const decoded = verifyToken(token);
\`\`\`

### Related Issues

Closes #42`,
  status: "open",
  authorId: "user-456",
  repositoryId: "repo-789",
  sourceBookmarkId: "bookmark-feature",
  targetBookmarkId: "bookmark-main",
  sourceBookmarkName: "feature/auth",
  targetBookmarkName: "main",
  insertedAt: "2026-01-15T10:30:00Z",
  updatedAt: "2026-01-17T14:22:00Z",
};

const DUMMY_COMMITS: PullRequestCommit[] = [
  {
    sha: "abc123def456789",
    message: "Add JWT token generation and validation",
    authorName: "Developer",
    authorEmail: "dev@example.com",
    authoredAt: "2026-01-15T10:30:00Z",
  },
  {
    sha: "def456abc789012",
    message: "Add authentication middleware",
    authorName: "Developer",
    authorEmail: "dev@example.com",
    authoredAt: "2026-01-16T09:15:00Z",
  },
  {
    sha: "ghi789def012345",
    message: "Add login and logout endpoints",
    authorName: "Developer",
    authorEmail: "dev@example.com",
    authoredAt: "2026-01-17T14:22:00Z",
  },
];

const DUMMY_COMMENTS: PullRequestComment[] = [
  {
    id: "comment-1",
    pullRequestId: "pr-123",
    authorId: "user-789",
    body: "Looks good overall! I have a few minor suggestions on the diff.",
    insertedAt: "2026-01-16T15:00:00Z",
    updatedAt: "2026-01-16T15:00:00Z",
    author: DUMMY_OTHER_USER,
  },
  {
    id: "comment-2",
    pullRequestId: "pr-123",
    authorId: "user-456",
    body: "Thanks for the review! I've addressed all the comments.",
    insertedAt: "2026-01-17T10:00:00Z",
    updatedAt: "2026-01-17T10:00:00Z",
    author: DUMMY_USER,
  },
];

const DUMMY_REVIEW_COMMENTS: ReviewComment[] = [
  {
    id: "review-comment-1",
    pullRequestId: "pr-123",
    authorId: "user-789",
    filePath: "src/auth/jwt.ts",
    startLine: 12,
    endLine: 14,
    side: "additions",
    body: `Should we add token expiry validation here?

For example:
\`\`\`typescript
if (isTokenExpired(token)) {
  throw new Error("Token has expired");
}
\`\`\``,
    insertedAt: "2026-01-16T11:00:00Z",
    updatedAt: "2026-01-16T11:00:00Z",
    author: DUMMY_OTHER_USER,
  },
];

interface PullRequestOverviewPreviewProps {
  pullRequest: PullRequest;
}

function PullRequestOverviewPreview({
  pullRequest,
}: PullRequestOverviewPreviewProps) {
  const [comments, setComments] =
    useState<PullRequestComment[]>(DUMMY_COMMENTS);

  const repoPath = `${DUMMY_OWNER.username}/${DUMMY_REPO}`;

  const bottomBarLeft = useMemo(
    () => (
      <>
        <HomeButton />
        <RepoButtons repoPath={repoPath} />
      </>
    ),
    [repoPath],
  );

  const bottomBarRight = useMemo(() => <AuthButtons user={DUMMY_USER} />, []);

  useBottomBarLayout({
    left: bottomBarLeft,
    right: bottomBarRight,
  });

  const handleAddComment = useCallback((comment: PullRequestComment) => {
    setComments((prev) => [...prev, comment]);
  }, []);

  const handleUpdateComment = useCallback((comment: PullRequestComment) => {
    setComments((prev) => prev.map((c) => (c.id === comment.id ? comment : c)));
  }, []);

  const handleDeleteComment = useCallback((commentId: string) => {
    setComments((prev) => prev.filter((c) => c.id !== commentId));
  }, []);

  const handleSubmitComment = useCallback(
    async (
      input: CreatePullRequestCommentInput,
    ): Promise<{
      success: boolean;
      comment?: PullRequestComment;
      error?: string;
    }> => {
      const newComment: PullRequestComment = {
        id: `comment-${Date.now()}`,
        pullRequestId: pullRequest.id,
        authorId: DUMMY_USER.id,
        body: input.body,
        insertedAt: new Date().toISOString(),
        updatedAt: new Date().toISOString(),
        author: DUMMY_USER,
      };
      return { success: true, comment: newComment };
    },
    [pullRequest.id],
  );

  const handleSubmitEditComment = useCallback(
    async (
      input: UpdatePullRequestCommentInput,
    ): Promise<{
      success: boolean;
      comment?: PullRequestComment;
      error?: string;
    }> => {
      const existingComment = comments.find((c) => c.id === input.comment_id);
      if (!existingComment) {
        return { success: false, error: "Comment not found" };
      }
      const updatedComment: PullRequestComment = {
        ...existingComment,
        body: input.body,
        updatedAt: new Date().toISOString(),
      };
      return { success: true, comment: updatedComment };
    },
    [comments],
  );

  const handleSubmitDeleteComment = useCallback(
    async (
      _input: DeletePullRequestCommentInput,
    ): Promise<{ success: boolean; error?: string }> => {
      return { success: true };
    },
    [],
  );

  return (
    <div className="h-screen">
      <PullRequestOverview
        owner={DUMMY_OWNER}
        repoName={DUMMY_REPO}
        pullRequest={pullRequest}
        author={DUMMY_AUTHOR}
        commits={DUMMY_COMMITS}
        comments={comments}
        reviewComments={DUMMY_REVIEW_COMMENTS}
        user={DUMMY_USER}
        onAddComment={handleAddComment}
        onUpdateComment={handleUpdateComment}
        onDeleteComment={handleDeleteComment}
        onSubmitComment={handleSubmitComment}
        onSubmitEditComment={handleSubmitEditComment}
        onSubmitDeleteComment={handleSubmitDeleteComment}
      />
    </div>
  );
}

const meta = {
  title: "PullRequest/PullRequestOverview",
  component: PullRequestOverviewPreview,
  parameters: {
    layout: "fullscreen",
  },
  decorators: [
    (Story) => (
      <BottomBarProvider>
        <BottomBar />
        <Story />
      </BottomBarProvider>
    ),
  ],
} satisfies Meta<typeof PullRequestOverviewPreview>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Open: Story = {
  args: {
    pullRequest: DUMMY_PULL_REQUEST,
  },
};

export const NoDescription: Story = {
  args: {
    pullRequest: {
      ...DUMMY_PULL_REQUEST,
      description: undefined,
    },
  },
};

export const Merged: Story = {
  args: {
    pullRequest: {
      ...DUMMY_PULL_REQUEST,
      status: "merged",
      mergedAt: "2026-01-18T09:00:00Z",
      mergedBy: "user-456",
    },
  },
};

export const Closed: Story = {
  args: {
    pullRequest: {
      ...DUMMY_PULL_REQUEST,
      status: "closed",
      closedAt: "2026-01-18T09:00:00Z",
    },
  },
};
