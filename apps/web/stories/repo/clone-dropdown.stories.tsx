import type { Meta, StoryObj } from "@storybook/nextjs";
import { CloneDropdown } from "@/components/repo/clone-dropdown";

const meta = {
  title: "Components/Repo/CloneDropdown",
  component: CloneDropdown,
} satisfies Meta<typeof CloneDropdown>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    cloneUrl: "https://jutsu.ch/testuser/testrepo.git",
    sshUrl: "git@jutsu.ch:testuser/testrepo.git",
  },
};
