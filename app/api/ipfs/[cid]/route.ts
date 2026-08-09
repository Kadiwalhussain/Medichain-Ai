import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";

import { authOptions } from "@/lib/auth";
import { fetchEncryptedBlob } from "@/lib/ipfs/pinata";
import { prisma } from "@/lib/prisma";

export const dynamic = "force-dynamic";

/**
 * Proxy / local gateway for encrypted IPFS blobs.
 * Still ciphertext — decryption happens client-side only after decrypt-key.
 * Requires a signed-in session and a known MedicalRecord CID (no anonymous scrape).
 */
export async function GET(
  _request: Request,
  context: { params: Promise<{ cid: string }> | { cid: string } }
) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const params = await Promise.resolve(context.params);
    const cid = params.cid;
    if (!cid || cid.length < 10) {
      return NextResponse.json({ error: "Invalid CID" }, { status: 400 });
    }

    const known = await prisma.medicalRecord.findFirst({
      where: { ipfsCid: cid },
      select: { id: true },
    });
    if (!known) {
      return NextResponse.json({ error: "Blob not found" }, { status: 404 });
    }

    const bytes = await fetchEncryptedBlob(cid);
    return new NextResponse(new Uint8Array(bytes), {
      status: 200,
      headers: {
        "Content-Type": "application/json",
        "Cache-Control": "private, max-age=60",
        "X-Content-Type-Options": "nosniff",
      },
    });
  } catch (error) {
    console.error("[ipfs/cid]", error);
    return NextResponse.json({ error: "Blob not found" }, { status: 404 });
  }
}
