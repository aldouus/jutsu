import { create } from "storybook/theming";

export default create({
  base: "light",

  brandTitle: "Jutsu",
  brandUrl: "https://jutsu.ch",
  brandTarget: "_self",

  colorPrimary: "#3B82F6",
  colorSecondary: "#8B5CF6",

  appBg: "#FFFFFF",
  appContentBg: "#FFFFFF",
  appBorderColor: "#E5E5E5",
  appBorderRadius: 16,

  fontBase: "ui-sans-serif, system-ui, sans-serif",
  fontCode: "'Iosevka Term', ui-monospace, monospace",

  textColor: "#171717",
  textInverseColor: "#FFFFFF",

  barTextColor: "#6B7280",
  barSelectedColor: "#3B82F6",
  barBg: "#FFFFFF",

  inputBg: "#FFFFFF",
  inputBorder: "#E5E5E5",
  inputTextColor: "#171717",
  inputBorderRadius: 8,
});
