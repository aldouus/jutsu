"use client";

import { type DiffFile, generateDiffFile } from "@git-diff-view/file";
import { DiffModeEnum, DiffView } from "@git-diff-view/react";
import { useEffect, useMemo, useState } from "react";
import "@git-diff-view/react/styles/diff-view.css";
import type { FileStatus } from "@/lib/types/change";
import { DiffFileHeader } from "./diff-file-header";

interface DiffViewerProps {
  filePath: string;
  fileStatus: FileStatus;
  oldContent?: string;
  newContent?: string;
}

function getFileLanguage(filePath: string): string {
  const ext = filePath.split(".").pop()?.toLowerCase() ?? "";
  const langMap: Record<string, string> = {
    ts: "typescript",
    tsx: "tsx",
    js: "javascript",
    jsx: "jsx",
    json: "json",
    md: "markdown",
    css: "css",
    scss: "scss",
    html: "html",
    yaml: "yaml",
    yml: "yaml",
    py: "python",
    rb: "ruby",
    go: "go",
    rs: "rust",
    ex: "elixir",
    exs: "elixir",
    sh: "bash",
    sql: "sql",
  };
  return langMap[ext] ?? "text";
}

export function DiffViewer({
  filePath,
  fileStatus,
  oldContent,
  newContent,
}: DiffViewerProps) {
  const [diffFile, setDiffFile] = useState<DiffFile | undefined>(undefined);

  useEffect(() => {
    async function initDiffFile() {
      if (oldContent === undefined && newContent === undefined) {
        setDiffFile(undefined);
        return;
      }

      try {
        const lang = getFileLanguage(filePath);
        const fileName = filePath.split("/").pop() ?? filePath;

        const file = generateDiffFile(
          fileName,
          oldContent ?? "",
          fileName,
          newContent ?? "",
          lang,
          lang,
        );

        file.init();
        file.buildSplitDiffLines();
        file.buildUnifiedDiffLines();

        setDiffFile(file);
      } catch (error) {
        console.error("Failed to generate diff:", error);
        setDiffFile(undefined);
      }
    }

    initDiffFile();
  }, [filePath, oldContent, newContent]);

  const diffViewProps = useMemo(
    () => ({
      diffFile,
      diffViewFontSize: 13,
      diffViewMode: DiffModeEnum.Split,
      diffViewHighlight: true,
      diffViewWrap: false,
    }),
    [diffFile],
  );

  if (!diffFile) {
    return (
      <div className="flex h-full flex-col">
        <DiffFileHeader path={filePath} status={fileStatus} />
        <div className="flex flex-1 items-center justify-center p-8 text-muted-foreground">
          <span>No diff content available</span>
        </div>
      </div>
    );
  }

  return (
    <div className="flex h-full flex-col overflow-hidden">
      <DiffFileHeader path={filePath} status={fileStatus} />
      <div className="flex-1 overflow-auto">
        <DiffView {...diffViewProps} />
      </div>
    </div>
  );
}
