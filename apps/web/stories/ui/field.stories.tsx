import type { Meta, StoryObj } from "@storybook/nextjs";
import {
  Field,
  FieldLabel,
  FieldDescription,
  FieldError,
} from "@/components/ui/field";
import { Input } from "@/components/ui/input";

const meta = {
  title: "Components/UI/Field",
  component: Field,
} satisfies Meta<typeof Field>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <Field className="w-64">
      <FieldLabel>Email</FieldLabel>
      <Input placeholder="you@example.com" />
    </Field>
  ),
};

export const WithDescription: Story = {
  render: () => (
    <Field className="w-64">
      <FieldLabel>Username</FieldLabel>
      <Input placeholder="johndoe" />
      <FieldDescription>This is your public display name.</FieldDescription>
    </Field>
  ),
};

export const WithError: Story = {
  render: () => (
    <Field className="w-64">
      <FieldLabel>Email</FieldLabel>
      <Input placeholder="you@example.com" aria-invalid="true" />
      <FieldError>Please enter a valid email address.</FieldError>
    </Field>
  ),
};
