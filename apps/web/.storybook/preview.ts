import { withThemeByClassName } from "@storybook/addon-themes";
import type { Preview } from "@storybook/nextjs";
import { ThemeSyncDecorator } from "./decorators/theme-decorator";
import theme from "./theme";
import "../app/globals.css";
import "@fontsource-variable/geist";
import "@fontsource-variable/geist-mono";
import "./fonts.css";

const preview: Preview = {
  parameters: {
    layout: "centered",
    docs: {
      theme,
    },
    controls: {
      matchers: {
        color: /(background|color)$/i,
        date: /Date$/i,
      },
    },

    a11y: {
      test: "todo",
    },
  },

  decorators: [
    withThemeByClassName({
      themes: {
        light: "light",
        dark: "dark",
      },
      defaultTheme: "light",
    }),
    ThemeSyncDecorator,
  ],
};

export default preview;
