import type { Meta, StoryObj } from "@storybook/nextjs";
import { FileList } from "@/components/change/file-list";

const meta = {
  title: "Components/Change/FileList",
  component: FileList,
} satisfies Meta<typeof FileList>;

export default meta;
type Story = StoryObj<typeof meta>;

const sampleFiles = [
  { path: "src/components/button.tsx", status: "modified" as const },
  { path: "src/lib/auth.ts", status: "added" as const },
  { path: "src/utils/old-helper.ts", status: "deleted" as const },
  { path: "README.md", status: "modified" as const },
];

const noop = () => {};

export const Default: Story = {
  args: {
    files: sampleFiles,
    onSelectFile: noop,
  },
};

export const WithSelected: Story = {
  args: {
    files: sampleFiles,
    selectedFile: "src/lib/auth.ts",
    onSelectFile: noop,
  },
};

export const Empty: Story = {
  args: {
    files: [],
    onSelectFile: noop,
  },
};
