/**
 * Server-only Mistral AI helpers for MediChain.
 * Never import this module from client components.
 *
 * Docs: https://docs.mistral.ai/
 */

import type { FlaggedValue, ReportAnalysis } from "@/types/ai";

const MISTRAL_API = "https://api.mistral.ai/v1";

const DEFAULT_CHAT_MODEL =
  process.env.MISTRAL_MODEL || "mistral-small-latest";

/** Vision-capable model for image reports / OCR-style extraction */
const DEFAULT_VISION_MODEL =
  process.env.MISTRAL_VISION_MODEL || "pixtral-12b-2409";

export function getMistralApiKey(): string | null {
  const key =
    process.env.MISTRAL_API_KEY ||
    process.env.ANTHROPIC_API_KEY || // legacy fallback name if mis-set
    null;
  if (!key || !key.trim()) return null;
  return key.trim();
}

export function isAiConfigured(): boolean {
  return Boolean(getMistralApiKey());
}

/** @deprecated use isAiConfigured */
export function isClaudeConfigured(): boolean {
  return isAiConfigured();
}

const ANALYSIS_SYSTEM = `You are MediChain AI, a careful health literacy assistant for patients.
You explain lab and medical report language in plain English.
You NEVER diagnose, prescribe, or give emergency medical instructions.
You NEVER claim certainty about a patient's condition.
Flag values that commonly fall outside typical reference ranges when ranges or flags appear in the text.
Suggest non-diagnostic questions the patient can ask their clinician.
Return ONLY valid JSON matching the schema described by the user.
In the "summary" string, you MAY use lightweight Markdown for readability:
**bold** for key terms, short paragraphs separated by blank lines, and bullet lists with "- " when helpful.
Do not wrap the whole JSON in a code fence.`;

function buildAnalysisUserPrompt(input: {
  text?: string;
  title?: string;
  recordType?: string;
}): string {
  return `Analyze the following medical report content for a patient-facing educational summary.

Record title: ${input.title || "Untitled"}
Record type: ${input.recordType || "unknown"}

Report text:
"""
${(input.text || "").slice(0, 120000)}
"""

Return JSON with this exact shape:
{
  "summary": "2-4 short paragraphs in plain language (Markdown allowed: **bold**, bullets)",
  "flaggedValues": [
    {
      "name": "test or finding name",
      "value": "reported value",
      "referenceRange": "if available, else empty string",
      "severity": "low|moderate|high|info",
      "explanation": "1-2 sentences, non-diagnostic"
    }
  ],
  "questionsForDoctor": ["question 1", "question 2", "question 3"]
}

Rules:
- If nothing is clearly abnormal, flaggedValues may be empty or contain info-level notes.
- Prefer 3-6 questions max.
- No markdown, no code fences, JSON only.`;
}

export function mockAnalyzeReport(input: {
  text?: string;
  title?: string;
}): ReportAnalysis {
  const text = (input.text || "").toLowerCase();
  const flagged: FlaggedValue[] = [];

  const ldlMatch = text.match(/ldl[^\d]{0,20}(\d+(?:\.\d+)?)/i);
  if (ldlMatch) {
    const v = parseFloat(ldlMatch[1]!);
    if (v >= 100) {
      flagged.push({
        name: "LDL cholesterol",
        value: `${v} mg/dL`,
        referenceRange: "< 100 mg/dL (typical target for many adults)",
        severity: v >= 160 ? "high" : "moderate",
        explanation:
          "LDL is often called “bad” cholesterol. Higher values may be discussed with a clinician in context of overall heart risk.",
      });
    }
  }

  const gluMatch = text.match(
    /(?:glucose|fasting glucose|blood sugar)[^\d]{0,20}(\d+(?:\.\d+)?)/i
  );
  if (gluMatch) {
    const v = parseFloat(gluMatch[1]!);
    if (v >= 100) {
      flagged.push({
        name: "Glucose",
        value: `${v} mg/dL`,
        referenceRange: "Fasting often ~70–99 mg/dL",
        severity: v >= 126 ? "high" : "moderate",
        explanation:
          "Glucose reflects blood sugar. Elevated results are common discussion points with a doctor and are not a diagnosis by themselves.",
      });
    }
  }

  const hba1cMatch = text.match(/(?:hba1c|a1c)[^\d]{0,20}(\d+(?:\.\d+)?)/i);
  if (hba1cMatch) {
    const v = parseFloat(hba1cMatch[1]!);
    if (v >= 5.7) {
      flagged.push({
        name: "HbA1c",
        value: `${v}%`,
        referenceRange: "Often < 5.7% without diabetes diagnosis",
        severity: v >= 6.5 ? "high" : "moderate",
        explanation:
          "HbA1c reflects average blood sugar over roughly 2–3 months. Interpretation depends on your history and goals.",
      });
    }
  }

  if (flagged.length === 0) {
    flagged.push({
      name: "General review",
      value: "See summary",
      referenceRange: "",
      severity: "info",
      explanation:
        "No strong automated flags were detected from the provided text. A clinician can still review nuances that software may miss.",
    });
  }

  return {
    summary: `This is a plain-language overview of “${input.title || "your report"}” (offline demo mode — set MISTRAL_API_KEY for live Mistral analysis).\n\nThe report appears to contain laboratory or clinical results. Values that may warrant a conversation with your care team are listed below when they could be identified from the text. This explanation is for education only and is not a diagnosis or care plan.`,
    flaggedValues: flagged,
    questionsForDoctor: [
      "Which of these results, if any, are most important for my personal health goals?",
      "Do any of these values change my medications, diet, or follow-up schedule?",
      "When should I repeat this test, and what result would you consider an improvement?",
      "Are there symptoms I should watch for related to these findings?",
    ],
    model: "mock-local",
    analyzedAt: new Date().toISOString(),
  };
}

function parseAnalysisJson(raw: string): Omit<
  ReportAnalysis,
  "model" | "analyzedAt"
> {
  let cleaned = raw.trim();
  if (cleaned.startsWith("```")) {
    cleaned = cleaned.replace(/^```(?:json)?\n?/, "").replace(/\n?```$/, "");
  }
  // Try extract JSON object if model wrapped extra text
  const start = cleaned.indexOf("{");
  const end = cleaned.lastIndexOf("}");
  if (start >= 0 && end > start) {
    cleaned = cleaned.slice(start, end + 1);
  }

  const parsed = JSON.parse(cleaned) as {
    summary?: string;
    flaggedValues?: FlaggedValue[];
    questionsForDoctor?: string[];
  };

  return {
    summary: parsed.summary || "No summary generated.",
    flaggedValues: Array.isArray(parsed.flaggedValues)
      ? parsed.flaggedValues.map((f) => ({
          name: String(f.name || "Finding"),
          value: String(f.value || ""),
          referenceRange: f.referenceRange ? String(f.referenceRange) : "",
          severity:
            f.severity === "low" ||
            f.severity === "moderate" ||
            f.severity === "high" ||
            f.severity === "info"
              ? f.severity
              : "info",
          explanation: String(f.explanation || ""),
        }))
      : [],
    questionsForDoctor: Array.isArray(parsed.questionsForDoctor)
      ? parsed.questionsForDoctor.map(String).slice(0, 8)
      : [],
  };
}

type MistralMessage = {
  role: "system" | "user" | "assistant";
  content:
    | string
    | Array<
        | { type: "text"; text: string }
        | { type: "image_url"; image_url: string }
      >;
};

async function mistralChat(params: {
  model: string;
  messages: MistralMessage[];
  temperature?: number;
  maxTokens?: number;
}): Promise<string> {
  const apiKey = getMistralApiKey();
  if (!apiKey) throw new Error("MISTRAL_API_KEY not configured");

  const res = await fetch(`${MISTRAL_API}/chat/completions`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model: params.model,
      messages: params.messages,
      temperature: params.temperature ?? 0.2,
      max_tokens: params.maxTokens ?? 2048,
      response_format: { type: "json_object" },
    }),
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Mistral API error ${res.status}: ${errText.slice(0, 400)}`);
  }

  const data = (await res.json()) as {
    choices?: Array<{ message?: { content?: string } }>;
  };
  return data.choices?.[0]?.message?.content ?? "{}";
}

/**
 * Analyze report text and/or image via Mistral (Pixtral for images).
 */
export async function analyzeReportWithMistral(input: {
  text?: string;
  title?: string;
  recordType?: string;
  imageBase64?: string;
  imageMediaType?: "image/jpeg" | "image/png" | "image/gif" | "image/webp";
}): Promise<ReportAnalysis> {
  if (!isAiConfigured()) {
    return mockAnalyzeReport(input);
  }

  const model = input.imageBase64
    ? DEFAULT_VISION_MODEL
    : DEFAULT_CHAT_MODEL;

  let userContent: MistralMessage["content"];

  if (input.imageBase64 && input.imageMediaType) {
    const dataUrl = `data:${input.imageMediaType};base64,${input.imageBase64}`;
    userContent = [
      {
        type: "text",
        text:
          "Extract all readable text and lab values from this medical report image (OCR), then analyze.\n\n" +
          buildAnalysisUserPrompt({
            text:
              input.text ||
              "[Image attached — extract text then analyze.]",
            title: input.title,
            recordType: input.recordType,
          }),
      },
      { type: "image_url", image_url: dataUrl },
    ];
  } else {
    userContent = buildAnalysisUserPrompt(input);
  }

  try {
    const raw = await mistralChat({
      model,
      messages: [
        { role: "system", content: ANALYSIS_SYSTEM },
        { role: "user", content: userContent },
      ],
      // Vision models may not all support json_object — retry without if needed
    });

    try {
      const parsed = parseAnalysisJson(raw);
      return {
        ...parsed,
        model,
        analyzedAt: new Date().toISOString(),
      };
    } catch {
      // Retry without forcing json_object for vision models
      if (input.imageBase64) {
        const raw2 = await mistralChatNoJsonMode({
          model,
          messages: [
            { role: "system", content: ANALYSIS_SYSTEM },
            { role: "user", content: userContent },
          ],
        });
        const parsed = parseAnalysisJson(raw2);
        return {
          ...parsed,
          model,
          analyzedAt: new Date().toISOString(),
        };
      }
      return {
        summary: raw.slice(0, 2000),
        flaggedValues: [],
        questionsForDoctor: [
          "Can you walk me through the most important findings on this report?",
        ],
        model,
        analyzedAt: new Date().toISOString(),
      };
    }
  } catch (err) {
    console.error("[mistral analyze]", err);
    // Fall back to mock so UI never hard-fails
    const mock = mockAnalyzeReport(input);
    mock.summary =
      `(Mistral call failed — showing offline analysis. ${
        err instanceof Error ? err.message : "Unknown error"
      })\n\n` + mock.summary;
    return mock;
  }
}

async function mistralChatNoJsonMode(params: {
  model: string;
  messages: MistralMessage[];
}): Promise<string> {
  const apiKey = getMistralApiKey();
  if (!apiKey) throw new Error("MISTRAL_API_KEY not configured");

  const res = await fetch(`${MISTRAL_API}/chat/completions`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model: params.model,
      messages: params.messages,
      temperature: 0.2,
      max_tokens: 2048,
    }),
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Mistral API error ${res.status}: ${errText.slice(0, 400)}`);
  }

  const data = (await res.json()) as {
    choices?: Array<{ message?: { content?: string } }>;
  };
  return data.choices?.[0]?.message?.content ?? "{}";
}

/** Alias kept for existing imports */
export const analyzeReportWithClaude = analyzeReportWithMistral;

export type ClinicalBrief = {
  headline: string;
  patientSnapshot: string;
  priorities: string[];
  redFlags: string[];
  suggestedQuestions: string[];
  handoffNotes: string;
  model: string;
  generatedAt: string;
};

export type FacilityOpsBrief = {
  headline: string;
  capacity: string;
  riskWatch: string[];
  actionItems: string[];
  complianceNotes: string;
  model: string;
  generatedAt: string;
};

/**
 * Clinician-facing visit prep brief (not a diagnosis).
 */
export async function generateClinicalBrief(input: {
  doctorName?: string;
  specialty?: string;
  patientName: string;
  records: { title: string; type: string; summary?: string | null }[];
  insights: { recordTitle: string; summary: string; flaggedCount: number }[];
  criticalInfo?: {
    bloodGroup: string;
    allergies: string;
    chronicConditions: string;
    currentMedications: string;
    notes?: string | null;
  } | null;
  emergencyActive?: boolean;
}): Promise<ClinicalBrief> {
  const generatedAt = new Date().toISOString();

  const mock: ClinicalBrief = {
    headline: `Visit prep — ${input.patientName}`,
    patientSnapshot: `${input.patientName} has ${input.records.length} shared record(s) on MediChain. ${
      input.criticalInfo
        ? `Known context: ${input.criticalInfo.chronicConditions}. Allergies: ${input.criticalInfo.allergies}. Meds: ${input.criticalInfo.currentMedications}.`
        : "No emergency critical card is currently unlocked for this session."
    } ${input.emergencyActive ? "⚠ Active emergency access window." : ""}`.trim(),
    priorities: [
      ...(input.insights[0]
        ? [`Review AI insight: ${input.insights[0].recordTitle}`]
        : ["Confirm reason for visit and current symptoms"]),
      "Reconcile medications against latest prescriptions",
      "Verify open labs against clinical goals",
    ],
    redFlags: input.criticalInfo
      ? [
          `Allergies: ${input.criticalInfo.allergies}`,
          input.criticalInfo.chronicConditions,
        ]
      : ["No critical card unlocked — ask patient for allergies / meds verbally"],
    suggestedQuestions: [
      "What symptoms or goals brought you in today?",
      "Any changes to medications or new side effects?",
      "Which recent lab results concern you most?",
    ],
    handoffNotes:
      "Educational brief only — confirm all findings with source records and clinical judgment. (Offline demo mode — set MISTRAL_API_KEY for live Mistral briefs.)",
    model: "mock-local",
    generatedAt,
  };

  if (!isAiConfigured()) return mock;

  const system = `You are MediChain AI clinical co-pilot powered by Mistral.
You prepare concise visit-prep briefs for licensed clinicians.
You do NOT diagnose, prescribe, or replace clinical judgment.
Flag uncertainty. Prefer actionable structure.
Return ONLY valid JSON.
String fields may use light Markdown (**bold**, short bullets) for readability.`;

  const user = `Create a visit-prep brief for the clinician.

Clinician: ${input.doctorName || "Doctor"} (${input.specialty || "General"})
Patient: ${input.patientName}
Emergency access active: ${input.emergencyActive ? "yes" : "no"}

Critical info (if unlocked):
${JSON.stringify(input.criticalInfo || null, null, 2)}

Shared records (metadata + summaries only):
${JSON.stringify(input.records.slice(0, 12), null, 2)}

Prior patient-facing AI insights:
${JSON.stringify(input.insights.slice(0, 6), null, 2)}

Return JSON:
{
  "headline": "short title",
  "patientSnapshot": "2-4 sentences",
  "priorities": ["...", "..."],
  "redFlags": ["...", "..."],
  "suggestedQuestions": ["...", "..."],
  "handoffNotes": "1-2 sentences for charting / colleague handoff"
}`;

  try {
    const raw = await mistralChat({
      model: DEFAULT_CHAT_MODEL,
      messages: [
        { role: "system", content: system },
        { role: "user", content: user },
      ],
      temperature: 0.25,
      maxTokens: 1400,
    });
    let cleaned = raw.trim();
    if (cleaned.startsWith("```")) {
      cleaned = cleaned.replace(/^```(?:json)?\n?/, "").replace(/\n?```$/, "");
    }
    const start = cleaned.indexOf("{");
    const end = cleaned.lastIndexOf("}");
    if (start >= 0 && end > start) cleaned = cleaned.slice(start, end + 1);
    const parsed = JSON.parse(cleaned) as Partial<ClinicalBrief>;
    return {
      headline: String(parsed.headline || mock.headline),
      patientSnapshot: String(parsed.patientSnapshot || mock.patientSnapshot),
      priorities: Array.isArray(parsed.priorities)
        ? parsed.priorities.map(String).slice(0, 8)
        : mock.priorities,
      redFlags: Array.isArray(parsed.redFlags)
        ? parsed.redFlags.map(String).slice(0, 8)
        : mock.redFlags,
      suggestedQuestions: Array.isArray(parsed.suggestedQuestions)
        ? parsed.suggestedQuestions.map(String).slice(0, 8)
        : mock.suggestedQuestions,
      handoffNotes: String(parsed.handoffNotes || mock.handoffNotes),
      model: DEFAULT_CHAT_MODEL,
      generatedAt,
    };
  } catch (err) {
    console.error("[clinical brief]", err);
    mock.handoffNotes = `Mistral brief failed — showing offline draft. ${
      err instanceof Error ? err.message : ""
    }`;
    return mock;
  }
}

/**
 * Hospital admin ops brief from facility aggregates.
 */
export async function generateFacilityOpsBrief(input: {
  facilityName: string;
  stats: Record<string, number>;
  departments: { name: string; occupancy: number; staff: number; beds: number }[];
  emergencyActive: number;
  recentEvents: string[];
}): Promise<FacilityOpsBrief> {
  const generatedAt = new Date().toISOString();
  const mock: FacilityOpsBrief = {
    headline: `${input.facilityName} — ops snapshot`,
    capacity: `Average occupancy ~${input.stats.avgOccupancy ?? "—"}%. ${input.departments
      .slice(0, 2)
      .map((d) => `${d.name} ${Math.round(d.occupancy * 100)}%`)
      .join(" · ")}.`,
    riskWatch: [
      input.emergencyActive > 0
        ? `${input.emergencyActive} active emergency break-glass claim(s)`
        : "No active emergency claims",
      "Review access grants older than 30 days for least-privilege cleanup",
      "Ensure AI usage stays on-demand (cost control)",
    ],
    actionItems: [
      "Audit providers with zero views but open grants",
      "Confirm emergency QR tokens are current for high-risk patients",
      "Share weekly compliance digest with department leads",
    ],
    complianceNotes:
      "Admins see metadata and aggregates only — plaintext clinical files stay encrypted. (Offline demo mode if no MISTRAL_API_KEY.)",
    model: "mock-local",
    generatedAt,
  };

  if (!isAiConfigured()) return mock;

  try {
    const raw = await mistralChat({
      model: DEFAULT_CHAT_MODEL,
      messages: [
        {
          role: "system",
          content: `You are MediChain AI hospital operations co-pilot (Mistral).
Write concise facility ops briefings for hospital admins.
No clinical diagnosis. Focus on capacity, access governance, emergency claims, and compliance.
Return ONLY valid JSON.`,
        },
        {
          role: "user",
          content: `Facility: ${input.facilityName}
Stats: ${JSON.stringify(input.stats)}
Departments: ${JSON.stringify(input.departments)}
Active emergency claims: ${input.emergencyActive}
Recent events: ${JSON.stringify(input.recentEvents.slice(0, 12))}

Return JSON:
{
  "headline": "...",
  "capacity": "2-3 sentences",
  "riskWatch": ["..."],
  "actionItems": ["..."],
  "complianceNotes": "..."
}`,
        },
      ],
      temperature: 0.3,
      maxTokens: 1200,
    });
    let cleaned = raw.trim();
    if (cleaned.startsWith("```")) {
      cleaned = cleaned.replace(/^```(?:json)?\n?/, "").replace(/\n?```$/, "");
    }
    const start = cleaned.indexOf("{");
    const end = cleaned.lastIndexOf("}");
    if (start >= 0 && end > start) cleaned = cleaned.slice(start, end + 1);
    const parsed = JSON.parse(cleaned) as Partial<FacilityOpsBrief>;
    return {
      headline: String(parsed.headline || mock.headline),
      capacity: String(parsed.capacity || mock.capacity),
      riskWatch: Array.isArray(parsed.riskWatch)
        ? parsed.riskWatch.map(String).slice(0, 8)
        : mock.riskWatch,
      actionItems: Array.isArray(parsed.actionItems)
        ? parsed.actionItems.map(String).slice(0, 8)
        : mock.actionItems,
      complianceNotes: String(parsed.complianceNotes || mock.complianceNotes),
      model: DEFAULT_CHAT_MODEL,
      generatedAt,
    };
  } catch (err) {
    console.error("[facility ops brief]", err);
    return mock;
  }
}


/**
 * Stream follow-up chat tokens as plain text chunks (SSE assembled by route).
 */
export async function* streamFollowUpChat(input: {
  question: string;
  reportTitle: string;
  summary: string;
  flaggedValues: FlaggedValue[];
  sourceExcerpt?: string;
}): AsyncGenerator<string, void, unknown> {
  const apiKey = getMistralApiKey();

  if (!apiKey) {
    const mock = `Based on the educational summary of “${input.reportTitle}”, here’s a careful clarifying note (demo mode without MISTRAL_API_KEY):\n\n${input.summary.slice(0, 400)}\n\nRegarding your question (“${input.question}”): I can only offer general health literacy context. Please bring this report to your clinician for personal medical advice. Flagged items count: ${input.flaggedValues.length}.`;
    for (const word of mock.split(/(\s+)/)) {
      yield word;
      await new Promise((r) => setTimeout(r, 8));
    }
    return;
  }

  const system = `You are MediChain AI powered by Mistral. Answer the patient's clarifying question about their report summary in plain language.
You do not diagnose or prescribe. If the question requires clinical judgment, say so and suggest asking their doctor.
Keep answers concise (under ~250 words).
Format the reply with clean Markdown so it renders well in the app:
- Use short paragraphs
- Use **bold** for key terms (e.g. lab names, values)
- Use bullet lists (- item) when listing points
- Use ### headings only if the answer has clear sections
Do not use raw HTML. Do not wrap the entire answer in a code fence.`;

  const user = `Report: ${input.reportTitle}

AI summary:
${input.summary}

Flagged values:
${JSON.stringify(input.flaggedValues, null, 2)}

${input.sourceExcerpt ? `Excerpt:\n${input.sourceExcerpt.slice(0, 4000)}` : ""}

Patient question: ${input.question}`;

  const res = await fetch(`${MISTRAL_API}/chat/completions`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model: DEFAULT_CHAT_MODEL,
      stream: true,
      temperature: 0.3,
      max_tokens: 1024,
      messages: [
        { role: "system", content: system },
        { role: "user", content: user },
      ],
    }),
  });

  if (!res.ok || !res.body) {
    const errText = res.ok ? "No body" : await res.text();
    yield `Sorry — Mistral stream failed (${res.status}). ${errText.slice(0, 200)}`;
    return;
  }

  const reader = res.body.getReader();
  const decoder = new TextDecoder();
  let buffer = "";

  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    buffer += decoder.decode(value, { stream: true });
    const lines = buffer.split("\n");
    buffer = lines.pop() || "";

    for (const line of lines) {
      const trimmed = line.trim();
      if (!trimmed.startsWith("data:")) continue;
      const data = trimmed.slice(5).trim();
      if (data === "[DONE]") continue;
      try {
        const json = JSON.parse(data) as {
          choices?: Array<{ delta?: { content?: string } }>;
        };
        const chunk = json.choices?.[0]?.delta?.content;
        if (chunk) yield chunk;
      } catch {
        /* ignore partial JSON */
      }
    }
  }
}
