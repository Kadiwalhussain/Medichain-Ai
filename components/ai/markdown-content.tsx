"use client";

import ReactMarkdown from "react-markdown";
import remarkGfm from "remark-gfm";
import rehypeSanitize from "rehype-sanitize";

import { cn } from "@/lib/utils";

/**
 * Safe Markdown renderer for AI responses (chat, summaries, briefs).
 * Supports GFM: headings, lists, bold/italic, tables, code, links.
 */
export function MarkdownContent({
  content,
  className,
  compact,
}: {
  content: string;
  className?: string;
  /** Tighter spacing for chat bubbles */
  compact?: boolean;
}) {
  if (!content?.trim()) return null;

  return (
    <div
      className={cn(
        "markdown-body max-w-none text-sm leading-relaxed text-foreground",
        compact ? "space-y-1.5" : "space-y-3",
        className
      )}
    >
      <ReactMarkdown
        remarkPlugins={[remarkGfm]}
        rehypePlugins={[rehypeSanitize]}
        components={{
          h1: ({ children }) => (
            <h3 className="text-base font-bold tracking-tight text-foreground first:mt-0">
              {children}
            </h3>
          ),
          h2: ({ children }) => (
            <h4 className="text-sm font-bold tracking-tight text-foreground first:mt-0">
              {children}
            </h4>
          ),
          h3: ({ children }) => (
            <h5 className="text-sm font-semibold text-foreground first:mt-0">
              {children}
            </h5>
          ),
          p: ({ children }) => (
            <p className="text-sm leading-relaxed text-foreground/95 last:mb-0">
              {children}
            </p>
          ),
          ul: ({ children }) => (
            <ul className="my-2 list-disc space-y-1 pl-5 text-sm marker:text-primary">
              {children}
            </ul>
          ),
          ol: ({ children }) => (
            <ol className="my-2 list-decimal space-y-1 pl-5 text-sm marker:text-primary">
              {children}
            </ol>
          ),
          li: ({ children }) => (
            <li className="leading-relaxed text-foreground/95">{children}</li>
          ),
          strong: ({ children }) => (
            <strong className="font-semibold text-foreground">{children}</strong>
          ),
          em: ({ children }) => (
            <em className="italic text-foreground/90">{children}</em>
          ),
          a: ({ href, children }) => (
            <a
              href={href}
              target="_blank"
              rel="noopener noreferrer"
              className="font-medium text-primary underline underline-offset-2 hover:text-primary/80"
            >
              {children}
            </a>
          ),
          code: ({ className: codeClass, children }) => {
            const isBlock = Boolean(codeClass?.includes("language-"));
            if (isBlock) {
              return (
                <code className="block overflow-x-auto rounded-lg bg-muted px-3 py-2 font-mono text-xs leading-relaxed text-foreground">
                  {children}
                </code>
              );
            }
            return (
              <code className="rounded-md bg-muted px-1.5 py-0.5 font-mono text-[0.85em] text-primary">
                {children}
              </code>
            );
          },
          pre: ({ children }) => (
            <pre className="my-2 overflow-x-auto rounded-xl border border-border/60 bg-muted/50 p-0">
              {children}
            </pre>
          ),
          blockquote: ({ children }) => (
            <blockquote className="my-2 border-l-2 border-primary/40 pl-3 text-sm italic text-muted-foreground">
              {children}
            </blockquote>
          ),
          table: ({ children }) => (
            <div className="my-2 overflow-x-auto rounded-lg border border-border/60">
              <table className="w-full min-w-[280px] border-collapse text-left text-xs">
                {children}
              </table>
            </div>
          ),
          thead: ({ children }) => (
            <thead className="bg-muted/60 text-muted-foreground">{children}</thead>
          ),
          th: ({ children }) => (
            <th className="border-b border-border/60 px-3 py-2 font-semibold">
              {children}
            </th>
          ),
          td: ({ children }) => (
            <td className="border-b border-border/40 px-3 py-2 align-top">
              {children}
            </td>
          ),
          hr: () => <hr className="my-3 border-border/60" />,
        }}
      >
        {content}
      </ReactMarkdown>
    </div>
  );
}
