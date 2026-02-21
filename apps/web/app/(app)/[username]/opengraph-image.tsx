import { ImageResponse } from "next/og";
import { Effect } from "effect";
import { getUserByUsername } from "@/lib/dal/accounts/user";

export const alt = "User profile";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

export default async function OGImage({
  params,
}: {
  params: Promise<{ username: string }>;
}) {
  const { username } = await params;

  const user = await Effect.runPromise(
    getUserByUsername(username).pipe(
      Effect.catchAll(() => Effect.succeed(null)),
    ),
  );

  const fullName =
    user?.first_name || user?.last_name
      ? `${user.first_name ?? ""} ${user.last_name ?? ""}`.trim()
      : null;
  const avatarUrl = user?.avatar_urls?.["512"] ?? user?.avatar_urls?.["64"];

  const geistFont = await fetch(
    "https://cdn.jsdelivr.net/fontsource/fonts/geist-sans@latest/latin-600-normal.woff",
  ).then((res) => res.arrayBuffer());

  return new ImageResponse(
    (
      <div
        style={{
          width: "100%",
          height: "100%",
          display: "flex",
          flexDirection: "column",
          alignItems: "center",
          justifyContent: "center",
          backgroundColor: "#0a0a0a",
          gap: "24px",
        }}
      >
        {avatarUrl ? (
          <img
            src={avatarUrl}
            alt=""
            width={128}
            height={128}
            style={{ borderRadius: "50%" }}
          />
        ) : (
          <div
            style={{
              width: 128,
              height: 128,
              borderRadius: "50%",
              backgroundColor: "#262626",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              color: "#a3a3a3",
              fontSize: 48,
              fontFamily: "Geist",
            }}
          >
            {(user?.first_name?.[0] ?? username[0] ?? "").toUpperCase()}
          </div>
        )}
        <div
          style={{
            display: "flex",
            flexDirection: "column",
            alignItems: "center",
            gap: "8px",
          }}
        >
          {fullName && (
            <span
              style={{
                color: "#ffffff",
                fontSize: 48,
                fontFamily: "Geist",
              }}
            >
              {fullName}
            </span>
          )}
          <span
            style={{
              color: fullName ? "#a3a3a3" : "#ffffff",
              fontSize: fullName ? 32 : 48,
              fontFamily: "Geist",
            }}
          >
            {username}
          </span>
        </div>
        <span
          style={{
            color: "#525252",
            fontSize: 24,
            fontFamily: "Geist",
          }}
        >
          on Jutsu
        </span>
      </div>
    ),
    {
      ...size,
      fonts: [
        {
          name: "Geist",
          data: geistFont,
          style: "normal",
          weight: 600,
        },
      ],
    },
  );
}
