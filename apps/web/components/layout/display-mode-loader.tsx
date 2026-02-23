import { Effect } from "effect";
import { connection } from "next/server";
import type { ReactNode } from "react";
import { getUserId } from "@/lib/auth";
import { getAuthHeaders } from "@/lib/auth/server";
import type { BottomBarDisplayMode } from "@/lib/types/preferences";
import { BottomBarDisplayModeProvider } from "./bottom-bar/display-mode-context";

async function fetchUserDisplayMode(): Promise<BottomBarDisplayMode> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const userId = yield* getUserId;
      if (!userId) return yield* Effect.fail("not authenticated");

      const headers = yield* getAuthHeaders;
      const apiUrl =
        process.env.API_URL ||
        process.env.NEXT_PUBLIC_API_URL ||
        "http://jutsu.local/api";

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/users/${userId}/preferences`, {
          headers: {
            Authorization: headers.Authorization ?? "",
          },
          cache: "no-store",
        }),
      );

      if (!response.ok) return yield* Effect.fail("fetch failed");

      const json = yield* Effect.tryPromise(() => response.json());
      return json.data?.bottom_bar_display_mode as BottomBarDisplayMode;
    }),
  );

  if (result._tag === "Success" && result.value) {
    return result.value;
  }

  return "text_and_icons";
}

export async function DisplayModeLoader({ children }: { children: ReactNode }) {
  await connection();
  const mode = await fetchUserDisplayMode();
  return (
    <BottomBarDisplayModeProvider initialMode={mode}>
      {children}
    </BottomBarDisplayModeProvider>
  );
}
