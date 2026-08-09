import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";

import { authOptions } from "@/lib/auth";
import { getDoctorWorkspace } from "@/lib/provider/access";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function GET() {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (session.user.role !== "DOCTOR") {
      return NextResponse.json({ error: "Doctors only" }, { status: 403 });
    }

    const data = await getDoctorWorkspace({
      id: session.user.id,
      walletAddress: session.user.walletAddress,
      name: session.user.name ?? null,
      email: session.user.email ?? null,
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
