import type { Meta, StoryObj } from "@storybook/nextjs";
import {
  Sheet,
  SheetTrigger,
  SheetPopup,
  SheetHeader,
  SheetFooter,
  SheetTitle,
  SheetDescription,
  SheetClose,
} from "@/components/ui/sheet";
import { Button } from "@/components/ui/button";

const meta = {
  title: "Components/UI/Sheet",
  component: Sheet,
} satisfies Meta<typeof Sheet>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Right: Story = {
  render: () => (
    <Sheet>
      <SheetTrigger render={<Button />}>Open Sheet</SheetTrigger>
      <SheetPopup side="right">
        <SheetHeader>
          <SheetTitle>Sheet Title</SheetTitle>
          <SheetDescription>
            This is a sheet sliding in from the right.
          </SheetDescription>
        </SheetHeader>
        <div className="p-4">
          <p className="text-sm">Sheet content goes here.</p>
        </div>
        <SheetFooter>
          <SheetClose render={<Button variant="secondary" />}>Close</SheetClose>
        </SheetFooter>
      </SheetPopup>
    </Sheet>
  ),
};

export const Left: Story = {
  render: () => (
    <Sheet>
      <SheetTrigger render={<Button variant="secondary" />}>
        Open Left
      </SheetTrigger>
      <SheetPopup side="left">
        <SheetHeader>
          <SheetTitle>Navigation</SheetTitle>
          <SheetDescription>Browse the sidebar.</SheetDescription>
        </SheetHeader>
        <div className="p-4 text-sm">Left sheet content.</div>
      </SheetPopup>
    </Sheet>
  ),
};

export const Bottom: Story = {
  render: () => (
    <Sheet>
      <SheetTrigger render={<Button variant="secondary" />}>
        Open Bottom
      </SheetTrigger>
      <SheetPopup side="bottom">
        <SheetHeader>
          <SheetTitle>Bottom Sheet</SheetTitle>
          <SheetDescription>Slides up from the bottom.</SheetDescription>
        </SheetHeader>
        <div className="p-4 text-sm">Bottom sheet content.</div>
      </SheetPopup>
    </Sheet>
  ),
};
