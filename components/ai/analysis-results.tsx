"use client";

import {
  AlertCircle,
  HelpCircle,
  Info,
  MessageSquareText,
} from "lucide-react";

import { AiDisclaimer } from "@/components/ai/ai-disclaimer";
import { MarkdownContent } from "@/components/ai/markdown-content";
import { Badge } from "@/components/ui/badge";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import type { FlaggedValue, ReportAnalysis } from "@/types/ai";
import { cn } from "@/lib/utils";

function severityVariant(
  s: FlaggedValue["severity"]
): "destructive" | "warning" | "secondary" | "outline" {
  if (s === "high") return "destructive";
  if (s === "moderate") return "warning";
  if (s === "low") return "secondary";
  return "outline";
}

export function AnalysisResults({
  analysis,
  showDisclaimer = true,
  className,
}: {
  analysis: ReportAnalysis;
  showDisclaimer?: boolean;
  className?: string;
}) {
  return (
    <div className={cn("space-y-4", className)}>
      {showDisclaimer && <AiDisclaimer />}

      <Card className="border-border/50 bg-card/70 shadow-soft">
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-base">
            <MessageSquareText className="h-4 w-4 text-primary" />
            Plain-language summary
          </CardTitle>
          <CardDescription className="text-xs">
            Model: {analysis.model} ·{" "}
            {new Date(analysis.analyzedAt).toLocaleString()}
          </CardDescription>
        </CardHeader>
        <CardContent>
          <MarkdownContent content={analysis.summary} />
        </CardContent>
      </Card>

      <Card className="border-border/50 bg-card/70 shadow-soft">
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-base">
            <AlertCircle className="h-4 w-4 text-amber-600" />
            Flagged values
          </CardTitle>
          <CardDescription className="text-xs">
            Possible items to discuss — not a diagnosis
          </CardDescription>
        </CardHeader>
        <CardContent className="space-y-3">
          {analysis.flaggedValues.length === 0 ? (
            <p className="text-sm text-muted-foreground">
              No values were flagged from this analysis.
            </p>
          ) : (
            analysis.flaggedValues.map((f, i) => (
              <div
                key={`${f.name}-${i}`}
                className="rounded-soft border border-border/60 bg-muted/30 p-3"
              >
                <div className="flex flex-wrap items-center gap-2">
                  <p className="text-sm font-semibold">{f.name}</p>
                  <Badge variant={severityVariant(f.severity)}>
                    {f.severity}
                  </Badge>
                </div>
                <p className="mt-1 font-mono text-xs text-primary">
                  {f.value}
                  {f.referenceRange ? (
                    <span className="text-muted-foreground">
                      {" "}
                      · ref {f.referenceRange}
                    </span>
                  ) : null}
                </p>
                <div className="mt-1.5 text-xs text-muted-foreground [&_.markdown-body]:text-xs [&_.markdown-body_p]:text-muted-foreground">
                  <MarkdownContent content={f.explanation} compact />
                </div>
              </div>
            ))
          )}
        </CardContent>
      </Card>

      <Card className="border-border/50 bg-card/70 shadow-soft">
        <CardHeader className="pb-2">
          <CardTitle className="flex items-center gap-2 text-base">
            <HelpCircle className="h-4 w-4 text-accent" />
            Questions to ask your doctor
          </CardTitle>
          <CardDescription className="text-xs">
            Suggested conversation starters — non-diagnostic
          </CardDescription>
        </CardHeader>
        <CardContent>
          <ul className="space-y-2">
            {analysis.questionsForDoctor.map((q, i) => (
              <li
                key={i}
                className="flex gap-2 text-sm text-foreground"
              >
                <Info className="mt-0.5 h-3.5 w-3.5 shrink-0 text-muted-foreground" />
                {q}
              </li>
            ))}
          </ul>
        </CardContent>
      </Card>
    </div>
  );
}
