import type { Meta, StoryObj } from "@storybook/nextjs";
import { ProfileAvatar } from "@/components/users/profile-avatar";

const meta = {
  title: "Components/Users/ProfileAvatar",
  component: ProfileAvatar,
} satisfies Meta<typeof ProfileAvatar>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    data: {
      username: "aldous",
      first_name: "Aldous",
      last_name: "H",
      avatar_urls: {
        "512":
          "https://avatars.githubusercontent.com/u/144833094?v=4",
      },
    },
  },
};

export const Fallback: Story = {
  args: {
    data: {
      username: "alice",
      first_name: "Alice",
      last_name: "Smith",
    },
  },
};
