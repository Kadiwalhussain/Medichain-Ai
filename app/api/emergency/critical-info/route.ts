import { NextResponse } from "next/server";
import { getServerSession } from "next-auth";
import { z } from "zod";
import { createHash, randomBytes } from "crypto";

import { logAuditEvent } from "@/lib/audit/log-event";
import { authOptions } from "@/lib/auth";
import { hashField, payloadHash } from "@/lib/emergency/hashes";
import { prisma } from "@/lib/prisma";

const schema = z.object({
  bloodGroup: z.string().min(1).max(20),
  allergies: z.string().min(1).max(2000),
  chronicConditions: z.string().min(1).max(2000),
  currentMedications: z.string().min(1).max(2000),
  emergencyContact: z.string().max(500).optional(),
  notes: z.string().max(1000).optional(),
  published: z.boolean().optional(),
});

export async function GET() {
  const session = await getServerSession(authOptions);
  if (!session?.user?.id) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  const info = await prisma.emergencyCriticalInfo.findUnique({
    where: { userId: session.user.id },
  });
  const token = await prisma.emergencyAccessToken.findUnique({
    where: { userId: session.user.id },
  });

  return NextResponse.json({
    info,
    token: token
      ? {
          token: token.token,
          active: token.active,
          patientWallet: token.patientWallet,
        }
      : null,
    hashes: info
      ? {
          bloodGroupHash: hashField(info.bloodGroup),
          allergiesHash: hashField(info.allergies),
          chronicConditionsHash: hashField(info.chronicConditions),
          medicationsHash: hashField(info.currentMedications),
          payloadHash: payloadHash(info),
        }
      : null,
  });
}

export async function PUT(request: Request) {
  try {
    const session = await getServerSession(authOptions);
    if (!session?.user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (session.user.role !== "PATIENT") {
      return NextResponse.json({ error: "Patients only" }, { status: 403 });
    }
    if (!session.user.walletAddress) {
      return NextResponse.json(
        { error: "Link a wallet first" },
        { status: 400 }
      );
    }

    const body = await request.json();
    const parsed = schema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json({ error: "Invalid body" }, { status: 400 });
    }

    const data = parsed.data;
    const ph = payloadHash(data);

    const info = await prisma.emergencyCriticalInfo.upsert({
      where: { userId: session.user.id },
      create: {
        userId: session.user.id,
        bloodGroup: data.bloodGroup,
        allergies: data.allergies,
        chronicConditions: data.chronicConditions,
        currentMedications: data.currentMedications,
        emergencyContact: data.emergencyContact,
        notes: data.notes,
        published: data.published ?? true,
        payloadHash: ph,
      },
      update: {
        bloodGroup: data.bloodGroup,
        allergies: data.allergies,
        chronicConditions: data.chronicConditions,
        currentMedications: data.currentMedications,
        emergencyContact: data.emergencyContact,
        notes: data.notes,
        published: data.published ?? true,
        payloadHash: ph,
      },
    });

    let token = await prisma.emergencyAccessToken.findUnique({
      where: { userId: session.user.id },
    });
    if (!token) {
      token = await prisma.emergencyAccessToken.create({
        data: {
          userId: session.user.id,
          token: randomBytes(24).toString("hex"),
          patientWallet: session.user.walletAddress.toLowerCase(),
          active: true,
        },
      });
    }

    await logAuditEvent({
      userId: session.user.id,
      patientWallet: session.user.walletAddress,
      actorWallet: session.user.walletAddress,
      eventType: "critical_update",
      meta: createHash("sha256").update(ph).digest("hex").slice(0, 16),
    });

    return NextResponse.json({
      info,
      token: {
        token: token.token,
        active: token.active,
        patientWallet: token.patientWallet,
      },
      hashes: {
        bloodGroupHash: hashField(data.bloodGroup),
        allergiesHash: hashField(data.allergies),
        chronicConditionsHash: hashField(data.chronicConditions),
        medicationsHash: hashField(data.currentMedications),
        payloadHash: ph,
      },
    });
  } catch (error) {
    console.error("[critical-info PUT]", error);
    return NextResponse.json({ error: "Save failed" }, { status: 500 });
  }
}
