import { encode } from "next-auth/jwt";
import type { Role } from "@prisma/client";

const MOBILE_TOKEN_MAX_AGE = 30 * 24 * 60 * 60;

export async function issueMobileToken(user: {
  id: string;
  email: string;
  name: string;
  role: Role;
  walletAddress: string | null;
}) {
  const secret = process.env.NEXTAUTH_SECRET;
  if (!secret) {
    throw new Error("NEXTAUTH_SECRET is not set");
  }
  const expiresAt = new Date(Date.now() + MOBILE_TOKEN_MAX_AGE * 1000);
  const token = await encode({
    token: {
      id: user.id,
      sub: user.id,
      email: user.email,
      name: user.name,
      role: user.role,
      walletAddress: user.walletAddress,
    },
    secret,
    maxAge: MOBILE_TOKEN_MAX_AGE,
  });
  return { token, expiresAt: expiresAt.toISOString() };
}
