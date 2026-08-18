import { NextResponse } from "next/server";
import { z } from "zod";
import { createHash, randomBytes } from "crypto";

import { logAuditEvent } from "@/lib/audit/log-event";
import { getRequestUser } from "@/lib/auth-request";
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

export async function GET(request: Request) {
  const user = await getRequestUser(request);
  if (!user?.id) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  const info = await prisma.emergencyCriticalInfo.findUnique({
    where: { userId: user.id },
  });
  const token = await prisma.emergencyAccessToken.findUnique({
    where: { userId: user.id },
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
    const user = await getRequestUser(request);
    if (!user?.id) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    if (user.role !== "PATIENT") {
      return NextResponse.json({ error: "Patients only" }, { status: 403 });
    }
    if (!user.walletAddress) {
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
      where: { userId: user.id },
      create: {
        userId: user.id,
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
      where: { userId: user.id },
    });
    if (!token) {
      token = await prisma.emergencyAccessToken.create({
        data: {
          userId: user.id,
          token: randomBytes(24).toString("hex"),
          patientWallet: user.walletAddress.toLowerCase(),
          active: true,
        },
      });
    }

    await logAuditEvent({
      userId: user.id,
      patientWallet: user.walletAddress,
      actorWallet: user.walletAddress,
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
