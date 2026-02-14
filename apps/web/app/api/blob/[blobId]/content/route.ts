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

function getMimeType(filename: string | null): string | null {
  if (!filename) return null;
  const ext = filename.split(".").pop()?.toLowerCase();
  return ext ? (MIME_TYPES[ext] ?? null) : null;
}

export async function GET(
  request: NextRequest,
  { params }: { params: Promise<{ blobId: string }> },
) {
  const { blobId } = await params;
  const filename = request.nextUrl.searchParams.get("filename");

  const cookieStore = await cookies();
  const accessToken = cookieStore.get("jutsu-access-token")?.value;

  const headers: HeadersInit = {};
  if (accessToken) {
    headers.Authorization = `Bearer ${accessToken}`;
  }

  try {
    const response = await fetch(`${API_URL}/blobs/${blobId}/content`, {
      headers,
    });

    if (!response.ok) {
      return NextResponse.json(
        { error: "Failed to fetch blob content" },
        { status: response.status },
      );
    }

    const mimeType = getMimeType(filename);

    if (mimeType) {
      const buffer = await response.arrayBuffer();
      return new NextResponse(buffer, {
        status: 200,
        headers: {
          "Content-Type": mimeType,
          "Cache-Control": "public, max-age=31536000, immutable",
        },
      });
    }

    const content = await response.text();
    return new NextResponse(content, {
      status: 200,
      headers: {
        "Content-Type": "text/plain; charset=utf-8",
      },
    });
  } catch (error) {
    console.error("Error fetching blob content:", error);
    return NextResponse.json(
      { error: "Internal server error" },
      { status: 500 },
    );
  }
}
