import { cookies } from "next/headers";
import { type NextRequest, NextResponse } from "next/server";

const API_URL = process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";

const MIME_TYPES: Record<string, string> = {
  png: "image/png",
  jpg: "image/jpeg",
  jpeg: "image/jpeg",
  gif: "image/gif",
  svg: "image/svg+xml",
  webp: "image/webp",
  ico: "image/x-icon",
  bmp: "image/bmp",
  avif: "image/avif",
};

function getMimeType(path: string): string | null {
  const ext = path.split(".").pop()?.toLowerCase();
  return ext ? (MIME_TYPES[ext] ?? null) : null;
}

export async function GET(request: NextRequest) {
  const { searchParams } = new URL(request.url);
  const repositoryId = searchParams.get("repository_id");
  const bookmarkId = searchParams.get("bookmark_id");
  const path = searchParams.get("path");
  const maxBytes = searchParams.get("max_bytes");

  if (!repositoryId || !bookmarkId || !path) {
    return NextResponse.json(
      { error: "repository_id, bookmark_id, and path are required" },
      { status: 400 },
    );
  }

  const cookieStore = await cookies();
  const accessToken = cookieStore.get("jutsu-access-token")?.value;

  const headers: HeadersInit = {};
  if (accessToken) {
    headers.Authorization = `Bearer ${accessToken}`;
  }

  try {
    const backendUrl = new URL(`${API_URL}/files/content`);
    backendUrl.searchParams.set("repository_id", repositoryId);
    backendUrl.searchParams.set("bookmark_id", bookmarkId);
    backendUrl.searchParams.set("path", path);
    if (maxBytes) {
      backendUrl.searchParams.set("max_bytes", maxBytes);
    }

    const response = await fetch(backendUrl.toString(), {
      headers,
    });

    if (!response.ok) {
      const errorData = await response.json().catch(() => ({}));
      return NextResponse.json(
        { error: errorData.error || "Failed to fetch file content" },
        { status: response.status },
      );
    }

    const fileSize = response.headers.get("x-file-size");
    const truncated = response.headers.get("x-content-truncated");

    const mimeType = getMimeType(path);

    if (mimeType) {
      const buffer = await response.arrayBuffer();
      const respHeaders: Record<string, string> = {
        "Content-Type": mimeType,
        "Cache-Control": "public, max-age=31536000, immutable",
      };
      if (fileSize) respHeaders["X-File-Size"] = fileSize;
      if (truncated) respHeaders["X-Content-Truncated"] = truncated;
      return new NextResponse(buffer, { status: 200, headers: respHeaders });
    }

    const content = await response.text();
    const respHeaders: Record<string, string> = {
      "Content-Type": "text/plain; charset=utf-8",
    };
    if (fileSize) respHeaders["X-File-Size"] = fileSize;
    if (truncated) respHeaders["X-Content-Truncated"] = truncated;
    return new NextResponse(content, { status: 200, headers: respHeaders });
  } catch (error) {
    console.error("Error fetching file content:", error);
    return NextResponse.json(
      { error: "Internal server error" },
      { status: 500 },
    );
  }
}
