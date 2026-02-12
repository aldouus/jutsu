import type { Meta, StoryObj } from "@storybook/nextjs";
import { Button } from "@/components/ui/button";
import { Group, GroupText } from "@/components/ui/group";

const meta = {
  title: "Components/UI/Group",
  component: Group,
} satisfies Meta<typeof Group>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Horizontal: Story = {
  args: {
    children: (
      <>
        <Button>Left</Button>
        <Button>Center</Button>
        <Button>Right</Button>
      </>
    ),
  },
};

export const Vertical: Story = {
  args: {
    orientation: "vertical",
    children: (
      <>
        <Button>Top</Button>
        <Button>Middle</Button>
        <Button>Bottom</Button>
      </>
    ),
  },
};

export const WithText: Story = {
  args: {
    children: (
      <>
        <GroupText>Prefix</GroupText>
        <Button>Action</Button>
      </>
    ),
  },
};
