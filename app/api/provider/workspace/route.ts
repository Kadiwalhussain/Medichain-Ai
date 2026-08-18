import { NextResponse } from "next/server";

import { getRequestUser } from "@/lib/auth-request";
import { getDoctorWorkspace } from "@/lib/provider/access";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  try {
    const user = await getRequestUser(request);
    if (!user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (user.role !== "DOCTOR") {
      return NextResponse.json({ error: "Doctors only" }, { status: 403 });
    }

    const data = await getDoctorWorkspace({
      id: user.id,
      walletAddress: user.walletAddress,
      name: user.name ?? null,
      email: user.email ?? null,
    });

    return NextResponse.json(data, {
      headers: {
        "Cache-Control": "private, max-age=10, stale-while-revalidate=20",
      },
    });
  } catch (error) {
    console.error("[provider/workspace]", error);
    return NextResponse.json(
      { error: "Failed to load doctor workspace" },
      { status: 500 }
    );
  }
}
