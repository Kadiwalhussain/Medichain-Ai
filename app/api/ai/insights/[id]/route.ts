import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";

import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import type { AiInsightDetail, FlaggedValue } from "@/types/ai";

export async function GET(
  _request: Request,
  context: { params: Promise<{ id: string }> | { id: string } }
) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const { id } = await Promise.resolve(context.params);
    const r = await prisma.aiInsight.findFirst({
      where: { id, userId: session.user.id },
    });

    if (!r) {
      return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    let flaggedValues: FlaggedValue[] = [];
    let questionsForDoctor: string[] = [];
    try {
      flaggedValues = JSON.parse(r.flaggedValuesJson) as FlaggedValue[];
    } catch {
      flaggedValues = [];
    }
    try {
      questionsForDoctor = JSON.parse(r.questionsJson) as string[];
    } catch {
      questionsForDoctor = [];
    }

    const insight: AiInsightDetail = {
      id: r.id,
      recordId: r.recordId || "",
      recordTitle: r.recordTitle,
      recordType: r.recordType,
      summary: r.summary,
      flaggedCount: flaggedValues.length,
      model: r.model,
      createdAt: r.createdAt.toISOString(),
      flaggedValues,
      questionsForDoctor,
      sourceExcerpt: r.sourceExcerpt,
    };

    return NextResponse.json({ insight });
  } catch (error) {
    console.error("[ai/insights id]", error);
    return NextResponse.json({ error: "Failed" }, { status: 500 });
  }
}
