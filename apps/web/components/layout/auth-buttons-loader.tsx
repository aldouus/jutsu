import { connection } from "next/server";
import { getCachedCurrentUserWithAvatar } from "@/lib/dal/cached";
import { AuthButtons } from "./bottom-bar/items";

export async function AuthButtonsLoader() {
  await connection();

  const user = await getCachedCurrentUserWithAvatar();
  return <AuthButtons user={user} />;
}
