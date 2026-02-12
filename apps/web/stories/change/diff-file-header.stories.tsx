import type { Meta, StoryObj } from "@storybook/nextjs";
import { DiffFileHeader } from "@/components/change/diff-file-header";

const meta = {
  title: "Components/Change/DiffFileHeader",
  component: DiffFileHeader,
} satisfies Meta<typeof DiffFileHeader>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Added: Story = {
  args: {
    path: "src/lib/auth.ts",
    status: "added",
  },
};

export const Modified: Story = {
  args: {
    path: "src/components/ui/button.tsx",
    status: "modified",
  },
};

export const Deleted: Story = {
  args: {
    path: "src/utils/old-helper.ts",
    status: "deleted",
  },
};

export const WithDiffStyleToggle: Story = {
  args: {
    path: "src/components/ui/button.tsx",
    status: "modified",
    diffStyle: "split",
    onDiffStyleChange: () => {},
  },
};
