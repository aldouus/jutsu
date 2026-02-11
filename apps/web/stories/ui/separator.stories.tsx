import type { Meta, StoryObj } from "@storybook/nextjs";
import { Separator } from "@/components/ui/separator";

const meta = {
  title: "Components/UI/Separator",
  component: Separator,
} satisfies Meta<typeof Separator>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Horizontal: Story = {
  render: () => (
    <div className="w-64">
      <div className="space-y-1">
        <h4 className="font-medium text-sm leading-none">Title</h4>
        <p className="text-muted-foreground text-sm">Description text.</p>
      </div>
      <Separator className="my-4" />
      <div className="space-y-1">
        <h4 className="font-medium text-sm leading-none">Another Section</h4>
        <p className="text-muted-foreground text-sm">More content here.</p>
      </div>
    </div>
  ),
};

export const Vertical: Story = {
  render: () => (
    <div className="flex h-5 items-center space-x-4 text-sm">
      <div>Blog</div>
      <Separator orientation="vertical" />
      <div>Docs</div>
      <Separator orientation="vertical" />
      <div>Source</div>
    </div>
  ),
};
