"use client";

import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useMemo,
  useRef,
  useState,
} from "react";
import { useTheme } from "next-themes";
import {
  createHighlighter,
  type BundledLanguage,
  type Highlighter,
  type ThemedToken,
} from "shiki";

const LINE_HEIGHT = 20;
const OVERSCAN = 50;

// Module-level highlighter singleton
let highlighterPromise: Promise<Highlighter> | null = null;

function getHighlighterInstance(): Promise<Highlighter> {
  if (!highlighterPromise) {
    highlighterPromise = createHighlighter({
      themes: [
        import("@/lib/themes/tokyo-night.json") as never,
        import("@/lib/themes/tokyo-night-light.json") as never,
      ],
      langs: [],
    });
  }
  return highlighterPromise;
}

// Module-level token cache: filePath:theme:lineStart-lineEnd -> tokens per line
const tokenCache = new Map<string, ThemedToken[][]>();

interface VirtualFileViewerProps {
  lines: string[];
  lang: string;
  fileName: string;
}

export default function VirtualFileViewer({
  lines,
  lang,
  fileName,
}: VirtualFileViewerProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const [scrollTop, setScrollTop] = useState(0);
  const [containerHeight, setContainerHeight] = useState(0);
  const { resolvedTheme } = useTheme();

  const themeName =
    resolvedTheme === "light" ? "tokyo-night-light" : "tokyo-night";
  const totalHeight = lines.length * LINE_HEIGHT;

  // Compute visible range
  const startLine = Math.max(0, Math.floor(scrollTop / LINE_HEIGHT) - OVERSCAN);
  const endLine = Math.min(
    lines.length,
    Math.ceil((scrollTop + containerHeight) / LINE_HEIGHT) + OVERSCAN,
  );

  // Measure container on mount and resize
  useLayoutEffect(() => {
    const container = containerRef.current;
    if (!container) return;

    const observer = new ResizeObserver((entries) => {
      for (const entry of entries) {
        setContainerHeight(entry.contentRect.height);
      }
    });
    observer.observe(container);
    setContainerHeight(container.clientHeight);
    return () => observer.disconnect();
  }, []);

  const handleScroll = useCallback((e: React.UIEvent<HTMLDivElement>) => {
    setScrollTop(e.currentTarget.scrollTop);
  }, []);

  // Highlighted tokens state for visible lines
  const [highlightedTokens, setHighlightedTokens] = useState<
    Map<number, ThemedToken[]>
  >(new Map());

  // Highlight visible lines on-demand
  useEffect(() => {
    if (endLine <= startLine) return;

    let cancelled = false;

    async function highlight() {
      const highlighter = await getHighlighterInstance();

      // Load language if needed
      const loadedLangs = highlighter.getLoadedLanguages();
      const targetLang = lang.toLowerCase();
      if (targetLang && !loadedLangs.includes(targetLang)) {
        try {
          await highlighter.loadLanguage(targetLang as never);
        } catch {
          // Language not supported, fall back to plaintext
        }
      }

      if (cancelled) return;

      const cacheKey = `${fileName}:${themeName}:${startLine}-${endLine}`;
      let lineTokens = tokenCache.get(cacheKey);

      if (!lineTokens) {
        const visibleCode = lines.slice(startLine, endLine).join("\n");
        const loadedAfter = highlighter.getLoadedLanguages();
        const useLang = (
          loadedAfter.includes(targetLang) ? targetLang : "plaintext"
        ) as BundledLanguage;

        try {
          const result = highlighter.codeToTokensBase(visibleCode, {
            lang: useLang,
            theme: themeName as never,
          });
          lineTokens = result;
          tokenCache.set(cacheKey, lineTokens);
        } catch {
          // Fallback: no highlighting
          return;
        }
      }

      if (cancelled) return;

      const newTokens = new Map<number, ThemedToken[]>();
      for (let i = 0; i < lineTokens.length; i++) {
        const tokens = lineTokens[i];
        if (tokens) newTokens.set(startLine + i, tokens);
      }
      setHighlightedTokens(newTokens);
    }

    // Use requestIdleCallback to avoid blocking scroll
    if (typeof window !== "undefined" && "requestIdleCallback" in window) {
      const id = requestIdleCallback(() => highlight());
      return () => {
        cancelled = true;
        cancelIdleCallback(id);
      };
    }
    highlight();
    return () => {
      cancelled = true;
    };
  }, [startLine, endLine, lang, themeName, fileName, lines]);

  // Build visible lines
  const visibleLines = useMemo(() => {
    const result: React.ReactElement[] = [];

    for (let i = startLine; i < endLine; i++) {
      const tokens = highlightedTokens.get(i);
      const lineNum = i + 1;

      result.push(
        <div
          key={i}
          data-line=""
          style={{
            position: "absolute",
            top: i * LINE_HEIGHT,
            left: 0,
            right: 0,
            height: LINE_HEIGHT,
            display: "flex",
            lineHeight: `${LINE_HEIGHT}px`,
            fontSize: "13px",
            fontFamily: "var(--font-geist-mono)",
          }}
        >
          <div
            data-column-number=""
            style={{
              width: "4rem",
              minWidth: "4rem",
              textAlign: "right",
              paddingRight: "1rem",
              userSelect: "none",
              color: "var(--color-muted-foreground)",
              opacity: 0.5,
            }}
          >
            <span data-line-number-content="">{lineNum}</span>
          </div>
          <div
            data-column-content=""
            style={{
              flex: 1,
              whiteSpace: "pre",
              overflow: "hidden",
              paddingRight: "1rem",
            }}
          >
            {tokens ? (
              tokens.map((token, j) => (
                <span
                  key={j}
                  style={{
                    color: token.color,
                    fontWeight: 600,
                    fontStyle: token.fontStyle === 1 ? "italic" : undefined,
                  }}
                >
                  {token.content}
                </span>
              ))
            ) : (
              <span>{lines[i]}</span>
            )}
          </div>
        </div>,
      );
    }

    return result;
  }, [startLine, endLine, highlightedTokens, lines]);

  return (
    <div
      ref={containerRef}
      onScroll={handleScroll}
      style={{
        height: "100%",
        overflow: "auto",
        position: "relative",
      }}
    >
      <div
        style={{
          height: totalHeight,
          position: "relative",
          willChange: "transform",
        }}
      >
        {visibleLines}
      </div>
    </div>
  );
}
