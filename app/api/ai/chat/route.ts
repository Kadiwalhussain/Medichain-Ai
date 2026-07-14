import { getServerSession } from "next-auth";
import { z } from "zod";

import { streamFollowUpChat } from "@/lib/ai/mistral";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import type { FlaggedValue } from "@/types/ai";

export const runtime = "nodejs";
export const maxDuration = 60;

const bodySchema = z.object({
  insightId: z.string().min(1),
  question: z.string().min(3).max(2000),
});

/**
 * Streaming follow-up chat about a saved AI insight.
 * Response: text/event-stream of UTF-8 text chunks (simple SSE-style data lines).
 */
export async function POST(request: Request) {
  const session = await getServerSession(authOptions);
  if (!session?.user?.id) {
    return new Response(JSON.stringify({ error: "Unauthorized" }), {
      status: 401,
      headers: { "Content-Type": "application/json" },
    });
  }

  let body: z.infer<typeof bodySchema>;
  try {
    const json = await request.json();
    const parsed = bodySchema.safeParse(json);
    if (!parsed.success) {
      return new Response(JSON.stringify({ error: "Invalid body" }), {
        status: 400,
        headers: { "Content-Type": "application/json" },
      });
    }
    body = parsed.data;
  } catch {
    return new Response(JSON.stringify({ error: "Invalid JSON" }), {
      status: 400,
      headers: { "Content-Type": "application/json" },
    });
  }

  const insight = await prisma.aiInsight.findFirst({
    where: { id: body.insightId, userId: session.user.id },
  });

  if (!insight) {
    return new Response(JSON.stringify({ error: "Insight not found" }), {
      status: 404,
      headers: { "Content-Type": "application/json" },
    });
  }

  let flaggedValues: FlaggedValue[] = [];
  try {
    flaggedValues = JSON.parse(insight.flaggedValuesJson) as FlaggedValue[];
  } catch {
    flaggedValues = [];
  }

  const encoder = new TextEncoder();
  const stream = new ReadableStream({
    async start(controller) {
      try {
        for await (const chunk of streamFollowUpChat({
          question: body.question,
          reportTitle: insight.recordTitle,
          summary: insight.summary,
          flaggedValues,
          sourceExcerpt: insight.sourceExcerpt || undefined,
        })) {
          controller.enqueue(
            encoder.encode(`data: ${JSON.stringify({ text: chunk })}\n\n`)
          );
        }
        controller.enqueue(encoder.encode(`data: ${JSON.stringify({ done: true })}\n\n`));
      } catch (err) {
        console.error("[ai/chat]", err);
        controller.enqueue(
          encoder.encode(
            `data: ${JSON.stringify({ error: "Stream failed" })}\n\n`
          )
        );
      } finally {
        controller.close();
      }
    },
  });

  return new Response(stream, {
    headers: {
      "Content-Type": "text/event-stream; charset=utf-8",
      "Cache-Control": "no-cache, no-transform",
      Connection: "keep-alive",
    },
  });
}
