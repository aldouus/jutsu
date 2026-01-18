import type { Meta, StoryObj } from "@storybook/nextjs";
import { FileViewerClient } from "@/app/(app)/[username]/[repo]/blob/[...path]/file-viewer-client";

const meta = {
  title: "Components/Repo/FileViewer",
  component: FileViewerClient,
  parameters: {
    layout: "fullscreen",
  },
} satisfies Meta<typeof FileViewerClient>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Loading: Story = {
  args: {
    fileName: "example.ts",
    filePath: "src/example.ts",
    repositoryId: "repo-123",
    bookmarkId: "bookmark-123",
    owner: "testuser",
    repo: "testrepo",
  },
};

export const NoContent: Story = {
  args: {
    fileName: "example.ts",
    filePath: "src/example.ts",
    repositoryId: "",
    bookmarkId: "",
    owner: "testuser",
    repo: "testrepo",
  },
};
