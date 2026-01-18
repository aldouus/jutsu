import type { Decorator } from "@storybook/nextjs";
import { ThemeProvider } from "next-themes";

export const ThemeSyncDecorator: Decorator = (Story, context) => {
  const selectedTheme = context.globals.theme || "light";

  return (
    <ThemeProvider
      attribute="class"
      defaultTheme={selectedTheme}
      enableSystem={false}
      forcedTheme={selectedTheme}
      disableTransitionOnChange
    >
      <Story />
    </ThemeProvider>
  );
};
