"use client";

import { File } from "@pierre/diffs/react";
import ReactMarkdown from "react-markdown";
import { isInlineCode } from "react-shiki";
import remarkGfm from "remark-gfm";
import { registerThemes } from "@/lib/diff-registry";
import { cn } from "@/lib/utils";
import { Badge } from "./badge";
import { CopyButton } from "./copy-button";

registerThemes();

interface MarkdownProps {
  children: string;
  className?: string;
}

export function Markdown({ children, className }: MarkdownProps) {
  return (
    <div className={cn("flex flex-col", className)}>
      <ReactMarkdown
        remarkPlugins={[remarkGfm]}
        components={{
          pre({ children }) {
            return <>{children}</>;
          },
          code({ className, children: codeChildren, node }) {
            const code = String(codeChildren).trim();
            const match = className?.match(/language-(\w+)/);
            const language = match?.[1] ?? "text";
            const isInline = node ? isInlineCode(node) : !match;

            if (!isInline) {
              const fileName = `code.${language === "text" ? "txt" : language}`;
              return (
                <div className="my-2 overflow-hidden rounded-xl">
                  <File
                    file={{ name: fileName, contents: code }}
                    renderHeaderMetadata={({ contents }) => (
                      <CopyButton className="-mr-2" value={contents} />
                    )}
                    options={{
                      theme: {
                        dark: "tokyo-night",
                        light: "tokyo-night-light",
                      },
                    }}
                  />
                </div>
              );
            }

            return (
              <Badge variant="secondary" render={<code>{codeChildren}</code>} />
            );
          },
          p({ children }) {
            return <p className="inline-block font-sans">{children}</p>;
          },
          a({ href, children }) {
            return (
              <a
                href={href}
                className="font-sans text-primary underline hover:no-underline"
                target="_blank"
                rel="noopener noreferrer"
              >
                {children}
              </a>
            );
          },
          ul({ children }) {
            return (
              <ul className="mb-2 list-disc pl-4 font-sans last:mb-0">
                {children}
              </ul>
            );
          },
          ol({ children }) {
            return (
              <ol className="mb-2 list-decimal pl-4 font-sans last:mb-0">
                {children}
              </ol>
            );
          },
          li({ children }) {
            return <li className="mb-1">{children}</li>;
          },
          blockquote({ children }) {
            return (
              <blockquote className="mb-2 border-muted-foreground/30 border-l-2 pl-3 font-sans text-muted-foreground italic last:mb-0">
                {children}
              </blockquote>
            );
          },
          strong({ children }) {
            return (
              <strong className="font-sans font-semibold">{children}</strong>
            );
          },
          em({ children }) {
            return <em className="font-sans italic">{children}</em>;
          },
          hr() {
            return <hr className="my-4 border-border" />;
          },
          h1({ children }) {
            return (
              <h2 className="mb-2 font-sans font-semibold text-lg">
                {children}
              </h2>
            );
          },
          h2({ children }) {
            return (
              <h2 className="mb-2 font-sans font-semibold text-base">
                {children}
              </h2>
            );
          },
          h3({ children }) {
            return (
              <h3 className="mb-2 font-medium font-sans text-sm">{children}</h3>
            );
          },
        }}
      >
        {children}
      </ReactMarkdown>
    </div>
  );
}
