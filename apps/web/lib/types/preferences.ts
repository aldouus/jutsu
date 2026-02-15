export type BottomBarDisplayMode =
  | "text_only"
  | "text_and_icons"
  | "icons_only";

export interface UserPreferences {
  id: string;
  user_id: string;
  bottom_bar_display_mode: BottomBarDisplayMode;
  show_private_contributions: boolean;
  inserted_at: string;
  updated_at: string;
}
