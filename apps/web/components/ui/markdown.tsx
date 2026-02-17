"use client";

import { File } from "@pierre/diffs/react";
import { useMemo } from "react";
import type { Components } from "react-markdown";
import ReactMarkdown from "react-markdown";
import { isInlineCode } from "react-shiki";
import rehypeSanitize, { defaultSchema } from "rehype-sanitize";
import remarkGfm from "remark-gfm";
import { registerThemes } from "@/lib/diff-registry";
import { Badge } from "./badge";
import { CopyButton } from "./copy-button";

registerThemes();

const sanitizeSchema = {
  ...defaultSchema,
  attributes: {
    ...defaultSchema.attributes,
    code: [...(defaultSchema.attributes?.code ?? []), "className"],
    input: [...(defaultSchema.attributes?.input ?? []), "checked", "disabled"],
  },
};

export interface MarkdownRepoContext {
  repositoryId: string;
  bookmarkId: string;
  basePath?: string;
}

interface MarkdownProps {
  children: string;
  className?: string;
  repoContext?: MarkdownRepoContext;
}

function resolveRelativePath(basePath: string, relativeSrc: string): string {
  const base = basePath.split("/").slice(0, -1);

  for (const segment of relativeSrc.split("/")) {
    if (segment === "..") {
      base.pop();
    } else if (segment !== "." && segment !== "") {
      base.push(segment);
    }
  }

  return base.join("/");
}

function buildImageUrl(src: string, repoContext: MarkdownRepoContext): string {
  if (src.startsWith("http://") || src.startsWith("https://")) {
    return src;
  }
  if (src.startsWith("data:")) {
    return src;
  }

  const resolvedPath = repoContext.basePath
    ? resolveRelativePath(repoContext.basePath, src)
    : src.replace(/^\.\//, "");

  const params = new URLSearchParams({
    repository_id: repoContext.repositoryId,
    bookmark_id: repoContext.bookmarkId,
    path: resolvedPath,
  });

  return `/api/files/content?${params}`;
}

function makeComponents(repoContext?: MarkdownRepoContext): Components {
  return {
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
          <div className="my-3 overflow-hidden rounded-xl">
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

      return <Badge variant="secondary" render={<code>{codeChildren}</code>} />;
    },
    img({ src, alt }) {
      const srcStr = typeof src === "string" ? src : undefined;
      const resolvedSrc =
        srcStr && repoContext ? buildImageUrl(srcStr, repoContext) : srcStr;

      return (
        // biome-ignore lint/performance/noImgElement: markdown content images
        <img
          src={resolvedSrc}
          alt={alt ?? ""}
          className="max-w-full rounded"
          loading="lazy"
        />
      );
    },
    a({ href, children }) {
      return (
        <a href={href} target="_blank" rel="noopener noreferrer">
          {children}
        </a>
      );
    },
    input({ checked, disabled, ...rest }) {
      return (
        <input
          type="checkbox"
          checked={checked}
          disabled={disabled}
          readOnly
          className="mr-1.5 rounded"
          {...rest}
        />
      );
    },
  };
}

export function Markdown({ children, className, repoContext }: MarkdownProps) {
  const components = useMemo(() => makeComponents(repoContext), [repoContext]);

  return (
    <div className={className ? `markdown-body ${className}` : "markdown-body"}>
      <ReactMarkdown
        remarkPlugins={[remarkGfm]}
        rehypePlugins={[[rehypeSanitize, sanitizeSchema]]}
        components={components}
      >
        {children}
      </ReactMarkdown>
    </div>
  );
}
