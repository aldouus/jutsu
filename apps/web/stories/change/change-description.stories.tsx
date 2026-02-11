import type { Meta, StoryObj } from "@storybook/nextjs";
import { ChangeDescription } from "@/components/change/change-description";

const meta = {
  title: "Components/Change/ChangeDescription",
  component: ChangeDescription,
} satisfies Meta<typeof ChangeDescription>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Feature: Story = {
  args: {
    description: "feat(auth): add login flow with OAuth support",
  },
};

export const BugFix: Story = {
  args: {
    description: "fix: resolve null pointer in user profile",
  },
};

export const NoConvention: Story = {
  args: {
    description: "Updated the README with new instructions",
  },
};
