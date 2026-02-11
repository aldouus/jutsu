import type { Meta, StoryObj } from "@storybook/nextjs";
import { RepoHeader } from "@/components/repo/repo-header";

const meta = {
  title: "Components/Repo/RepoHeader",
  component: RepoHeader,
} satisfies Meta<typeof RepoHeader>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Public: Story = {
  args: {
    owner: "alice",
    name: "my-project",
    description: "A sample repository for demonstration purposes.",
    visibility: "public",
  },
};

export const Private: Story = {
  args: {
    owner: "alice",
    name: "secret-project",
    description: "This is a private repository.",
    visibility: "private",
  },
};

export const NoDescription: Story = {
  args: {
    owner: "alice",
    name: "minimal-repo",
    visibility: "public",
  },
};
