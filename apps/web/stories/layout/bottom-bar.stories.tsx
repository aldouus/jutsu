import type { Meta, StoryObj } from "@storybook/nextjs";
import {
  ChevronLeft,
  ChevronRight,
  ChevronsLeftRight,
  Home,
  Settings,
} from "lucide-react";
import { useEffect } from "react";
import { BottomBar } from "@/components/layout/bottom-bar";
import {
  BottomBarProvider,
  useBottomBar,
} from "@/components/layout/bottom-bar/context";
import { Button } from "@/components/ui/button";
import { ProfileAvatar } from "@/components/users/profile-avatar";

const meta = {
  title: "Components/Layout/BottomBar",
  component: BottomBar,
  decorators: [
    (Story) => (
      <BottomBarProvider>
        <BottomBar />
        <Story />
      </BottomBarProvider>
    ),
  ],
} satisfies Meta<typeof BottomBar>;

export default meta;
type Story = StoryObj<typeof meta>;

function PlaceholderLayout() {
  const { setLeftItems, setCenterItems, setRightItems } = useBottomBar();

  useEffect(() => {
    setLeftItems(
      <Button variant="ghost" size="sm">
        <Home />
      </Button>,
    );
    setCenterItems(
      <>
        <Button variant="default" size="sm">
          <ChevronLeft />
          <span>Previous</span>
        </Button>
        <Button variant="default" size="sm">
          <span>Next</span>
          <ChevronRight />
        </Button>
      </>,
    );
    setRightItems(
      <>
        <Button variant="ghost" size="sm">
          <ChevronsLeftRight className="size-4" />
          <span>Code</span>
        </Button>
        <Button variant="ghost" size="sm">
          <Settings className="size-4" />
          <span>Settings</span>
        </Button>
        <ProfileAvatar
          data={{
            username: "aldous",
            avatar_urls: {
              "512": "https://avatars.githubusercontent.com/u/144833094?v=4",
            },
          }}
        />
      </>,
    );
  }, [setLeftItems, setCenterItems, setRightItems]);

  return <div className="p-8" />;
}

export const WithPlaceholders: Story = {
  render: () => <PlaceholderLayout />,
};
