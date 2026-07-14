import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { getAddress, type Address, type Hex } from "viem";

import { checkOnChainAccess } from "@/lib/access/check-access";
import { authOptions } from "@/lib/auth";
import { unwrapAesKey } from "@/lib/crypto/key-wrap-server";
import { prisma } from "@/lib/prisma";

/**
 * Return the unwrapped AES key ONLY if the requester is authorized
 * (patient owner or on-chain hasAccess).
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

    let allowed = record.userId === session.user.id;
    let accessReason: string = allowed ? "owner" : "denied";

    if (!allowed) {
      const wallet = session.user.walletAddress;
      if (!wallet) {
        return NextResponse.json(
          {
            error: "Access Denied",
            code: "ACCESS_DENIED",
            message:
              "You do not have permission to decrypt this record. Connect a wallet with on-chain access.",
          },
          { status: 403 }
        );
      }

      let requester: Address;
      let patient: Address;
      try {
        requester = getAddress(wallet);
        patient = getAddress(record.patientWallet);
      } catch {
        return NextResponse.json(
          { error: "Access Denied", code: "ACCESS_DENIED" },
          { status: 403 }
        );
      }

      const access = await checkOnChainAccess({
        requesterWallet: requester,
        patientWallet: patient,
        recordId: record.onChainRecordId as Hex,
      });

      allowed = access.allowed;
      accessReason = access.reason;
    }

    if (!allowed) {
      return NextResponse.json(
        {
          error: "Access Denied",
          code: "ACCESS_DENIED",
          message:
            "On-chain AccessControl reports no active grant for your wallet. Request access from the patient.",
          reason: accessReason,
        },
        { status: 403 }
      );
    }

    // PROTOTYPE: unwrap server-KEK-wrapped key for authorized client only
    const aesKeyRawBase64 = unwrapAesKey(record.wrappedAesKey);

    return NextResponse.json({
      aesKeyRawBase64,
      ipfsCid: record.ipfsCid,
      mimeType: record.mimeType,
      fileName: record.fileName,
      iv: record.iv,
      access: accessReason,
    });
  } catch (error) {
    console.error("[decrypt-key]", error);
    return NextResponse.json(
      { error: "Failed to authorize decryption" },
      { status: 500 }
    );
  }
}
