import { getToken } from "next-auth/jwt";
import { type NextRequest, NextResponse } from "next/server";

import { updateSession } from "@/utils/supabase/middleware";

/**
 * Combined middleware:
 * 1) Refresh Supabase auth cookies (when NEXT_PUBLIC_SUPABASE_* is set)
 * 2) Protect /dashboard and /onboarding with NextAuth JWT
 * 3) Require linked wallet before dashboard
 */
export default async function middleware(req: NextRequest) {
  // Keep Supabase sessions fresh (no-op if env missing)
  const response = await updateSession(req);

  const path = req.nextUrl.pathname;
  const needsAuth =
    path.startsWith("/dashboard") || path.startsWith("/onboarding");

  if (!needsAuth) {
    return response;
  }

  const token = await getToken({
    req,
    secret: process.env.NEXTAUTH_SECRET,
  });

  if (!token) {
    const login = new URL("/login", req.url);
    login.searchParams.set("callbackUrl", path);
    return NextResponse.redirect(login);
  }

  if (path.startsWith("/dashboard") && !token.walletAddress) {
    return NextResponse.redirect(new URL("/onboarding/wallet", req.url));
  }

  return response;
}

export const config = {
  matcher: [
    /*
     * All app routes except static assets.
     */
    "/((?!_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp)$).*)",
  ],
};
