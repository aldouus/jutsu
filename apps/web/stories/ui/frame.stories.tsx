import type { Meta, StoryObj } from "@storybook/nextjs";
import {
  Frame,
  FrameDescription,
  FrameFooter,
  FrameHeader,
  FramePanel,
  FrameTitle,
} from "@/components/ui/frame";

const meta = {
  title: "Components/UI/Frame",
  component: Frame,
} satisfies Meta<typeof Frame>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <Frame className="w-[400px]">
      <FrameHeader>
        <FrameTitle>Settings</FrameTitle>
        <FrameDescription>Manage your account settings.</FrameDescription>
      </FrameHeader>
      <FramePanel>
        <p className="text-sm">Frame panel content goes here.</p>
      </FramePanel>
      <FrameFooter>
        <p className="text-muted-foreground text-xs">
          Last updated 2 hours ago
        </p>
      </FrameFooter>
    </Frame>
  ),
};

export const Simple: Story = {
  render: () => (
    <Frame className="w-[400px]">
      <FramePanel>
        <p className="text-sm">Simple frame with just a panel.</p>
      </FramePanel>
    </Frame>
  ),
};
