import { type ClassValue, clsx } from "clsx";
import { twMerge } from "tailwind-merge";

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs));
}

export function getInitials(
  firstName?: string,
  lastName?: string,
  fallback = "?",
) {
  return (
    `${firstName?.[0]?.toUpperCase()}${lastName?.[0]?.toUpperCase()}` ||
    fallback
  );
}
