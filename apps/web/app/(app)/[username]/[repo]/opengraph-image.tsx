import { ImageResponse } from "next/og";
import { Effect } from "effect";
import {
  getCachedUserByUsername,
  resolveRepositoryBySlug,
} from "@/lib/dal/cached";

export const alt = "Repository";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

export default async function OGImage({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
  const { username, repo } = await params;

  const [{ data: repository }, { data: owner }] = await Promise.all([
    resolveRepositoryBySlug(username, repo),
    getCachedUserByUsername(username),
  ]);

  const avatarUrl = owner?.avatar_urls?.["512"] ?? owner?.avatar_urls?.["64"];
  const description = repository?.description;
  const starsCount = (repository as { stars_count?: number })?.stars_count ?? 0;
  const visibility = repository?.visibility ?? "public";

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
          justifyContent: "center",
          padding: "80px",
          backgroundColor: "#0a0a0a",
          gap: "32px",
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: "20px" }}>
          {avatarUrl ? (
            <img
              src={avatarUrl}
              alt=""
              width={64}
              height={64}
              style={{ borderRadius: "50%" }}
            />
          ) : (
            <div
              style={{
                width: 64,
                height: 64,
                borderRadius: "50%",
                backgroundColor: "#262626",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                color: "#a3a3a3",
                fontSize: 28,
                fontFamily: "Geist",
              }}
            >
              {(username[0] ?? "").toUpperCase()}
            </div>
          )}
          <span
            style={{
              color: "#ffffff",
              fontSize: 48,
              fontFamily: "Geist",
            }}
          >
            {username}/{repo}
          </span>
        </div>

        {description && (
          <span
            style={{
              color: "#a3a3a3",
              fontSize: 28,
              fontFamily: "Geist",
              lineClamp: 2,
              overflow: "hidden",
            }}
          >
            {description}
          </span>
        )}

        <div style={{ display: "flex", alignItems: "center", gap: "24px" }}>
          <span
            style={{
              color: "#a3a3a3",
              fontSize: 22,
              fontFamily: "Geist",
            }}
          >
            {starsCount} {starsCount === 1 ? "star" : "stars"}
          </span>
          <span
            style={{
              color: "#a3a3a3",
              fontSize: 18,
              fontFamily: "Geist",
              padding: "4px 12px",
              border: "1px solid #404040",
              borderRadius: "9999px",
            }}
          >
            {visibility}
          </span>
        </div>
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
