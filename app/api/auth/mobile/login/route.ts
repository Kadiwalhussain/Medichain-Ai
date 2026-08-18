import { NextResponse } from "next/server";
import bcrypt from "bcryptjs";

import { issueMobileToken } from "@/lib/auth-mobile-token";
import { prisma } from "@/lib/prisma";
import { loginSchema } from "@/lib/validations/auth";

export const dynamic = "force-dynamic";

function emailDomain(email: string) {
  const at = email.lastIndexOf("@");
  return at >= 0 ? email.slice(at + 1) : "unknown";
}

export async function POST(request: Request) {
  const client = request.headers.get("x-medichain-client") ?? "-";
  try {
    const body = await request.json();
    const parsed = loginSchema.safeParse(body);
    if (!parsed.success) {
      console.info(
        "[mobile/login] domain=- outcome=invalid_body client=%s",
        client
      );
      return NextResponse.json(
        {
          error: "Validation failed",
          issues: parsed.error.flatten().fieldErrors,
        },
        { status: 400 }
      );
    }

    const email = parsed.data.email.toLowerCase().trim();
    const domain = emailDomain(email);
    const user = await prisma.user.findUnique({ where: { email } });

    if (!user) {
      console.info(
        "[mobile/login] domain=%s outcome=invalid_credentials client=%s",
        domain,
        client
      );
      return NextResponse.json(
        { error: "Invalid email or password" },
        { status: 401 }
      );
    }

    const valid = await bcrypt.compare(parsed.data.password, user.passwordHash);
    if (!valid) {
      console.info(
        "[mobile/login] domain=%s outcome=invalid_credentials client=%s",
        domain,
        client
      );
      return NextResponse.json(
        { error: "Invalid email or password" },
        { status: 401 }
      );
    }

    const issued = await issueMobileToken({
      id: user.id,
      email: user.email,
      name: user.name,
      role: user.role,
      walletAddress: user.walletAddress,
    });

    console.info(
      "[mobile/login] domain=%s outcome=ok client=%s",
      domain,
      client
    );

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
    console.error("[mobile/login]", error);
    console.info(
      "[mobile/login] domain=- outcome=error client=%s",
      client
    );
    return NextResponse.json(
      { error: "Unable to sign in. Please try again." },
      { status: 500 }
    );
  }
}
