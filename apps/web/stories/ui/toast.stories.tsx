import type { Meta, StoryObj } from "@storybook/nextjs";
import { ToastProvider, toastManager } from "@/components/ui/toast";
import { Button } from "@/components/ui/button";

const meta = {
  title: "Components/UI/Toast",
  component: ToastProvider,
  decorators: [
    (Story) => (
      <ToastProvider>
        <Story />
      </ToastProvider>
    ),
  ],
} satisfies Meta<typeof ToastProvider>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <div className="flex flex-wrap gap-2">
      <Button
        onClick={() =>
          toastManager.add({
            title: "Event created",
            description: "Your event has been created successfully.",
            type: "success",
          })
        }
      >
        Success
      </Button>
      <Button
        variant="secondary"
        onClick={() =>
          toastManager.add({
            title: "Something went wrong",
            description: "Please try again later.",
            type: "error",
          })
        }
      >
        Error
      </Button>
      <Button
        variant="secondary"
        onClick={() =>
          toastManager.add({
            title: "Heads up",
            description: "This is an informational toast.",
            type: "info",
          })
        }
      >
        Info
      </Button>
      <Button
        variant="secondary"
        onClick={() =>
          toastManager.add({
            title: "Warning",
            description: "This action is irreversible.",
            type: "warning",
          })
        }
      >
        Warning
      </Button>
    </div>
  ),
};
