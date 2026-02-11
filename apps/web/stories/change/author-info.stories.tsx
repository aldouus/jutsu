import type { Meta, StoryObj } from "@storybook/nextjs";
import { AuthorInfo } from "@/components/change/author-info";

const meta = {
  title: "Components/Change/AuthorInfo",
  component: AuthorInfo,
} satisfies Meta<typeof AuthorInfo>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    authors: [
      {
        name: "Alice Smith",
        email: "alice@example.com",
        username: "alice",
      },
    ],
    timestamp: new Date(Date.now() - 3600000).toISOString(),
  },
};

export const MultipleAuthors: Story = {
  args: {
    authors: [
      {
        name: "Alice Smith",
        email: "alice@example.com",
        username: "alice",
      },
      {
        name: "Bob Jones",
        email: "bob@example.com",
        username: "bob",
      },
    ],
    timestamp: new Date(Date.now() - 86400000 * 3).toISOString(),
  },
};
