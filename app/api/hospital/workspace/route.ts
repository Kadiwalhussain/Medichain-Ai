import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";

import { authOptions } from "@/lib/auth";
import { getHospitalWorkspace } from "@/lib/provider/access";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function GET() {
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

    const data = await getHospitalWorkspace({
      id: session.user.id,
      name: session.user.name ?? null,
      email: session.user.email ?? null,
      walletAddress: session.user.walletAddress,
    });

    return NextResponse.json(data, {
      headers: {
        "Cache-Control": "private, max-age=10, stale-while-revalidate=20",
      },
    });
  } catch (error) {
    console.error("[hospital/workspace]", error);
    return NextResponse.json(
      { error: "Failed to load hospital workspace" },
      { status: 500 }
    );
  }
}
