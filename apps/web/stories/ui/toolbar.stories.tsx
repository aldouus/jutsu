import type { Meta, StoryObj } from "@storybook/nextjs";
import { BoldIcon, ItalicIcon, LinkIcon, UnderlineIcon } from "lucide-react";
import { Button } from "@/components/ui/button";
import {
  Toolbar,
  ToolbarButton,
  ToolbarGroup,
  ToolbarInput,
  ToolbarLink,
  ToolbarSeparator,
} from "@/components/ui/toolbar";

const meta = {
  title: "Components/UI/Toolbar",
  component: Toolbar,
} satisfies Meta<typeof Toolbar>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <Toolbar>
      <ToolbarGroup>
        <ToolbarButton render={<Button variant="ghost" size="icon" />}>
          <BoldIcon />
        </ToolbarButton>
        <ToolbarButton render={<Button variant="ghost" size="icon" />}>
          <ItalicIcon />
        </ToolbarButton>
        <ToolbarButton render={<Button variant="ghost" size="icon" />}>
          <UnderlineIcon />
        </ToolbarButton>
      </ToolbarGroup>
      <ToolbarSeparator />
      <ToolbarGroup className="pr-2">
        <ToolbarLink href="#">
          <LinkIcon className="size-4" />
        </ToolbarLink>
      </ToolbarGroup>
    </Toolbar>
  ),
};

export const WithInput: Story = {
  render: () => (
    <Toolbar>
      <ToolbarGroup>
        <ToolbarButton render={<Button variant="ghost" size="icon" />}>
          <BoldIcon />
        </ToolbarButton>
        <ToolbarButton render={<Button variant="ghost" size="icon" />}>
          <ItalicIcon />
        </ToolbarButton>
      </ToolbarGroup>
      <ToolbarSeparator />
      <ToolbarInput
        placeholder="Search..."
        className="h-8 w-40 rounded-md border px-2 text-sm"
      />
    </Toolbar>
  ),
};
