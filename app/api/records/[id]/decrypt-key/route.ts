import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";

import { checkRecordAccess } from "@/lib/access/check-access";
import { logAuditEvent } from "@/lib/audit/log-event";
import { authOptions } from "@/lib/auth";
import { unwrapAesKey } from "@/lib/crypto/key-wrap-server";
import { prisma } from "@/lib/prisma";

export const dynamic = "force-dynamic";

/**
 * Return the unwrapped AES key ONLY if the requester is authorized
 * (patient owner, on-chain hasAccess, or offline audit grant).
 *
 * Client then fetches IPFS ciphertext and decrypts in-browser.
 * Never logs the raw key.
 */
export async function POST(
  _request: Request,
  context: { params: Promise<{ id: string }> | { id: string } }
) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }

    const { id } = await Promise.resolve(context.params);
    const record = await prisma.medicalRecord.findUnique({
      where: { id },
      select: {
        id: true,
        userId: true,
        patientWallet: true,
        onChainRecordId: true,
        wrappedAesKey: true,
        ipfsCid: true,
        mimeType: true,
        fileName: true,
        iv: true,
      },
    });

    if (!record) {
      return NextResponse.json({ error: "Not found" }, { status: 404 });
    }

    const access = await checkRecordAccess({
      sessionUserId: session.user.id,
      sessionWallet: session.user.walletAddress,
      record: {
        id: record.id,
        userId: record.userId,
        patientWallet: record.patientWallet,
        onChainRecordId: record.onChainRecordId,
      },
    });

    if (!access.allowed) {
      return NextResponse.json(
        {
          error: "Access Denied",
          code: "ACCESS_DENIED",
          message:
            access.reason === "no_wallet"
              ? "You do not have permission to decrypt this record. Connect a wallet with an active grant."
              : "No active grant for your wallet. Request access from the patient.",
          reason: access.reason,
        },
        { status: 403 }
      );
    }

    // PROTOTYPE: unwrap server-KEK-wrapped key for authorized client only
    const aesKeyRawBase64 = unwrapAesKey(record.wrappedAesKey);

    // Audit provider views (not patient self-views)
    if (access.reason !== "owner" && session.user.walletAddress) {
      void logAuditEvent({
        userId: record.userId,
        patientWallet: record.patientWallet,
        actorWallet: session.user.walletAddress,
        eventType: "view",
        provider: session.user.walletAddress,
        recordId: record.id,
        meta: `decrypt-key · ${access.reason}`,
      });
    }

    return NextResponse.json({
      aesKeyRawBase64,
      ipfsCid: record.ipfsCid,
      mimeType: record.mimeType,
      fileName: record.fileName,
      iv: record.iv,
      access: access.reason,
    });
  } catch (error) {
    console.error("[decrypt-key]", error);
    return NextResponse.json(
      { error: "Failed to authorize decryption" },
      { status: 500 }
    );
  }
}
