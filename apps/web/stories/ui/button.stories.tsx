import type { Meta, StoryObj } from "@storybook/nextjs";
import { BookOpen } from "lucide-react";
import { Button } from "@/components/ui/button";

const meta = {
  title: "Components/UI/Button",
  component: Button,
  argTypes: {
    variant: {
      options: ["default", "secondary"],
      control: { type: "select" },
    },
    size: {
      options: ["default", "sm", "lg", "icon", "icon-sm", "icon-lg"],
      control: { type: "radio" },
    },
    disabled: {
      options: [true, false],
      control: { type: "boolean" },
    },
  },
} satisfies Meta<typeof Button>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    children: "Button",
  },
};

export const Primary: Story = {
  args: {
    variant: "secondary",
    children: "Button",
  },
};

export const Icon: Story = {
  args: {
    size: "icon",
    children: <BookOpen />,
  },
};
