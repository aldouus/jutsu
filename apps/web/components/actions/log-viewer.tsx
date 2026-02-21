"use client";

import { useEffect, useRef, useState, useCallback } from "react";
import dynamic from "next/dynamic";
import { fetchTaskLogsAction } from "@/lib/dal/repos/actions-server-actions";

const AnsiRenderer = dynamic(
  () => import("./ansi-renderer").then((m) => m.AnsiRenderer),
  { ssr: false },
);

interface LogLine {
  line_number: number;
  timestamp?: string;
  content: string;
}

interface LogViewerProps {
  taskId: string;
  isActive: boolean;
  scrollToLine?: number;
  initialLogs?: LogLine[];
}

export function LogViewer({
  taskId,
  isActive,
  scrollToLine,
  initialLogs = [],
}: LogViewerProps) {
  const [logs, setLogs] = useState<LogLine[]>(initialLogs);
  const [autoScroll, setAutoScroll] = useState(true);
  const containerRef = useRef<HTMLDivElement>(null);
  const lastLineRef = useRef(0);
  const lineRefs = useRef<Map<number, HTMLDivElement>>(new Map());

  const setLineRef = useCallback(
    (lineNumber: number, el: HTMLDivElement | null) => {
      if (el) {
        lineRefs.current.set(lineNumber, el);
      } else {
        lineRefs.current.delete(lineNumber);
      }
    },
    [],
  );

  const fetchLogs = async () => {
    const result = await fetchTaskLogsAction(taskId, lastLineRef.current);
    if (result.error || !result.data) return;

    const newLogs = result.data;
    if (newLogs.length > 0) {
      setLogs((prev) => [...prev, ...newLogs]);
      let maxLine = 0;
      for (const l of newLogs) {
        if (l.line_number > maxLine) maxLine = l.line_number;
      }
      lastLineRef.current = maxLine;
    }
  };

  useEffect(() => {
    lastLineRef.current = 0;
    setLogs([]);
    fetchLogs();
  }, [taskId]);

  useEffect(() => {
    if (!isActive) return;

    const interval = setInterval(fetchLogs, 2000);
    return () => clearInterval(interval);
  }, [taskId, isActive]);

  useEffect(() => {
    if (autoScroll && containerRef.current) {
      containerRef.current.scrollTop = containerRef.current.scrollHeight;
    }
  }, [logs, autoScroll]);

  useEffect(() => {
    if (scrollToLine == null) return;

    const el = lineRefs.current.get(scrollToLine);
    if (el) {
      setAutoScroll(false);
      el.scrollIntoView({ behavior: "smooth", block: "start" });
    }
  }, [scrollToLine]);

  const handleScroll = () => {
    if (!containerRef.current) return;
    const { scrollTop, scrollHeight, clientHeight } = containerRef.current;
    const isAtBottom = scrollHeight - scrollTop - clientHeight < 50;
    setAutoScroll(isAtBottom);
  };

  if (logs.length === 0) {
    return (
      <div className="flex items-center justify-center py-8 text-sm text-neutral-500">
        {isActive ? "Waiting for logs..." : "No logs available"}
      </div>
    );
  }

  return (
    <div
      ref={containerRef}
      onScroll={handleScroll}
      className="max-h-[600px] overflow-auto rounded-lg bg-neutral-950 p-4 font-mono text-xs leading-5 text-neutral-300"
    >
      {logs.map((log) => (
        <div
          key={log.line_number}
          ref={(el) => setLineRef(log.line_number, el)}
          className="flex"
        >
          <span className="mr-4 w-8 shrink-0 select-none text-right text-neutral-600">
            {log.line_number}
          </span>
          <span className="min-w-0 flex-1 whitespace-pre-wrap break-all">
            <AnsiRenderer text={log.content} />
          </span>
        </div>
      ))}
    </div>
  );
}
