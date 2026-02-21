"use client";

import {
  Atom,
  type Registry,
  Result,
  useAtomMount,
  useAtomValue,
} from "@effect-atom/atom-react";
import * as Cause from "effect/Cause";
import { Effect } from "effect";

export interface FileContentResult {
  text: string;
  fileSize: number | null;
  truncated: boolean;
}

export const fileContentAtom = Atom.family((url: string) =>
  Atom.keepAlive(
    Atom.make(
      Effect.tryPromise({
        try: async () => {
          const response = await fetch(url);
          if (!response.ok) throw new Error("Failed to fetch file content");
          const text = await response.text();
          const fileSizeHeader = response.headers.get("X-File-Size");
          return {
            text,
            fileSize: fileSizeHeader
              ? Number.parseInt(fileSizeHeader, 10)
              : null,
            truncated:
              response.headers.get("X-Content-Truncated") === "true",
          } satisfies FileContentResult;
        },
        catch: (e) => (e instanceof Error ? e : new Error(String(e))),
      }),
    ),
  ),
);

const noopAtom: Atom.Atom<Result.Result<FileContentResult, Error>> =
  Atom.readable(() => Result.initial<FileContentResult, Error>());

export function useFileContent(url: string | null) {
  const atom = url ? fileContentAtom(url) : noopAtom;
  useAtomMount(atom);
  const result = useAtomValue(atom);

  if (result._tag === "Success") {
    return { data: result.value, error: undefined, isLoading: result.waiting };
  }

  if (result._tag === "Failure") {
    const err = Cause.squash(result.cause);
    return {
      data: undefined,
      error: err instanceof Error ? err : new Error(String(err)),
      isLoading: false,
    };
  }

  return { data: undefined, error: undefined, isLoading: !!url };
}

export function preloadFileContent(
  url: string,
  registry: Registry.Registry,
) {
  registry.mount(fileContentAtom(url));
}
