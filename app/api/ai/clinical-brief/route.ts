import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { z } from "zod";

import {
  generateClinicalBrief,
  isAiConfigured,
} from "@/lib/ai/mistral";
import { authOptions } from "@/lib/auth";
import { getDoctorWorkspace } from "@/lib/provider/access";

export const runtime = "nodejs";
export const maxDuration = 60;

const bodySchema = z.object({
  patientId: z.string().min(1),
});

export async function POST(request: Request) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (session.user.role !== "DOCTOR") {
      return NextResponse.json({ error: "Doctors only" }, { status: 403 });
    }

    const json = await request.json();
    const parsed = bodySchema.safeParse(json);
    if (!parsed.success) {
      return NextResponse.json({ error: "Invalid body" }, { status: 400 });
    }

    const workspace = await getDoctorWorkspace({
      id: session.user.id,
      walletAddress: session.user.walletAddress,
      name: session.user.name ?? null,
      email: session.user.email ?? null,
    });

    const patient = workspace.patients.find((p) => p.id === parsed.data.patientId);
    if (!patient) {
      return NextResponse.json(
        { error: "Patient not in your shared list" },
        { status: 404 }
      );
    }

    const brief = await generateClinicalBrief({
      doctorName: session.user.name || undefined,
      specialty: workspace.doctor.specialty,
      patientName: patient.name,
      records: patient.records.map((r) => ({
        title: r.title,
        type: r.type,
        summary: r.summary,
      })),
      insights: patient.insights.map((i) => ({
        recordTitle: i.recordTitle,
        summary: i.summary,
        flaggedCount: i.flaggedCount,
      })),
      criticalInfo: patient.criticalInfo,
      emergencyActive: Boolean(patient.emergencyClaim?.active),
    });

    return NextResponse.json({
      brief,
      aiConfigured: isAiConfigured(),
    });
  } catch (error) {
    console.error("[clinical-brief]", error);
    return NextResponse.json(
      { error: "Failed to generate clinical brief" },
      { status: 500 }
    );
  }
}
