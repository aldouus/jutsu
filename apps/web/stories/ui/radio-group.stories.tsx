import type { Meta, StoryObj } from "@storybook/nextjs";
import { Label } from "@/components/ui/label";
import { Radio, RadioGroup } from "@/components/ui/radio-group";

const meta = {
  title: "Components/UI/RadioGroup",
  component: RadioGroup,
} satisfies Meta<typeof RadioGroup>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <RadioGroup defaultValue="option-1">
      <div className="flex items-center gap-2">
        <Radio value="option-1" />
        <Label>Option 1</Label>
      </div>
      <div className="flex items-center gap-2">
        <Radio value="option-2" />
        <Label>Option 2</Label>
      </div>
      <div className="flex items-center gap-2">
        <Radio value="option-3" />
        <Label>Option 3</Label>
      </div>
    </RadioGroup>
  ),
};

export const Disabled: Story = {
  render: () => (
    <RadioGroup defaultValue="option-1" disabled>
      <div className="flex items-center gap-2">
        <Radio value="option-1" />
        <Label>Option 1</Label>
      </div>
      <div className="flex items-center gap-2">
        <Radio value="option-2" />
        <Label>Option 2</Label>
      </div>
    </RadioGroup>
  ),
};
