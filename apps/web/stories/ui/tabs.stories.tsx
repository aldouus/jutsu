import type { Meta, StoryObj } from "@storybook/nextjs";
import { Tabs, TabsList, TabsTab, TabsPanel } from "@/components/ui/tabs";

const meta = {
  title: "Components/UI/Tabs",
  component: Tabs,
} satisfies Meta<typeof Tabs>;

export default meta;
type Story = StoryObj<typeof meta>;

export const Default: Story = {
  render: () => (
    <Tabs defaultValue="account" className="w-[400px]">
      <TabsList>
        <TabsTab value="account">Account</TabsTab>
        <TabsTab value="password">Password</TabsTab>
        <TabsTab value="settings">Settings</TabsTab>
      </TabsList>
      <TabsPanel value="account" className="p-4">
        <p className="text-sm">Account settings content.</p>
      </TabsPanel>
      <TabsPanel value="password" className="p-4">
        <p className="text-sm">Password settings content.</p>
      </TabsPanel>
      <TabsPanel value="settings" className="p-4">
        <p className="text-sm">General settings content.</p>
      </TabsPanel>
    </Tabs>
  ),
};

export const Underline: Story = {
  render: () => (
    <Tabs defaultValue="tab1" className="w-[400px]">
      <TabsList variant="underline">
        <TabsTab value="tab1">Overview</TabsTab>
        <TabsTab value="tab2">Analytics</TabsTab>
        <TabsTab value="tab3">Reports</TabsTab>
      </TabsList>
      <TabsPanel value="tab1" className="p-4">
        <p className="text-sm">Overview content.</p>
      </TabsPanel>
      <TabsPanel value="tab2" className="p-4">
        <p className="text-sm">Analytics content.</p>
      </TabsPanel>
      <TabsPanel value="tab3" className="p-4">
        <p className="text-sm">Reports content.</p>
      </TabsPanel>
    </Tabs>
  ),
};
