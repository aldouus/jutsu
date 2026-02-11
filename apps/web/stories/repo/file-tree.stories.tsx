import type { Meta, StoryObj } from "@storybook/nextjs";
import { FileTree } from "@/components/repo/file-tree";

const meta = {
  title: "Components/Repo/FileTree",
  component: FileTree,
} satisfies Meta<typeof FileTree>;

export default meta;
type Story = StoryObj<typeof meta>;

const sampleFiles = [
  { id: "1", path: "src/index.ts" },
  { id: "2", path: "src/utils.ts" },
  { id: "3", path: "src/components/button.tsx" },
  { id: "4", path: "src/components/input.tsx" },
  { id: "5", path: "src/lib/helpers.ts" },
  { id: "6", path: "README.md" },
  { id: "7", path: "package.json" },
  { id: "8", path: "tsconfig.json" },
  { id: "9", path: ".gitignore" },
];

export const Default: Story = {
  args: {
    files: sampleFiles,
    owner: "alice",
    repo: "my-project",
  },
};

export const WithSelectedFile: Story = {
  args: {
    files: sampleFiles,
    owner: "alice",
    repo: "my-project",
    selectedPath: "src/components/button.tsx",
  },
};

export const Empty: Story = {
  args: {
    files: [],
    owner: "alice",
    repo: "my-project",
  },
};
