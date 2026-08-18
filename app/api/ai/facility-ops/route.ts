import { NextResponse } from "next/server";

import {
  generateFacilityOpsBrief,
  isAiConfigured,
} from "@/lib/ai/mistral";
import { getRequestUser } from "@/lib/auth-request";
import { getHospitalWorkspace } from "@/lib/provider/access";

export const runtime = "nodejs";
export const maxDuration = 60;

export async function POST(request: Request) {
  try {
    const user = await getRequestUser(request);
    if (!user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (user.role !== "HOSPITAL_ADMIN") {
      return NextResponse.json(
        { error: "Hospital admins only" },
        { status: 403 }
      );
    }

    const workspace = await getHospitalWorkspace({
      id: user.id,
      name: user.name ?? null,
      email: user.email ?? null,
      walletAddress: user.walletAddress,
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
