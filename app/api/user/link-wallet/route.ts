import { NextResponse } from "next/server";
import { getAddress, isAddress } from "viem";

import { issueMobileToken } from "@/lib/auth-mobile-token";
import { getRequestUser, requestUsedBearer } from "@/lib/auth-request";
import { prisma } from "@/lib/prisma";
import { linkWalletSchema } from "@/lib/validations/auth";

export async function POST(request: Request) {
  try {
    const sessionUser = await getRequestUser(request);

    if (!sessionUser?.id) {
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
        NOT: { id: sessionUser.id },
      },
    });

    if (taken) {
      return NextResponse.json(
        { error: "This wallet is already linked to another account." },
        { status: 409 }
      );
    }

    const user = await prisma.user.update({
      where: { id: sessionUser.id },
      data: { walletAddress: checksummed },
      select: {
        id: true,
        walletAddress: true,
        role: true,
      },
    });

    const payload: {
      message: string;
      user: typeof user;
      token?: string;
      expiresAt?: string;
    } = {
      message: "Wallet linked successfully",
      user,
    };

    if (requestUsedBearer(request) && sessionUser.email && sessionUser.name) {
      const issued = await issueMobileToken({
        id: user.id,
        email: sessionUser.email,
        name: sessionUser.name,
        role: user.role,
        walletAddress: user.walletAddress,
      });
      payload.token = issued.token;
      payload.expiresAt = issued.expiresAt;
    }

    return NextResponse.json(payload);
  } catch (error) {
    console.error("[link-wallet]", error);
    return NextResponse.json(
      { error: "Unable to link wallet. Please try again." },
      { status: 500 }
    );
  }
}

export async function GET(request: Request) {
  try {
    const sessionUser = await getRequestUser(request);

    if (!sessionUser?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const user = await prisma.user.findUnique({
      where: { id: sessionUser.id },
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
