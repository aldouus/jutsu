import type { Meta, StoryObj } from "@storybook/nextjs";
import { Mail, Search } from "lucide-react";
import {
  InputGroup,
  InputGroupAddon,
  InputGroupInput,
  InputGroupText,
} from "@/components/ui/input-group";

const meta = {
  title: "Components/UI/InputGroup",
  component: InputGroup,
} satisfies Meta<typeof InputGroup>;

export default meta;
type Story = StoryObj<typeof meta>;

export const WithIcon: Story = {
  render: () => (
    <InputGroup className="w-64">
      <InputGroupAddon align="inline-start">
        <Search className="text-muted-foreground" />
      </InputGroupAddon>
      <InputGroupInput placeholder="Search..." />
    </InputGroup>
  ),
};

export const WithText: Story = {
  render: () => (
    <InputGroup className="w-80">
      <InputGroupAddon align="inline-start">
        <InputGroupText>https://</InputGroupText>
      </InputGroupAddon>
      <InputGroupInput placeholder="example.com" />
    </InputGroup>
  ),
};

export const WithEndAddon: Story = {
  render: () => (
    <InputGroup className="w-64">
      <InputGroupInput placeholder="Enter email" />
      <InputGroupAddon align="inline-end">
        <Mail className="text-muted-foreground" />
      </InputGroupAddon>
    </InputGroup>
  ),
};
