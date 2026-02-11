import type { Meta, StoryObj } from "@storybook/nextjs";
import { FileBrowser } from "@/components/repo/file-browser";

const meta = {
  title: "Components/Repo/FileBrowser",
  component: FileBrowser,
} satisfies Meta<typeof FileBrowser>;

export default meta;
type Story = StoryObj<typeof meta>;

const sampleFiles = [
  { id: "1", path: "src/index.ts" },
  { id: "2", path: "src/utils.ts" },
  { id: "3", path: "src/components/button.tsx" },
  { id: "4", path: "src/components/input.tsx" },
  { id: "5", path: "README.md" },
  { id: "6", path: "package.json" },
  { id: "7", path: "tsconfig.json" },
  { id: "8", path: ".gitignore" },
];

export const Default: Story = {
  args: {
    files: sampleFiles,
    owner: "alice",
    repo: "my-project",
  },
};

export const WithHeader: Story = {
  args: {
    files: sampleFiles,
    owner: "alice",
    repo: "my-project",
    hasHeader: true,
  },
};

export const Subdirectory: Story = {
  args: {
    files: sampleFiles,
    owner: "alice",
    repo: "my-project",
    currentPath: "src",
  },
};

export const Empty: Story = {
  args: {
    files: [],
    owner: "alice",
    repo: "my-project",
  },
};
