import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";

import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import type { AiInsightListItem, FlaggedValue } from "@/types/ai";

export const dynamic = "force-dynamic";

export async function GET() {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const rows = await prisma.aiInsight.findMany({
      where: { userId: session.user.id },
      orderBy: { createdAt: "desc" },
      take: 50,
    });

    const insights: AiInsightListItem[] = rows.map((r) => {
      let flagged: FlaggedValue[] = [];
      try {
        flagged = JSON.parse(r.flaggedValuesJson) as FlaggedValue[];
      } catch {
        flagged = [];
      }
      return {
        id: r.id,
        recordId: r.recordId || "",
        recordTitle: r.recordTitle,
        recordType: r.recordType,
        summary: r.summary,
        flaggedCount: flagged.length,
        model: r.model,
        createdAt: r.createdAt.toISOString(),
      };
    });

    return NextResponse.json(
      { insights },
      {
        headers: {
          "Cache-Control": "private, max-age=15, stale-while-revalidate=30",
        },
      }
    );
  } catch (error) {
    console.error("[ai/insights GET]", error);
    return NextResponse.json({ error: "Failed to load insights" }, { status: 500 });
  }
}
