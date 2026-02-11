import type { Meta, StoryObj } from "@storybook/nextjs";
import { Textarea } from "@/components/ui/textarea";

const meta = {
  title: "Components/UI/Textarea",
  component: Textarea,
  argTypes: {
    size: {
      options: ["sm", "default", "lg"],
      control: { type: "radio" },
    },
    disabled: {
      control: { type: "boolean" },
    },
  },
} satisfies Meta<typeof Textarea>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    placeholder: "Type your message here...",
  },
};

export const Small: Story = {
  args: {
    size: "sm",
    placeholder: "Small textarea",
  },
};

export const Large: Story = {
  args: {
    size: "lg",
    placeholder: "Large textarea",
  },
};

export const Disabled: Story = {
  args: {
    disabled: true,
    value: "This textarea is disabled",
  },
};
