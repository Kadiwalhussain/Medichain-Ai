import { NextResponse } from "next/server";

import { issueMobileToken } from "@/lib/auth-mobile-token";
import { getRequestUser } from "@/lib/auth-request";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  try {
    const user = await getRequestUser(request);
    if (!user?.id || !user.email || !user.name) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const issued = await issueMobileToken({
      id: user.id,
      email: user.email,
      name: user.name,
      role: user.role,
      walletAddress: user.walletAddress,
    });

    return NextResponse.json({
      token: issued.token,
      expiresAt: issued.expiresAt,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role,
        walletAddress: user.walletAddress,
      },
    });
  } catch (error) {
    console.error("[mobile/me]", error);
    return NextResponse.json(
      { error: "Unable to load session" },
      { status: 500 }
    );
  }
}
