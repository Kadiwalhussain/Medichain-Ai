import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { getAddress, isAddress } from "viem";

import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";
import { linkWalletSchema } from "@/lib/validations/auth";

export async function POST(request: Request) {
  try {
    const session = await getServerSession(authOptions);

    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const body = await request.json();
    const parsed = linkWalletSchema.safeParse(body);

    if (!parsed.success) {
      return NextResponse.json(
        { error: "Invalid wallet address" },
        { status: 400 }
      );
    }

    if (!isAddress(parsed.data.walletAddress)) {
      return NextResponse.json(
        { error: "Invalid wallet address" },
        { status: 400 }
      );
    }

    const checksummed = getAddress(parsed.data.walletAddress);

    const taken = await prisma.user.findFirst({
      where: {
        walletAddress: {
          equals: checksummed,
          mode: "insensitive",
        },
        NOT: { id: session.user.id },
      },
    });

    if (taken) {
      return NextResponse.json(
        { error: "This wallet is already linked to another account." },
        { status: 409 }
      );
    }

    const user = await prisma.user.update({
      where: { id: session.user.id },
      data: { walletAddress: checksummed },
      select: {
        id: true,
        walletAddress: true,
        role: true,
      },
    });

    return NextResponse.json({
      message: "Wallet linked successfully",
      user,
    });
  } catch (error) {
    console.error("[link-wallet]", error);
    return NextResponse.json(
      { error: "Unable to link wallet. Please try again." },
      { status: 500 }
    );
  }
}

export async function GET() {
  try {
    const session = await getServerSession(authOptions);

    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const user = await prisma.user.findUnique({
      where: { id: session.user.id },
      select: {
        id: true,
        walletAddress: true,
        role: true,
        name: true,
        email: true,
      },
    });

    if (!user) {
      return NextResponse.json({ error: "User not found" }, { status: 404 });
    }

    return NextResponse.json({ user });
  } catch (error) {
    console.error("[link-wallet GET]", error);
    return NextResponse.json(
      { error: "Unable to fetch user" },
      { status: 500 }
    );
  }
}
