import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";

import {
  generateFacilityOpsBrief,
  isAiConfigured,
} from "@/lib/ai/mistral";
import { authOptions } from "@/lib/auth";
import { getHospitalWorkspace } from "@/lib/provider/access";

export const runtime = "nodejs";
export const maxDuration = 60;

export async function POST() {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (session.user.role !== "HOSPITAL_ADMIN") {
      return NextResponse.json(
        { error: "Hospital admins only" },
        { status: 403 }
      );
    }

    const workspace = await getHospitalWorkspace({
      id: session.user.id,
      name: session.user.name ?? null,
      email: session.user.email ?? null,
      walletAddress: session.user.walletAddress,
    });

    const brief = await generateFacilityOpsBrief({
      facilityName: workspace.facility.name,
      stats: workspace.stats as unknown as Record<string, number>,
      departments: workspace.departments,
      emergencyActive: workspace.stats.emergencyClaims,
      recentEvents: workspace.recentAudit
        .slice(0, 12)
        .map((a) => a.meta || a.eventType),
    });

    return NextResponse.json({
      brief,
      aiConfigured: isAiConfigured(),
    });
  } catch (error) {
    console.error("[facility-ops]", error);
    return NextResponse.json(
      { error: "Failed to generate facility ops brief" },
      { status: 500 }
    );
  }
}
