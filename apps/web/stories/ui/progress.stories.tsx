import type { Meta, StoryObj } from "@storybook/nextjs";
import {
  Progress,
  ProgressLabel,
  ProgressTrack,
  ProgressIndicator,
  ProgressValue,
} from "@/components/ui/progress";

const meta = {
  title: "Components/UI/Progress",
  component: Progress,
  args: {
    className: "w-64",
  },
} satisfies Meta<typeof Progress>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    value: 40,
  },
};

export const WithLabel: Story = {
  args: {
    value: 66,
    className: "w-64",
    children: (
      <>
        <div className="flex justify-between">
          <ProgressLabel>Uploading...</ProgressLabel>
          <ProgressValue />
        </div>
        <ProgressTrack>
          <ProgressIndicator />
        </ProgressTrack>
      </>
    ),
  },
};

export const Complete: Story = {
  args: {
    value: 100,
  },
};

export const Indeterminate: Story = {
  args: {
    value: null,
  },
};
