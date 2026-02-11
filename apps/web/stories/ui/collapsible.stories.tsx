import type { Meta, StoryObj } from "@storybook/nextjs";
import { ChevronsUpDown } from "lucide-react";
import {
  Collapsible,
  CollapsibleTrigger,
  CollapsibleContent,
} from "@/components/ui/collapsible";
import { Button } from "@/components/ui/button";

const meta = {
  title: "Components/UI/Collapsible",
  component: Collapsible,
} satisfies Meta<typeof Collapsible>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <Collapsible className="w-[350px] space-y-2">
      <div className="flex items-center justify-between space-x-4 px-4">
        <h4 className="font-semibold text-sm">3 repositories</h4>
        <CollapsibleTrigger
          render={<Button size="icon-sm" variant="secondary" />}
        >
          <ChevronsUpDown className="size-4" />
        </CollapsibleTrigger>
      </div>
      <div className="rounded-md border px-4 py-3 text-sm">@jutsu/frontend</div>
      <CollapsibleContent className="space-y-2">
        <div className="rounded-md border px-4 py-3 text-sm">
          @jutsu/backend
        </div>
        <div className="rounded-md border px-4 py-3 text-sm">@jutsu/shared</div>
      </CollapsibleContent>
    </Collapsible>
  ),
};

export const OpenByDefault: Story = {
  render: () => (
    <Collapsible className="w-[350px] space-y-2" defaultOpen>
      <CollapsibleTrigger render={<Button variant="secondary" />}>
        Toggle
      </CollapsibleTrigger>
      <CollapsibleContent>
        <div className="rounded-md border px-4 py-3 text-sm">
          This content is visible by default.
        </div>
      </CollapsibleContent>
    </Collapsible>
  ),
};
