import { decode } from "next-auth/jwt";
import { getServerSession } from "next-auth";
import type { Role } from "@prisma/client";

import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";

export type RequestUser = {
  id: string;
  email: string | null;
  name: string | null;
  role: Role;
  walletAddress: string | null;
};

/** Default on. Set MOBILE_BEARER_AUTH=0 to ignore Authorization and use cookies only. */
export function isMobileBearerEnabled() {
  return process.env.MOBILE_BEARER_AUTH !== "0";
}

export function requestUsedBearer(req: Request): boolean {
  const header = req.headers.get("authorization");
  return Boolean(header?.startsWith("Bearer ") && isMobileBearerEnabled());
}

export async function getRequestUser(req: Request): Promise<RequestUser | null> {
  const header = req.headers.get("authorization");
  if (header?.startsWith("Bearer ") && isMobileBearerEnabled()) {
    const raw = header.slice("Bearer ".length).trim();
    try {
      const secret = process.env.NEXTAUTH_SECRET;
      if (!secret) {
        console.warn("[auth-request] decode failed");
        return null;
      }
      const token = await decode({
        token: raw,
        secret,
      });
      const id =
        (token?.id as string | undefined) ||
        (token?.sub as string | undefined);
      if (!id) {
        console.warn("[auth-request] decode failed");
        return null;
      }
      const user = await prisma.user.findUnique({
        where: { id },
        select: {
          id: true,
          email: true,
          name: true,
          role: true,
          walletAddress: true,
        },
      });
      return user;
    } catch {
      console.warn("[auth-request] decode failed");
      return null;
    }
  }

  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) return null;
    return {
      id: session.user.id,
      email: session.user.email ?? null,
      name: session.user.name ?? null,
      role: session.user.role,
      walletAddress: session.user.walletAddress ?? null,
    };
  } catch {
    return null;
  }
}
