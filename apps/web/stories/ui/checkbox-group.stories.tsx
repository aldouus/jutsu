import type { Meta, StoryObj } from "@storybook/nextjs";
import { Checkbox } from "@/components/ui/checkbox";
import { CheckboxGroup } from "@/components/ui/checkbox-group";
import { Label } from "@/components/ui/label";

const meta = {
  title: "Components/UI/CheckboxGroup",
  component: CheckboxGroup,
} satisfies Meta<typeof CheckboxGroup>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <CheckboxGroup>
      <div className="flex items-center gap-2">
        <Checkbox id="option-1" name="options" value="1" />
        <Label htmlFor="option-1">Option 1</Label>
      </div>
      <div className="flex items-center gap-2">
        <Checkbox id="option-2" name="options" value="2" />
        <Label htmlFor="option-2">Option 2</Label>
      </div>
      <div className="flex items-center gap-2">
        <Checkbox id="option-3" name="options" value="3" />
        <Label htmlFor="option-3">Option 3</Label>
      </div>
    </CheckboxGroup>
  ),
};
