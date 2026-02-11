import type { Meta, StoryObj } from "@storybook/nextjs";
import { LatestChange } from "@/components/repo/latest-change";

const meta = {
  title: "Components/Repo/LatestChange",
  component: LatestChange,
} satisfies Meta<typeof LatestChange>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    owner: "alice",
    repo: "my-project",
    bookmarkName: "main",
    change: {
      changeId: "abc1234567890def",
      commitId: "ff00112233445566",
      description: "feat: add user authentication flow",
      timestamp: new Date(Date.now() - 3600000).toISOString(),
      authorUsername: "alice",
    },
    totalChanges: 42,
  },
};

export const NoBookmark: Story = {
  args: {
    owner: "alice",
    repo: "my-project",
    change: {
      changeId: "xyz9876543210fed",
      commitId: "aa11223344556677",
      description: "fix: resolve routing issue",
      timestamp: new Date(Date.now() - 86400000).toISOString(),
      authorUsername: "bob",
    },
    totalChanges: 15,
  },
};
