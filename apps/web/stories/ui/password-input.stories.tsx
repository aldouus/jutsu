import type { Meta, StoryObj } from "@storybook/nextjs";
import { PasswordInput } from "@/components/ui/password-input";

const meta = {
  title: "Components/UI/PasswordInput",
  component: PasswordInput,
  argTypes: {
    showStrength: {
      control: { type: "boolean" },
    },
    disabled: {
      control: { type: "boolean" },
    },
    placeholder: {
      control: { type: "text" },
    },
  },
} satisfies Meta<typeof PasswordInput>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    placeholder: "Enter password",
  },
};

export const WithStrengthMeter: Story = {
  args: {
    placeholder: "Enter password",
    showStrength: true,
  },
};

export const Disabled: Story = {
  args: {
    placeholder: "Enter password",
    disabled: true,
    value: "password123",
  },
};
