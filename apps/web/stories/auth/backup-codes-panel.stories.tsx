import type { Meta, StoryObj } from "@storybook/nextjs";
import { BackupCodesPanel } from "@/components/security/backup-codes-panel";

const meta = {
  title: "Components/Auth/BackupCodesPanel",
  component: BackupCodesPanel,
} satisfies Meta<typeof BackupCodesPanel>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  args: {
    backupCodes: [
      "a1b2c3d4",
      "e5f6g7h8",
      "i9j0k1l2",
      "m3n4o5p6",
      "q7r8s9t0",
      "u1v2w3x4",
      "y5z6a7b8",
      "c9d0e1f2",
    ],
    onAcknowledge: () => {},
    onCancel: () => {},
  },
};
