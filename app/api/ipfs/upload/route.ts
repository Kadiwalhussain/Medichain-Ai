import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";

import { authOptions } from "@/lib/auth";
import { isPinataConfigured, pinEncryptedBlob } from "@/lib/ipfs/pinata";

/**
 * Accept pre-encrypted blob only. Never send plaintext medical files here.
 */
export async function POST(request: Request) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const form = await request.formData();
    const file = form.get("file");

    if (!(file instanceof Blob)) {
      return NextResponse.json(
        { error: "Missing encrypted file field" },
        { status: 400 }
      );
    }

    // Soft size limit (encrypted envelope)
    if (file.size > 30 * 1024 * 1024) {
      return NextResponse.json(
        { error: "Encrypted payload too large (max 30MB)" },
        { status: 400 }
      );
    }

    const ab = await file.arrayBuffer();
    const bytes = Buffer.from(ab);
    const name =
      (typeof form.get("fileName") === "string" && form.get("fileName")) ||
      "record.enc.json";

    // Sanity: must look like our JSON envelope (ciphertext, not raw PDF magic)
    const head = bytes.subarray(0, 1).toString("utf8");
    if (head !== "{") {
      return NextResponse.json(
        {
          error:
            "Rejected: payload must be an encrypted JSON envelope. Encrypt client-side first.",
        },
        { status: 400 }
      );
    }

    const result = await pinEncryptedBlob(bytes, String(name));

    return NextResponse.json({
      cid: result.cid,
      gatewayUrl: result.gatewayUrl,
      provider: result.provider,
      pinataConfigured: isPinataConfigured(),
    });
  } catch (error) {
    console.error("[ipfs/upload]", error);
    return NextResponse.json(
      { error: "Failed to pin encrypted blob" },
      { status: 500 }
    );
  }
}
