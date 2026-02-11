import type { Meta, StoryObj } from "@storybook/nextjs";
import { BookmarkSelector } from "@/components/repo/bookmark-selector";

const meta = {
  title: "Components/Repo/BookmarkSelector",
  component: BookmarkSelector,
  parameters: {
    nextjs: { appDirectory: true },
  },
} satisfies Meta<typeof BookmarkSelector>;

export default meta;
type Story = StoryObj<typeof meta>;

const sampleBookmarks = [
  { id: "1", name: "main" },
  { id: "2", name: "develop" },
  { id: "3", name: "feature/auth" },
  { id: "4", name: "fix/routing-bug" },
];

export const Default: Story = {
  args: {
    bookmarks: sampleBookmarks,
    currentBookmark: "main",
    owner: "alice",
    repo: "my-project",
  },
};

export const NoBookmarks: Story = {
  args: {
    bookmarks: [],
    owner: "alice",
    repo: "my-project",
  },
};
