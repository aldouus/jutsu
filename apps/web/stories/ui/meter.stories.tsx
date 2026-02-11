import type { Meta, StoryObj } from "@storybook/nextjs";
import {
  Meter,
  MeterIndicator,
  MeterLabel,
  MeterTrack,
  MeterValue,
} from "@/components/ui/meter";

const meta = {
  title: "Components/UI/Meter",
  component: Meter,
  args: {
    className: "w-64",
  },
} satisfies Meta<typeof Meter>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    value: 60,
  },
};

export const WithLabel: Story = {
  args: {
    value: 75,
    className: "w-64",
    children: (
      <>
        <div className="flex justify-between">
          <MeterLabel>Storage</MeterLabel>
          <MeterValue />
        </div>
        <MeterTrack>
          <MeterIndicator />
        </MeterTrack>
      </>
    ),
  },
};

export const Low: Story = {
  args: {
    value: 15,
  },
};

export const Full: Story = {
  args: {
    value: 100,
  },
};
