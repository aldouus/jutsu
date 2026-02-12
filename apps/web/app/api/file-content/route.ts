import { cookies } from "next/headers";
import { type NextRequest, NextResponse } from "next/server";

const API_URL = process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";

export async function GET(request: NextRequest) {
  const { searchParams } = new URL(request.url);
  const repositoryId = searchParams.get("repository_id");
  const bookmarkId = searchParams.get("bookmark_id");
  const path = searchParams.get("path");

  if (!repositoryId || !bookmarkId || !path) {
    return NextResponse.json(
      { error: "repository_id, bookmark_id, and path are required" },
      { status: 400 },
    );
  }

  const cookieStore = await cookies();
  const accessToken = cookieStore.get("access_token")?.value;

  const headers: HeadersInit = {};
  if (accessToken) {
    headers["Authorization"] = `Bearer ${accessToken}`;
  }

  try {
    const backendUrl = new URL(`${API_URL}/files/content`);
    backendUrl.searchParams.set("repository_id", repositoryId);
    backendUrl.searchParams.set("bookmark_id", bookmarkId);
    backendUrl.searchParams.set("path", path);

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

    const content = await response.text();
    return new NextResponse(content, {
      status: 200,
      headers: {
        "Content-Type": "text/plain; charset=utf-8",
      },
    });
  } catch (error) {
    console.error("Error fetching file content:", error);
    return NextResponse.json(
      { error: "Internal server error" },
      { status: 500 },
    );
  }
}
