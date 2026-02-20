import {
  registerCustomTheme,
  type ThemeRegistrationResolved,
} from "@pierre/diffs";

let isRegistered = false;

export function registerThemes() {
  if (isRegistered) return;

  registerCustomTheme(
    "tokyo-night",
    () =>
      import(
        "./themes/tokyo-night.json"
      ) as unknown as Promise<ThemeRegistrationResolved>,
  );

  registerCustomTheme(
    "tokyo-night-light",
    () =>
      import(
        "./themes/tokyo-night-light.json"
      ) as unknown as Promise<ThemeRegistrationResolved>,
  );

  isRegistered = true;
}

export const DIFFS_UNSAFE_CSS = `
  :host { --diffs-font-family: var(--font-geist-mono); }
  [data-column-content] span { font-weight: 600; }
  [data-line] {
    content-visibility: auto;
    contain-intrinsic-size: auto 20px;
  }
  [data-column-content] { text-align: left; }
`;
