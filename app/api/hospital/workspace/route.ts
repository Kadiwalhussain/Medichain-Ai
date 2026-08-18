import { NextResponse } from "next/server";

import { getRequestUser } from "@/lib/auth-request";
import { getHospitalWorkspace } from "@/lib/provider/access";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function GET(request: Request) {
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

    const data = await getHospitalWorkspace({
      id: user.id,
      name: user.name ?? null,
      email: user.email ?? null,
      walletAddress: user.walletAddress,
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
