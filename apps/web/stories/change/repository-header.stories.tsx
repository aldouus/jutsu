import type { Meta, StoryObj } from "@storybook/nextjs";
import { RepositoryHeader } from "@/components/change/repository-header";

const meta = {
  title: "Components/Change/RepositoryHeader",
  component: RepositoryHeader,
} satisfies Meta<typeof RepositoryHeader>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    owner: {
      username: "alice",
    },
    repoName: "my-project",
  },
};

export const WithAvatar: Story = {
  args: {
    owner: {
      username: "alice",
      avatarUrl: "https://i.pravatar.cc/32?u=alice",
    },
    repoName: "my-project",
  },
};
