import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { z } from "zod";

import {
  analyzeReportWithMistral,
  isAiConfigured,
} from "@/lib/ai/mistral";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";

export const runtime = "nodejs";
export const maxDuration = 60;

const bodySchema = z.object({
  /** Extracted plain text from the report (preferred for cost control). */
  text: z.string().max(200_000).optional(),
  title: z.string().max(200).optional(),
  recordType: z.string().max(50).optional(),
  recordId: z.string().max(100).optional(),
  /** Base64 image (no data URL prefix) for Mistral Pixtral OCR path */
  imageBase64: z.string().max(8_000_000).optional(),
  imageMediaType: z
    .enum(["image/jpeg", "image/png", "image/gif", "image/webp"])
    .optional(),
  /** Persist result as AiInsight for dashboard aggregation */
  persist: z.boolean().optional().default(true),
});

export async function POST(request: Request) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const json = await request.json();
    const parsed = bodySchema.safeParse(json);
    if (!parsed.success) {
      return NextResponse.json(
        { error: "Invalid request", issues: parsed.error.flatten() },
        { status: 400 }
      );
    }

    const data = parsed.data;
    if (!data.text?.trim() && !data.imageBase64) {
      return NextResponse.json(
        { error: "Provide report text or an image for analysis" },
        { status: 400 }
      );
    }

    let recordTitle = data.title || "Medical report";
    let recordType = data.recordType || "other";
    let recordId: string | null = data.recordId || null;

    if (data.recordId) {
      const record = await prisma.medicalRecord.findFirst({
        where: { id: data.recordId, userId: session.user.id },
        select: { id: true, title: true, type: true },
      });
      if (!record) {
        return NextResponse.json(
          { error: "Record not found" },
          { status: 404 }
        );
      }
      recordTitle = record.title;
      recordType = record.type;
      recordId = record.id;
    }

    const analysis = await analyzeReportWithMistral({
      text: data.text,
      title: recordTitle,
      recordType,
      imageBase64: data.imageBase64,
      imageMediaType: data.imageMediaType,
    });

    let insightId: string | undefined;

    if (data.persist) {
      const insight = await prisma.aiInsight.create({
        data: {
          userId: session.user.id,
          recordId,
          recordTitle,
          recordType,
          summary: analysis.summary,
          flaggedValuesJson: JSON.stringify(analysis.flaggedValues),
          questionsJson: JSON.stringify(analysis.questionsForDoctor),
          sourceExcerpt: data.text
            ? data.text.slice(0, 4000)
            : "[Image-based analysis — no text excerpt stored]",
          model: analysis.model,
        },
        select: { id: true },
      });
      insightId = insight.id;
    }

    const aiConfigured = isAiConfigured();
    return NextResponse.json({
      analysis,
      insightId,
      aiConfigured,
      mistralConfigured: aiConfigured,
      /** @deprecated use aiConfigured / mistralConfigured */
      claudeConfigured: aiConfigured,
    });
  } catch (error) {
    console.error("[analyze-report]", error);
    return NextResponse.json(
      { error: "Analysis failed. Please try again." },
      { status: 500 }
    );
  }
}
