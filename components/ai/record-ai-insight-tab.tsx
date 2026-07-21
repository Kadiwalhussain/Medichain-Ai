"use client";

import * as React from "react";
import { Brain, Loader2, Sparkles } from "lucide-react";
import { toast } from "sonner";

import { AiDisclaimer } from "@/components/ai/ai-disclaimer";
import { useNotificationsStore } from "@/store/notifications";
import { AnalysisResults } from "@/components/ai/analysis-results";
import { Button } from "@/components/ui/button";
import { SAMPLE_LAB_REPORT } from "@/lib/ai/sample-lab";
import {
  decryptPayload,
  parseEncryptedPayload,
} from "@/lib/crypto/aes-client";
import type { MedicalRecord } from "@/types/patient";
import type { ReportAnalysis } from "@/types/ai";

async function extractTextFromRecord(
  record: MedicalRecord
): Promise<{ text?: string; imageBase64?: string; imageMediaType?: "image/jpeg" | "image/png" | "image/gif" | "image/webp" }> {
  // Encrypted IPFS record: decrypt client-side, then extract text or image
  if (record.ipfsCid) {
    const keyRes = await fetch(`/api/records/${record.id}/decrypt-key`, {
      method: "POST",
    });
    const keyData = await keyRes.json();
    if (!keyRes.ok) {
      throw new Error(
        keyData.message || keyData.error || "Cannot access record for analysis"
      );
    }

    const blobRes = await fetch(`/api/ipfs/${keyData.ipfsCid || record.ipfsCid}`);
    if (!blobRes.ok) throw new Error("Failed to fetch encrypted blob");
    const encText = await blobRes.text();
    const payload = await parseEncryptedPayload(encText);
    const plain = await decryptPayload(payload, keyData.aesKeyRawBase64);
    const mime = payload.mimeType || record.mimeType || "";

    if (mime.startsWith("image/")) {
      const buf = await plain.arrayBuffer();
      const bytes = new Uint8Array(buf);
      let binary = "";
      for (let i = 0; i < bytes.length; i++) binary += String.fromCharCode(bytes[i]!);
      const b64 = btoa(binary);
      const media =
        mime === "image/png" ||
        mime === "image/jpeg" ||
        mime === "image/gif" ||
        mime === "image/webp"
          ? mime
          : "image/jpeg";
      return { imageBase64: b64, imageMediaType: media };
    }

    // PDF / text / other: try text decode (PDF may be binary — fall back to sample note)
    if (mime.startsWith("text/") || mime === "application/json") {
      return { text: await plain.text() };
    }

    // Best-effort text from binary (works for some PDFs poorly); user can use sample
    try {
      const t = await plain.text();
      if (t && t.replace(/\0/g, "").trim().length > 40) {
        return { text: t.slice(0, 100000) };
      }
    } catch {
      /* ignore */
    }

    throw new Error(
      "Could not extract text from this file type. Paste sample lab text or upload a text/image report."
    );
  }

  // No IPFS: use title + any summary as weak context
  if (record.summary) {
    return { text: `${record.title}\n\n${record.summary}` };
  }

  return { text: SAMPLE_LAB_REPORT };
}

export function RecordAiInsightTab({ record }: { record: MedicalRecord }) {
  const [loading, setLoading] = React.useState(false);
  const [analysis, setAnalysis] = React.useState<ReportAnalysis | null>(null);
  const [error, setError] = React.useState<string | null>(null);
  const [useSample, setUseSample] = React.useState(false);

  async function runAnalysis(forceSample = false) {
    setLoading(true);
    setError(null);
    try {
      let payload: {
        text?: string;
        imageBase64?: string;
        imageMediaType?: string;
        title: string;
        recordType: string;
        recordId: string;
        persist: boolean;
      } = {
        title: record.title,
        recordType: record.type,
        recordId: record.id,
        persist: true,
      };

      if (forceSample || useSample) {
        payload.text = SAMPLE_LAB_REPORT;
      } else {
        const extracted = await extractTextFromRecord(record);
        payload = { ...payload, ...extracted };
      }

      const res = await fetch("/api/ai/analyze-report", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.error || "Analysis failed");

      setAnalysis(data.analysis as ReportAnalysis);
      const live =
        data.aiConfigured ?? data.mistralConfigured ?? data.claudeConfigured;
      if (!live) {
        toast.message("Demo analysis mode", {
          description:
            "MISTRAL_API_KEY not set — using local mock analysis for cost-free testing.",
        });
      } else {
        toast.success("Mistral AI insight ready");
        useNotificationsStore.getState().add({
          title: "AI insight ready",
          body: "A plain-language summary was generated for your report.",
          href: "/dashboard/insights",
          kind: "ai",
        });
      }
    } catch (e) {
      const msg = e instanceof Error ? e.message : "Analysis failed";
      setError(msg);
      toast.error(msg);
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="space-y-4">
      <AiDisclaimer />

      <div className="rounded-2xl border border-border/60 bg-muted/20 p-4">
        <div className="flex items-start gap-3">
          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-soft bg-primary/10 text-primary">
            <Brain className="h-5 w-5" />
          </span>
          <div className="min-w-0 flex-1">
            <p className="text-sm font-semibold">On-demand AI analysis</p>
            <p className="mt-1 text-xs text-muted-foreground">
              Runs only when you click analyze (not automatic) to control API
              cost. Images use Mistral Pixtral for OCR; text reports use
              mistral-small for analysis.
            </p>
            <div className="mt-3 flex flex-wrap gap-2">
              <Button
                size="sm"
                disabled={loading}
                onClick={() => runAnalysis(false)}
              >
                {loading ? (
                  <>
                    <Loader2 className="h-4 w-4 animate-spin" />
                    Analyzing…
                  </>
                ) : (
                  <>
                    <Sparkles className="h-4 w-4" />
                    Analyze report
                  </>
                )}
              </Button>
              <Button
                size="sm"
                variant="outline"
                disabled={loading}
                onClick={() => {
                  setUseSample(true);
                  runAnalysis(true);
                }}
              >
                Run on sample lab text
              </Button>
            </div>
          </div>
        </div>
      </div>

      {loading && (
        <div className="flex flex-col items-center justify-center rounded-2xl border border-border/50 bg-card/50 py-12">
          <Loader2 className="h-8 w-8 animate-spin text-primary" />
          <p className="mt-3 text-sm text-muted-foreground">
            Mistral is reviewing your report…
          </p>
        </div>
      )}

      {error && !loading && (
        <p className="rounded-soft bg-destructive/10 px-3 py-2 text-xs text-destructive">
          {error}
        </p>
      )}

      {analysis && !loading && (
        <AnalysisResults analysis={analysis} showDisclaimer={false} />
      )}
    </div>
  );
}
