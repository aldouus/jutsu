"use client";

const ANSI_REGEX = /\x1b\[[0-9;]*m/g;

const ANSI_COLORS: Record<number, string> = {
  30: "text-neutral-800 dark:text-neutral-300",
  31: "text-red-500",
  32: "text-green-500",
  33: "text-yellow-500",
  34: "text-blue-500",
  35: "text-purple-500",
  36: "text-cyan-500",
  37: "text-neutral-300",
  90: "text-neutral-500",
  91: "text-red-400",
  92: "text-green-400",
  93: "text-yellow-400",
  94: "text-blue-400",
  95: "text-purple-400",
  96: "text-cyan-400",
  97: "text-neutral-200",
};

interface Segment {
  text: string;
  className?: string;
  bold?: boolean;
}

function parseAnsi(input: string): Segment[] {
  const segments: Segment[] = [];
  let currentClass: string | undefined;
  let bold = false;
  let lastIndex = 0;

  const regex = /\x1b\[([0-9;]*)m/g;
  let match: RegExpExecArray | null;

  while ((match = regex.exec(input)) !== null) {
    if (match.index > lastIndex) {
      segments.push({
        text: input.slice(lastIndex, match.index),
        className: currentClass,
        bold,
      });
    }

    const codes = match[1]!.split(";").map(Number);
    for (const code of codes) {
      if (code === 0) {
        currentClass = undefined;
        bold = false;
      } else if (code === 1) {
        bold = true;
      } else if (ANSI_COLORS[code]) {
        currentClass = ANSI_COLORS[code];
      }
    }

    lastIndex = match.index + match[0].length;
  }

  if (lastIndex < input.length) {
    segments.push({
      text: input.slice(lastIndex),
      className: currentClass,
      bold,
    });
  }

  return segments;
}

export function AnsiRenderer({ text }: { text: string }) {
  if (!ANSI_REGEX.test(text)) {
    return <>{text}</>;
  }

  const segments = parseAnsi(text);

  return (
    <>
      {segments.map((seg, i) => {
        if (!seg.className && !seg.bold) return seg.text;
        return (
          <span
            key={i}
            className={`${seg.className ?? ""} ${seg.bold ? "font-bold" : ""}`}
          >
            {seg.text}
          </span>
        );
      })}
    </>
  );
}
