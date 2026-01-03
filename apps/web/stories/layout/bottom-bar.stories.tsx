import type { Meta, StoryObj } from "@storybook/nextjs";
import {
  ChevronLeft,
  ChevronRight,
  ChevronsLeftRight,
  Home,
  Settings,
} from "lucide-react";
import { useMemo } from "react";
import {
  BottomBar,
  BottomBarProvider,
  useBottomBarLayout,
} from "@/components/layout";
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
  const leftContent = useMemo(
    () => (
      <>
        <Button variant="ghost" size="sm">
          <Home />
          <span>Home</span>
        </Button>
      </>
    ),
    [],
  );

  const centerContent = useMemo(
    () => (
      <>
        <Button variant="ghost" size="sm">
          <ChevronLeft />
          <span>Previous File</span>
        </Button>

        <Button variant="ghost" size="sm">
          <span>Next File</span>
          <ChevronRight />
        </Button>
      </>
    ),
    [],
  );

  const rightContent = useMemo(
    () => (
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
              "0": "https://avatars.githubusercontent.com/u/144833094?v=4",
            },
          }}
        />
      </>
    ),
    [],
  );

  useBottomBarLayout({
    left: leftContent,
    center: centerContent,
    right: rightContent,
  });

  return <div className="p-8"></div>;
}

export const WithPlaceholders: Story = {
  render: () => <PlaceholderLayout />,
};
