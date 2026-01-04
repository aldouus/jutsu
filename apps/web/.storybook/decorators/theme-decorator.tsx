import type { Decorator } from "@storybook/nextjs";
import { ThemeProvider, useTheme } from "next-themes";
import { useEffect } from "react";

const ThemeSync = ({ selectedTheme }: { selectedTheme: string }) => {
  const { setTheme } = useTheme();

  useEffect(() => {
    setTheme(selectedTheme);
  }, [selectedTheme, setTheme]);

  return null;
};

export const ThemeSyncDecorator: Decorator = (Story, context) => {
  const selectedTheme = context.globals.theme || "light";

  return (
    <ThemeProvider attribute="class" defaultTheme="light" enableSystem={false}>
      <ThemeSync selectedTheme={selectedTheme} />
      <Story />
    </ThemeProvider>
  );
};
