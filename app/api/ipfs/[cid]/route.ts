import { NextResponse } from "next/server";

import { fetchEncryptedBlob } from "@/lib/ipfs/pinata";

/**
 * Proxy / local gateway for encrypted IPFS blobs.
 * Still ciphertext — decryption happens client-side only after access checks.
 */
export async function GET(
  _request: Request,
  context: { params: Promise<{ cid: string }> | { cid: string } }
) {
  try {
    const params = await Promise.resolve(context.params);
    const cid = params.cid;
    if (!cid || cid.length < 10) {
      return NextResponse.json({ error: "Invalid CID" }, { status: 400 });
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
    return NextResponse.json(
      { error: "Blob not found" },
      { status: 404 }
    );
  }
}
