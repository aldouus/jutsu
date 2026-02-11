import type { Meta, StoryObj } from "@storybook/nextjs";
import { Slider, SliderValue } from "@/components/ui/slider";

const meta = {
  title: "Components/UI/Slider",
  component: Slider,
} satisfies Meta<typeof Slider>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => <Slider defaultValue={50} className="w-64" />,
};

export const WithValue: Story = {
  render: () => (
    <Slider defaultValue={33} className="w-64">
      <SliderValue />
    </Slider>
  ),
};

export const Range: Story = {
  render: () => <Slider defaultValue={[25, 75]} className="w-64" />,
};
