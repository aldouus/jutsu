import type { Meta, StoryObj } from "@storybook/nextjs";
import { IdDisplay } from "@/components/change/id-display";

const meta = {
  title: "Components/Change/IdDisplay",
  component: IdDisplay,
} satisfies Meta<typeof IdDisplay>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    label: "Commit ID",
    value: "abc1234567890def1234567890abcdef12345678",
  },
};

export const FullValue: Story = {
  args: {
    label: "Change ID",
    value: "xyz9876543210fedcba0987654321fedcba09876",
    truncate: false,
  },
};
