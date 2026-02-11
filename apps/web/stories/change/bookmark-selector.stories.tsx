import type { Meta, StoryObj } from "@storybook/nextjs";
import { BookmarkSelector } from "@/components/change/bookmark-selector";

const meta = {
  title: "Components/Change/BookmarkSelector",
  component: BookmarkSelector,
  parameters: {
    nextjs: { appDirectory: true },
  },
} satisfies Meta<typeof BookmarkSelector>;

export default meta;
type Story = StoryObj<typeof meta>;

const sampleBookmarks = [
  { id: "1", name: "main", headCommitId: "abc123" },
  { id: "2", name: "develop", headCommitId: "def456" },
  { id: "3", name: "feature/auth", headCommitId: "ghi789" },
];

export const Default: Story = {
  args: {
    bookmarks: sampleBookmarks,
    currentBookmark: "main",
    owner: "alice",
    repo: "my-project",
    changeId: "abc1234567890def",
  },
};
