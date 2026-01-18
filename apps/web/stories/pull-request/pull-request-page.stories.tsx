import type { Meta, StoryObj } from "@storybook/nextjs";
import { useCallback, useMemo, useState } from "react";
import {
  BottomBar,
  BottomBarProvider,
  useBottomBarLayout,
} from "@/components/layout";
import {
  AuthButtons,
  FileNavigation,
  HomeButton,
  RepoButtons,
} from "@/components/layout/bottom-bar/items";
import { PullRequestDiffViewer } from "@/components/pull-request/pull-request-diff-viewer";
import { PullRequestSidebarLayout } from "@/components/pull-request/pull-request-sidebar";
import type { ChangedFile } from "@/lib/types/change";
import type {
  CreateReviewCommentInput,
  DeleteReviewCommentInput,
  PullRequest,
  PullRequestCommit,
  ReviewComment,
  UpdateReviewCommentInput,
} from "@/lib/types/pull-request";

const DUMMY_OWNER = {
  username: "acme",
  avatarUrl: undefined,
};

const DUMMY_REPO = "widget-api";

const DUMMY_PULL_REQUEST: PullRequest = {
  id: "pr-123",
  title: "Add user authentication with JWT tokens",
  description: "This PR implements JWT-based authentication for the API.",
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

const DUMMY_USER = {
  id: "user-456",
  username: "developer",
  avatarUrl: undefined,
};

interface PullRequestChange {
  id: string;
  description: string;
  authorName: string;
  authorEmail: string;
  authoredAt: string;
  files: ChangedFile[];
}

const DUMMY_CHANGES: PullRequestChange[] = [
  {
    id: "abc123def456789",
    description: "Add JWT token generation and validation",
    authorName: "Developer",
    authorEmail: "dev@example.com",
    authoredAt: "2026-01-15T10:30:00Z",
    files: [
      { path: "src/auth/jwt.ts", status: "added", additions: 45, deletions: 0 },
    ],
  },
  {
    id: "def456abc789012",
    description: "Add authentication middleware",
    authorName: "Developer",
    authorEmail: "dev@example.com",
    authoredAt: "2026-01-16T09:15:00Z",
    files: [
      {
        path: "src/auth/middleware.ts",
        status: "added",
        additions: 32,
        deletions: 0,
      },
    ],
  },
  {
    id: "ghi789def012345",
    description: "Add login and logout endpoints",
    authorName: "Developer",
    authorEmail: "dev@example.com",
    authoredAt: "2026-01-17T14:22:00Z",
    files: [
      {
        path: "src/routes/auth.ts",
        status: "added",
        additions: 68,
        deletions: 0,
      },
      {
        path: "src/config/index.ts",
        status: "modified",
        additions: 5,
        deletions: 2,
      },
      { path: "package.json", status: "modified", additions: 3, deletions: 1 },
    ],
  },
];

const DUMMY_COMMITS: PullRequestCommit[] = DUMMY_CHANGES.map((change) => ({
  sha: change.id,
  message: change.description,
  authorName: change.authorName,
  authorEmail: change.authorEmail,
  authoredAt: change.authoredAt,
}));

const DUMMY_COMMENTS: ReviewComment[] = [
  {
    id: "comment-1",
    pullRequestId: "pr-123",
    authorId: "user-456",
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
\`\`\`

Also consider using \`Effect.tryPromise\` instead of the sync version.`,
    insertedAt: "2026-01-16T11:00:00Z",
    updatedAt: "2026-01-16T11:00:00Z",
    author: DUMMY_USER,
  },
];

const DUMMY_FILES: ChangedFile[] = [
  { path: "src/auth/jwt.ts", status: "added", additions: 45, deletions: 0 },
  {
    path: "src/auth/middleware.ts",
    status: "added",
    additions: 32,
    deletions: 0,
  },
  { path: "src/routes/auth.ts", status: "added", additions: 68, deletions: 0 },
  {
    path: "src/config/index.ts",
    status: "modified",
    additions: 5,
    deletions: 2,
  },
  { path: "package.json", status: "modified", additions: 3, deletions: 1 },
];

const DUMMY_DIFF_CONTENTS: Record<
  string,
  { oldContent?: string; newContent?: string }
> = {
  "src/auth/jwt.ts": {
    oldContent: "",
    newContent: `import jwt from "jsonwebtoken";
import { Effect } from "effect";

const JWT_SECRET = process.env.JWT_SECRET!;
const TOKEN_EXPIRY = "7d";

export interface TokenPayload {
  userId: string;
  username: string;
  email: string;
}

export function generateToken(payload: TokenPayload): string {
  return jwt.sign(payload, JWT_SECRET, { expiresIn: TOKEN_EXPIRY });
}

export function verifyToken(token: string): Effect.Effect<TokenPayload, Error> {
  return Effect.try({
    try: () => jwt.verify(token, JWT_SECRET) as TokenPayload,
    catch: (error) => new Error(\`Invalid token: \${error}\`),
  });
}

export function decodeToken(token: string): TokenPayload | null {
  try {
    return jwt.decode(token) as TokenPayload;
  } catch {
    return null;
  }
}
`,
  },
  "src/auth/middleware.ts": {
    oldContent: "",
    newContent: `import { Effect } from "effect";
import { verifyToken } from "./jwt";

export interface AuthContext {
  userId: string;
  username: string;
}

export function requireAuth(request: Request): Effect.Effect<AuthContext, Error> {
  const authHeader = request.headers.get("Authorization");
  
  if (!authHeader?.startsWith("Bearer ")) {
    return Effect.fail(new Error("Missing or invalid authorization header"));
  }

  const token = authHeader.slice(7);
  
  return verifyToken(token).pipe(
    Effect.map((payload) => ({
      userId: payload.userId,
      username: payload.username,
    })),
  );
}
`,
  },
  "src/routes/auth.ts": {
    oldContent: "",
    newContent: `import { Hono } from "hono";
import { Effect } from "effect";
import { generateToken, verifyToken } from "../auth/jwt";
import { hashPassword, verifyPassword } from "../auth/password";
import { getUserByEmail, createUser } from "../db/users";

const auth = new Hono();

auth.post("/login", async (c) => {
  const { email, password } = await c.req.json();

  const result = await Effect.runPromise(
    getUserByEmail(email).pipe(
      Effect.flatMap((user) =>
        verifyPassword(password, user.passwordHash).pipe(
          Effect.map(() => user),
        ),
      ),
      Effect.map((user) => ({
        token: generateToken({
          userId: user.id,
          username: user.username,
          email: user.email,
        }),
        user: { id: user.id, username: user.username },
      })),
      Effect.catchAll((e) =>
        Effect.succeed({ error: e.message }),
      ),
    ),
  );

  if ("error" in result) {
    return c.json({ error: result.error }, 401);
  }

  return c.json(result);
});

auth.post("/logout", (c) => {
  return c.json({ success: true });
});

export default auth;
`,
  },
  "src/config/index.ts": {
    oldContent: `export const config = {
  port: process.env.PORT || 3000,
  nodeEnv: process.env.NODE_ENV || "development",
};
`,
    newContent: `export const config = {
  port: process.env.PORT || 3000,
  nodeEnv: process.env.NODE_ENV || "development",
  jwtSecret: process.env.JWT_SECRET!,
  jwtExpiry: process.env.JWT_EXPIRY || "7d",
};
`,
  },
  "package.json": {
    oldContent: `{
  "name": "widget-api",
  "version": "1.0.0",
  "dependencies": {
    "hono": "^4.0.0",
    "effect": "^3.0.0"
  }
}`,
    newContent: `{
  "name": "widget-api",
  "version": "1.0.0",
  "dependencies": {
    "hono": "^4.0.0",
    "effect": "^3.0.0",
    "jsonwebtoken": "^9.0.0"
  }
}`,
  },
};

interface PullRequestPreviewProps {
  pullRequest: PullRequest;
  canMerge: boolean;
}

function PullRequestPreview({
  pullRequest,
  canMerge,
}: PullRequestPreviewProps) {
  const [selectedFile, setSelectedFile] = useState(DUMMY_FILES[0]?.path ?? "");
  const [selectedCommit, setSelectedCommit] = useState<string | null>(null);
  const [comments, setComments] = useState<ReviewComment[]>(DUMMY_COMMENTS);

  const selectedFileData = useMemo(
    () => DUMMY_FILES.find((f) => f.path === selectedFile),
    [selectedFile],
  );

  const selectedFileDiff = useMemo(
    () => DUMMY_DIFF_CONTENTS[selectedFile],
    [selectedFile],
  );

  const fileIndex = useMemo(
    () => DUMMY_FILES.findIndex((f) => f.path === selectedFile),
    [selectedFile],
  );

  const hasPreviousFile = fileIndex > 0;
  const hasNextFile = fileIndex < DUMMY_FILES.length - 1;

  const handlePreviousFile = useCallback(() => {
    setSelectedFile((current) => {
      const idx = DUMMY_FILES.findIndex((f) => f.path === current);
      return idx > 0 ? (DUMMY_FILES[idx - 1]?.path ?? current) : current;
    });
  }, []);

  const handleNextFile = useCallback(() => {
    setSelectedFile((current) => {
      const idx = DUMMY_FILES.findIndex((f) => f.path === current);
      return idx < DUMMY_FILES.length - 1
        ? (DUMMY_FILES[idx + 1]?.path ?? current)
        : current;
    });
  }, []);

  const handleAddComment = useCallback((comment: ReviewComment) => {
    setComments((prev) => [...prev, comment]);
  }, []);

  const handleUpdateComment = useCallback((comment: ReviewComment) => {
    setComments((prev) => prev.map((c) => (c.id === comment.id ? comment : c)));
  }, []);

  const handleDeleteComment = useCallback((commentId: string) => {
    setComments((prev) => prev.filter((c) => c.id !== commentId));
  }, []);

  const handleSubmitComment = useCallback(
    async (
      input: CreateReviewCommentInput,
    ): Promise<{
      success: boolean;
      comment?: ReviewComment;
      error?: string;
    }> => {
      const newComment: ReviewComment = {
        id: `comment-${Date.now()}`,
        pullRequestId: pullRequest.id,
        authorId: DUMMY_USER.id,
        filePath: input.file_path,
        startLine: input.start_line,
        endLine: input.end_line,
        side: input.side,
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
      input: UpdateReviewCommentInput,
    ): Promise<{
      success: boolean;
      comment?: ReviewComment;
      error?: string;
    }> => {
      const existingComment = comments.find((c) => c.id === input.comment_id);
      if (!existingComment) {
        return { success: false, error: "Comment not found" };
      }
      const updatedComment: ReviewComment = {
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
      _input: DeleteReviewCommentInput,
    ): Promise<{ success: boolean; error?: string }> => {
      return { success: true };
    },
    [],
  );

  const fileComments = useMemo(
    () => comments.filter((c) => c.filePath === selectedFile),
    [comments, selectedFile],
  );

  const repoPath = `${DUMMY_OWNER.username}/${DUMMY_REPO}`;

  const bottomBarLeft = useMemo(
    () => (
      <>
        <HomeButton />
        <FileNavigation
          onPrevious={handlePreviousFile}
          onNext={handleNextFile}
          hasPrevious={hasPreviousFile}
          hasNext={hasNextFile}
        />
        <RepoButtons repoPath={repoPath} />
      </>
    ),
    [
      handlePreviousFile,
      handleNextFile,
      hasPreviousFile,
      hasNextFile,
      repoPath,
    ],
  );

  const bottomBarRight = useMemo(() => <AuthButtons user={DUMMY_USER} />, []);

  useBottomBarLayout({
    left: bottomBarLeft,
    right: bottomBarRight,
  });

  return (
    <PullRequestSidebarLayout
      owner={DUMMY_OWNER}
      repoName={DUMMY_REPO}
      pullRequest={pullRequest}
      files={DUMMY_FILES}
      commits={DUMMY_COMMITS}
      selectedFile={selectedFile}
      onSelectFile={setSelectedFile}
      selectedCommit={selectedCommit}
      onSelectCommit={setSelectedCommit}
      canMerge={canMerge}
      onMerge={async (_id, strategy) => {
        await new Promise((resolve) => setTimeout(resolve, 1000));
        alert(`Merged with strategy: ${strategy}`);
        return { success: true };
      }}
    >
      <div className="flex flex-1 flex-col overflow-hidden">
        <div className="flex-1 overflow-hidden">
          {selectedFileData && selectedFileDiff ? (
            <PullRequestDiffViewer
              key={selectedFile}
              filePath={selectedFile}
              fileStatus={selectedFileData.status}
              oldContent={selectedFileDiff.oldContent}
              newContent={selectedFileDiff.newContent}
              comments={fileComments}
              onAddComment={handleAddComment}
              onUpdateComment={handleUpdateComment}
              onDeleteComment={handleDeleteComment}
              onSubmitComment={handleSubmitComment}
              onSubmitEditComment={handleSubmitEditComment}
              onSubmitDeleteComment={handleSubmitDeleteComment}
              user={DUMMY_USER}
            />
          ) : (
            <div className="flex h-full items-center justify-center text-muted-foreground">
              Select a file to view its diff
            </div>
          )}
        </div>
      </div>
    </PullRequestSidebarLayout>
  );
}

const meta = {
  title: "PullRequest/PullRequestPage",
  component: PullRequestPreview,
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
} satisfies Meta<typeof PullRequestPreview>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Open: Story = {
  args: {
    pullRequest: DUMMY_PULL_REQUEST,
    canMerge: true,
  },
};

export const OpenReadOnly: Story = {
  args: {
    pullRequest: DUMMY_PULL_REQUEST,
    canMerge: false,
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
    canMerge: true,
  },
};

export const Closed: Story = {
  args: {
    pullRequest: {
      ...DUMMY_PULL_REQUEST,
      status: "closed",
      closedAt: "2026-01-18T09:00:00Z",
    },
    canMerge: true,
  },
};
