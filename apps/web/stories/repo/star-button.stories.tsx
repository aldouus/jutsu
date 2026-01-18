import type { Meta, StoryObj } from "@storybook/nextjs";
import { RepoStarButton } from "@/components/repo/star-button";

const meta = {
  title: "Components/Repo/StarButton",
  component: RepoStarButton,
  args: {
    repositoryId: "repo-123",
    onStar: async () => ({ success: true }),
    onUnstar: async () => ({ success: true }),
  },
} satisfies Meta<typeof RepoStarButton>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Unstarred: Story = {
  args: {
    isStarred: false,
  },
};

export const Starred: Story = {
  args: {
    isStarred: true,
  },
};
