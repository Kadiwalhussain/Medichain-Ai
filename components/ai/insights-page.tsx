"use client";

import * as React from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { Brain, Loader2, Send, Sparkles } from "lucide-react";

import { AiDisclaimer } from "@/components/ai/ai-disclaimer";
import { AnalysisResults } from "@/components/ai/analysis-results";
import { MarkdownContent } from "@/components/ai/markdown-content";
import { Button } from "@/components/ui/button";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { SAMPLE_LAB_REPORT } from "@/lib/ai/sample-lab";
import { cn } from "@/lib/utils";
import type {
  AiInsightDetail,
  AiInsightListItem,
  ReportAnalysis,
} from "@/types/ai";

type ChatMessage = { role: "user" | "assistant"; content: string };

async function fetchInsightsList(): Promise<AiInsightListItem[]> {
  const res = await fetch("/api/ai/insights");
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || "Failed to load");
  return data.insights || [];
}

export function InsightsPageClient() {
  const queryClient = useQueryClient();
  const {
    data: insights = [],
    isLoading: loadingList,
    refetch: loadList,
  } = useQuery({
    queryKey: ["insights"],
    queryFn: fetchInsightsList,
    staleTime: 20_000,
  });

  const [selectedId, setSelectedId] = React.useState<string | null>(null);
  const [detail, setDetail] = React.useState<AiInsightDetail | null>(null);
  const [loadingDetail, setLoadingDetail] = React.useState(false);
  const [chat, setChat] = React.useState<ChatMessage[]>([]);
  const [question, setQuestion] = React.useState("");
  const [streaming, setStreaming] = React.useState(false);
  const [demoRunning, setDemoRunning] = React.useState(false);
  const chatEndRef = React.useRef<HTMLDivElement>(null);

  React.useEffect(() => {
    if (!selectedId && insights[0]) {
      setSelectedId(insights[0].id);
    }
  }, [insights, selectedId]);

  React.useEffect(() => {
    if (!selectedId) {
      setDetail(null);
      return;
    }
    let cancelled = false;
    setLoadingDetail(true);
    setChat([]);
    (async () => {
      try {
        const res = await fetch(`/api/ai/insights/${selectedId}`);
        const data = await res.json();
        if (!cancelled && res.ok) {
          setDetail(data.insight);
        }
      } finally {
        if (!cancelled) setLoadingDetail(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [selectedId]);

  React.useEffect(() => {
    chatEndRef.current?.scrollIntoView({ behavior: "smooth" });
  }, [chat, streaming]);

  async function runSampleAnalysis() {
    setDemoRunning(true);
    try {
      const res = await fetch("/api/ai/analyze-report", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          text: SAMPLE_LAB_REPORT,
          title: "Sample comprehensive metabolic & lipid panel",
          recordType: "lab",
          persist: true,
        }),
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || "Failed");
      await queryClient.invalidateQueries({ queryKey: ["insights"] });
      await loadList();
      if (data.insightId) setSelectedId(data.insightId);
    } catch (e) {
      console.error(e);
    } finally {
      setDemoRunning(false);
    }
  }

  async function sendFollowUp(e?: React.FormEvent) {
    e?.preventDefault();
    if (!selectedId || !question.trim() || streaming) return;

    const q = question.trim();
    setQuestion("");
    setChat((c) => [...c, { role: "user", content: q }]);
    setStreaming(true);
    setChat((c) => [...c, { role: "assistant", content: "" }]);

    try {
      const res = await fetch("/api/ai/chat", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ insightId: selectedId, question: q }),
      });

      if (!res.ok || !res.body) {
        throw new Error("Chat failed");
      }

      const reader = res.body.getReader();
      const decoder = new TextDecoder();
      let buffer = "";

      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        buffer += decoder.decode(value, { stream: true });
        const parts = buffer.split("\n\n");
        buffer = parts.pop() || "";

        for (const part of parts) {
          const line = part
            .split("\n")
            .find((l) => l.startsWith("data: "));
          if (!line) continue;
          const json = line.slice(6);
          try {
            const evt = JSON.parse(json) as {
              text?: string;
              done?: boolean;
              error?: string;
            };
            if (evt.error) {
              setChat((c) => {
                const next = [...c];
                const last = next[next.length - 1];
                if (last?.role === "assistant") {
                  next[next.length - 1] = {
                    role: "assistant",
                    content: evt.error || "Error",
                  };
                }
                return next;
              });
            } else if (evt.text) {
              setChat((c) => {
                const next = [...c];
                const last = next[next.length - 1];
                if (last?.role === "assistant") {
                  next[next.length - 1] = {
                    role: "assistant",
                    content: last.content + evt.text,
                  };
                }
                return next;
              });
            }
          } catch {
            /* ignore partial */
          }
        }
      }
    } catch {
      setChat((c) => {
        const next = [...c];
        const last = next[next.length - 1];
        if (last?.role === "assistant" && !last.content) {
          next[next.length - 1] = {
            role: "assistant",
            content: "Sorry — the follow-up stream failed. Please try again.",
          };
        }
        return next;
      });
    } finally {
      setStreaming(false);
    }
  }

  const analysisFromDetail: ReportAnalysis | null = detail
    ? {
        summary: detail.summary,
        flaggedValues: detail.flaggedValues,
        questionsForDoctor: detail.questionsForDoctor,
        model: detail.model,
        analyzedAt: detail.createdAt,
      }
    : null;

  return (
    <div className="space-y-6">
      <div className="flex flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
        <div>
          <h2 className="text-2xl font-bold tracking-tight sm:text-3xl">
            AI insights
          </h2>
          <p className="mt-1 text-sm text-muted-foreground">
            Educational summaries across your records. Analysis runs only
            on demand.
          </p>
        </div>
        <Button
          onClick={runSampleAnalysis}
          disabled={demoRunning}
          variant="outline"
          className="shrink-0"
        >
          {demoRunning ? (
            <Loader2 className="h-4 w-4 animate-spin" />
          ) : (
            <Sparkles className="h-4 w-4" />
          )}
          Analyze sample lab
        </Button>
      </div>

      <AiDisclaimer />

      <div className="grid gap-6 lg:grid-cols-5">
        {/* List */}
        <Card className="border-border/50 bg-card/60 shadow-soft lg:col-span-2">
          <CardHeader className="pb-3">
            <CardTitle className="text-base">Recent insights</CardTitle>
            <CardDescription className="text-xs">
              Saved Mistral / demo analyses
            </CardDescription>
          </CardHeader>
          <CardContent className="space-y-2">
            {loadingList ? (
              <div className="flex justify-center py-10">
                <Loader2 className="h-6 w-6 animate-spin text-primary" />
              </div>
            ) : insights.length === 0 ? (
              <div className="rounded-soft border border-dashed border-border/70 px-4 py-10 text-center">
                <Brain className="mx-auto h-8 w-8 text-muted-foreground" />
                <p className="mt-2 text-sm font-medium">No insights yet</p>
                <p className="mt-1 text-xs text-muted-foreground">
                  Open a record and use the AI Insight tab, or run the sample
                  lab analysis.
                </p>
              </div>
            ) : (
              insights.map((item) => (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => setSelectedId(item.id)}
                  className={cn(
                    "w-full rounded-soft border p-3 text-left transition-colors",
                    selectedId === item.id
                      ? "border-primary bg-primary/5"
                      : "border-border/60 hover:bg-muted/50"
                  )}
                >
                  <p className="truncate text-sm font-semibold">
                    {item.recordTitle}
                  </p>
                  <p className="mt-0.5 line-clamp-2 text-xs text-muted-foreground">
                    {item.summary
                      .replace(/[#*_`>~\[\]]/g, "")
                      .replace(/\s+/g, " ")
                      .trim()}
                  </p>
                  <p className="mt-1.5 text-[10px] text-muted-foreground">
                    {item.flaggedCount} flagged ·{" "}
                    {new Date(item.createdAt).toLocaleDateString()}
                  </p>
                </button>
              ))
            )}
          </CardContent>
        </Card>

        {/* Detail + chat */}
        <div className="space-y-4 lg:col-span-3">
          {loadingDetail ? (
            <div className="flex justify-center py-16">
              <Loader2 className="h-8 w-8 animate-spin text-primary" />
            </div>
          ) : analysisFromDetail ? (
            <>
              <AnalysisResults
                analysis={analysisFromDetail}
                showDisclaimer
              />

              <Card className="border-border/50 bg-card/70 shadow-soft">
                <CardHeader className="pb-2">
                  <CardTitle className="text-base">
                    Ask a clarifying question
                  </CardTitle>
                  <CardDescription className="text-xs">
                    Streams a follow-up answer about this insight only —
                    still not medical advice.
                  </CardDescription>
                </CardHeader>
                <CardContent className="space-y-3">
                  <AiDisclaimer compact />

                  <div className="max-h-64 space-y-2 overflow-y-auto rounded-soft border border-border/50 bg-muted/20 p-3">
                    {chat.length === 0 && (
                      <p className="text-xs text-muted-foreground">
                        Example: “What does a high LDL mean in plain English?”
                      </p>
                    )}
                    {chat.map((m, i) => (
                      <div
                        key={i}
                        className={cn(
                          "rounded-soft px-3 py-2 text-sm",
                          m.role === "user"
                            ? "ml-6 bg-primary text-primary-foreground"
                            : "mr-6 border border-border/60 bg-background"
                        )}
                      >
                        {!m.content &&
                        streaming &&
                        i === chat.length - 1 ? (
                          <span className="inline-flex items-center gap-1 text-muted-foreground">
                            <Loader2 className="h-3 w-3 animate-spin" />
                            Thinking…
                          </span>
                        ) : m.role === "assistant" ? (
                          <MarkdownContent
                            content={m.content}
                            compact
                            className="[&_p]:text-inherit [&_li]:text-inherit [&_strong]:text-inherit"
                          />
                        ) : (
                          <p className="whitespace-pre-wrap leading-relaxed">
                            {m.content}
                          </p>
                        )}
                      </div>
                    ))}
                    <div ref={chatEndRef} />
                  </div>

                  <form onSubmit={sendFollowUp} className="flex gap-2">
                    <Input
                      value={question}
                      onChange={(e) => setQuestion(e.target.value)}
                      placeholder="Ask about this report…"
                      disabled={streaming}
                      className="flex-1"
                    />
                    <Button type="submit" disabled={streaming || !question.trim()}>
                      {streaming ? (
                        <Loader2 className="h-4 w-4 animate-spin" />
                      ) : (
                        <Send className="h-4 w-4" />
                      )}
                    </Button>
                  </form>
                </CardContent>
              </Card>
            </>
          ) : (
            <Card className="border-dashed border-border/70 bg-card/40">
              <CardContent className="py-16 text-center text-sm text-muted-foreground">
                Select an insight or run sample analysis to get started.
              </CardContent>
            </Card>
          )}
        </div>
      </div>
    </div>
  );
}
