import type { Meta, StoryObj } from "@storybook/nextjs";
import {
  PreviewCard,
  PreviewCardPopup,
  PreviewCardTrigger,
} from "@/components/ui/preview-card";

const meta = {
  title: "Components/UI/PreviewCard",
  component: PreviewCard,
} satisfies Meta<typeof PreviewCard>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <PreviewCard>
      <PreviewCardTrigger
        render={
          <a href="https://example.com" className="text-primary underline" />
        }
      >
        Hover me for preview
      </PreviewCardTrigger>
      <PreviewCardPopup>
        <div className="flex flex-col gap-2">
          <p className="font-semibold text-sm">Preview Card</p>
          <p className="text-muted-foreground text-xs">
            This card appears when you hover over the trigger element.
          </p>
        </div>
      </PreviewCardPopup>
    </PreviewCard>
  ),
};
