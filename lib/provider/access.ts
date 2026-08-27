/**
 * Resolve which patients a provider can see from audit grants + emergency claims.
 * Prototype access model (no dedicated grants table).
 */

import { prisma } from "@/lib/prisma";

export type ProviderPatient = {
  id: string;
  name: string;
  email: string;
  walletAddress: string | null;
  grants: {
    recordId: string | null;
    meta: string | null;
    createdAt: string;
    active: boolean;
    scope: "record" | "vault" | "emergency";
  }[];
  records: {
    id: string;
    title: string;
    type: string;
    facility: string | null;
    summary: string | null;
    createdAt: string;
    status: string;
  }[];
  insights: {
    id: string;
    recordTitle: string;
    summary: string;
    flaggedCount: number;
    model: string;
    createdAt: string;
  }[];
  criticalInfo: {
    bloodGroup: string;
    allergies: string;
    chronicConditions: string;
    currentMedications: string;
    emergencyContact: string | null;
    notes: string | null;
  } | null;
  emergencyClaim: {
    id: string;
    expiresAt: string;
    durationSeconds: number;
    active: boolean;
  } | null;
  lastActivityAt: string | null;
  specialtyHint?: string;
};

function walletEq(a?: string | null, b?: string | null) {
  return Boolean(a && b && a.toLowerCase() === b.toLowerCase());
}

export async function getDoctorWorkspace(doctor: {
  id: string;
  walletAddress: string | null;
  name: string | null;
  email: string | null;
}) {
  const wallet = doctor.walletAddress?.toLowerCase() || "";

  const [grantEvents, revokeEvents, emergencyClaims, viewEvents] =
    await Promise.all([
      prisma.auditEvent.findMany({
        where: {
          eventType: "grant",
          OR: [{ provider: wallet }, { actorWallet: wallet }],
        },
        orderBy: { createdAt: "desc" },
      }),
      prisma.auditEvent.findMany({
        where: {
          eventType: "revoke",
          provider: wallet,
        },
        orderBy: { createdAt: "desc" },
      }),
      prisma.emergencyClaim.findMany({
        where: {
          OR: [{ providerUserId: doctor.id }, { providerWallet: wallet }],
        },
        orderBy: { createdAt: "desc" },
      }),
      prisma.auditEvent.findMany({
        where: {
          eventType: "view",
          OR: [{ provider: wallet }, { actorWallet: wallet }],
        },
        orderBy: { createdAt: "desc" },
        take: 40,
      }),
    ]);

  const revokedKeys = new Set(
    revokeEvents.map(
      (r) =>
        `${r.patientWallet.toLowerCase()}::${(r.recordId || "").toUpperCase()}`
    )
  );

  // patientWallet → grant list
  const grantMap = new Map<
    string,
    {
      recordId: string | null;
      meta: string | null;
      createdAt: Date;
      active: boolean;
      scope: "record" | "vault" | "emergency";
    }[]
  >();

  for (const g of grantEvents) {
    const pw = g.patientWallet.toLowerCase();
    const rid = g.recordId || "ALL_RECORDS";
    const key = `${pw}::${rid.toUpperCase()}`;
    const vault = rid === "ALL_RECORDS";
    const active = !revokedKeys.has(key) && !revokedKeys.has(`${pw}::ALL_RECORDS`);
    const list = grantMap.get(pw) || [];
    list.push({
      recordId: g.recordId,
      meta: g.meta,
      createdAt: g.createdAt,
      active: vault ? !revokedKeys.has(`${pw}::ALL_RECORDS`) : active,
      scope: vault ? "vault" : "record",
    });
    grantMap.set(pw, list);
  }

  const now = Date.now();
  for (const c of emergencyClaims) {
    const pw = c.patientWallet.toLowerCase();
    const active = c.expiresAt.getTime() > now;
    const list = grantMap.get(pw) || [];
    list.push({
      recordId: null,
      meta: `Emergency access · ${Math.round(c.durationSeconds / 60)} min window`,
      createdAt: c.createdAt,
      active,
      scope: "emergency",
    });
    grantMap.set(pw, list);
  }

  const patientWallets = Array.from(grantMap.keys());
  if (patientWallets.length === 0) {
    return {
      doctor: {
        id: doctor.id,
        name: doctor.name,
        email: doctor.email,
        walletAddress: doctor.walletAddress,
        specialty: specialtyForDoctor(doctor.email),
      },
      patients: [] as ProviderPatient[],
      stats: {
        sharedPatients: 0,
        activeGrants: 0,
        emergencyClaims: 0,
        recordsAccessible: 0,
        pendingReviews: 0,
      },
      recentActivity: [] as {
        id: string;
        title: string;
        meta: string | null;
        createdAt: string;
        type: string;
      }[],
    };
  }

  const patientsDb = await prisma.user.findMany({
    where: {
      role: "PATIENT",
      walletAddress: { in: patientWallets },
    },
    include: {
      records: {
        orderBy: { createdAt: "desc" },
        select: {
          id: true,
          title: true,
          type: true,
          facility: true,
          summary: true,
          createdAt: true,
          status: true,
          onChainRecordId: true,
        },
      },
      insights: {
        orderBy: { createdAt: "desc" },
        take: 6,
        select: {
          id: true,
          recordTitle: true,
          summary: true,
          flaggedValuesJson: true,
          model: true,
          createdAt: true,
        },
      },
      criticalInfo: true,
    },
  });

  const patients: ProviderPatient[] = patientsDb.map((p) => {
    const pw = (p.walletAddress || "").toLowerCase();
    const grants = grantMap.get(pw) || [];
    const hasVault = grants.some((g) => g.scope === "vault" && g.active);
    // Grants may store off-chain MedicalRecord.id OR on-chain bytes32 hash
    const activeRecordKeys = new Set(
      grants
        .filter((g) => g.active && g.scope === "record" && g.recordId)
        .flatMap((g) => {
          const rid = g.recordId as string;
          return [rid, rid.toLowerCase(), rid.toUpperCase()];
        })
    );
    const emergency = emergencyClaims.find(
      (c) =>
        walletEq(c.patientWallet, p.walletAddress) &&
        c.expiresAt.getTime() > now
    );
    const emergencyAny = emergencyClaims.find((c) =>
      walletEq(c.patientWallet, p.walletAddress)
    );

    // Emergency unlocks critical-info only — NOT full medical files
    const visibleRecords = p.records.filter((r) => {
      if (hasVault) return true;
      if (activeRecordKeys.has(r.id)) return true;
      if (r.onChainRecordId && activeRecordKeys.has(r.onChainRecordId)) {
        return true;
      }
      if (
        r.onChainRecordId &&
        activeRecordKeys.has(r.onChainRecordId.toLowerCase())
      ) {
        return true;
      }
      return false;
    });

    return {
      id: p.id,
      name: p.name,
      email: p.email,
      walletAddress: p.walletAddress,
      grants: grants.map((g) => ({
        ...g,
        createdAt: g.createdAt.toISOString(),
      })),
      records: visibleRecords.map((r) => ({
        id: r.id,
        title: r.title,
        type: r.type,
        facility: r.facility,
        summary: r.summary,
        createdAt: r.createdAt.toISOString(),
        status: r.status,
      })),
      // Only surface insights tied to records the provider can see
      insights: p.insights
        .filter((i) => {
          if (hasVault) return true;
          return visibleRecords.some((r) => r.title === i.recordTitle);
        })
        .map((i) => {
          let flaggedCount = 0;
          try {
            flaggedCount = (JSON.parse(i.flaggedValuesJson) as unknown[])
              .length;
          } catch {
            flaggedCount = 0;
          }
          return {
            id: i.id,
            recordTitle: i.recordTitle,
            summary: i.summary,
            flaggedCount,
            model: i.model,
            createdAt: i.createdAt.toISOString(),
          };
        }),
      criticalInfo:
        emergency && p.criticalInfo
          ? {
              bloodGroup: p.criticalInfo.bloodGroup,
              allergies: p.criticalInfo.allergies,
              chronicConditions: p.criticalInfo.chronicConditions,
              currentMedications: p.criticalInfo.currentMedications,
              emergencyContact: p.criticalInfo.emergencyContact,
              notes: p.criticalInfo.notes,
            }
          : null,
      emergencyClaim: emergencyAny
        ? {
            id: emergencyAny.id,
            expiresAt: emergencyAny.expiresAt.toISOString(),
            durationSeconds: emergencyAny.durationSeconds,
            active: emergencyAny.expiresAt.getTime() > now,
          }
        : null,
      lastActivityAt:
        grants[0]?.createdAt.toISOString() ||
        visibleRecords[0]?.createdAt.toISOString() ||
        null,
    };
  });

  // Sort: emergency active first, then recent activity
  patients.sort((a, b) => {
    const ea = a.emergencyClaim?.active ? 1 : 0;
    const eb = b.emergencyClaim?.active ? 1 : 0;
    if (ea !== eb) return eb - ea;
    return (b.lastActivityAt || "").localeCompare(a.lastActivityAt || "");
  });

  const activeGrants = patients.reduce(
    (n, p) => n + p.grants.filter((g) => g.active).length,
    0
  );
  const recordsAccessible = patients.reduce((n, p) => n + p.records.length, 0);
  const activeEmergency = patients.filter((p) => p.emergencyClaim?.active)
    .length;

  const recentActivity = [
    ...grantEvents.slice(0, 8).map((e) => ({
      id: e.id,
      title: e.meta || "Access grant",
      meta: e.patientWallet,
      createdAt: e.createdAt.toISOString(),
      type: "grant",
    })),
    ...viewEvents.slice(0, 8).map((e) => ({
      id: e.id,
      title: e.meta || "Record view",
      meta: e.recordId,
      createdAt: e.createdAt.toISOString(),
      type: "view",
    })),
    ...emergencyClaims.slice(0, 4).map((e) => ({
      id: e.id,
      title: "Emergency access claim",
      meta: e.patientWallet,
      createdAt: e.createdAt.toISOString(),
      type: "emergency",
    })),
  ]
    .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
    .slice(0, 12);

  return {
    doctor: {
      id: doctor.id,
      name: doctor.name,
      email: doctor.email,
      walletAddress: doctor.walletAddress,
      specialty: specialtyForDoctor(doctor.email),
    },
    patients,
    stats: {
      sharedPatients: patients.length,
      activeGrants,
      emergencyClaims: activeEmergency,
      recordsAccessible,
      pendingReviews: Math.min(3, patients.length),
    },
    recentActivity,
  };
}

function specialtyForDoctor(email?: string | null) {
  const e = (email || "").toLowerCase();
  if (e.includes("doctor2") || e.includes("fatima") || e.includes("nusrat"))
    return "Endocrinology";
  if (e.includes("anika.patel")) return "Family Medicine";
  if (e.includes("rajesh.khanna")) return "Cardiology";
  if (e.includes("sana.qadri")) return "Obstetrics & Gynaecology";
  if (e.includes("harpreet.gill")) return "Orthopaedics";
  if (e.includes("divya.menon")) return "Pulmonology";
  if (e.includes("kabir.ansari")) return "Nephrology";
  if (e.includes("shreya.chatterjee")) return "Rheumatology";
  if (e.includes("mathew.abraham")) return "Ophthalmology";
  if (e.includes("doctor@")) return "Internal Medicine · Cardiology consult";
  return "General Medicine";
}

const HOSPITAL_NETWORKS: Record<
  string,
  { name: string; code: string; region: string; riverside?: boolean }
> = {
  "hospital@demo.medichain": {
    name: "Apollo Spectra Hospital, Mumbai",
    code: "APL-MUM-01",
    region: "Western India · Maharashtra",
  },
  "hospital2@demo.medichain": {
    name: "Fortis Memorial Research Institute, Gurugram",
    code: "FRT-GGN-01",
    region: "NCR · Haryana",
    riverside: true,
  },
  "hospital3@demo.medichain": {
    name: "Manipal Hospital, Bengaluru",
    code: "MNP-BLR-01",
    region: "South India · Karnataka",
  },
  "hospital4@demo.medichain": {
    name: "Christian Medical College, Vellore",
    code: "CMC-VEL-01",
    region: "South India · Tamil Nadu",
  },
};

export async function getHospitalWorkspace(admin: {
  id: string;
  name: string | null;
  email: string | null;
  walletAddress: string | null;
}) {
  const network =
    HOSPITAL_NETWORKS[admin.email || ""] ||
    HOSPITAL_NETWORKS["hospital@demo.medichain"]!;
  const facilityName = network.name;
  const isRiverside = Boolean(network.riverside);

  const [patients, doctors, records, grants, emergencyClaims, audits, insights] =
    await Promise.all([
      prisma.user.count({ where: { role: "PATIENT" } }),
      prisma.user.findMany({
        where: { role: "DOCTOR" },
        select: {
          id: true,
          name: true,
          email: true,
          walletAddress: true,
          createdAt: true,
        },
      }),
      prisma.medicalRecord.count(),
      prisma.auditEvent.count({ where: { eventType: "grant" } }),
      prisma.emergencyClaim.findMany({
        orderBy: { createdAt: "desc" },
        take: 20,
        include: {
          provider: { select: { name: true, email: true } },
        },
      }),
      prisma.auditEvent.findMany({
        orderBy: { createdAt: "desc" },
        take: 25,
      }),
      prisma.aiInsight.count(),
    ]);

  // Provider load from grants
  const providerStats = await Promise.all(
    doctors.map(async (d) => {
      const wallet = d.walletAddress?.toLowerCase() || "";
      const grantCount = await prisma.auditEvent.count({
        where: {
          eventType: "grant",
          provider: wallet,
        },
      });
      const viewCount = await prisma.auditEvent.count({
        where: {
          eventType: "view",
          OR: [{ provider: wallet }, { actorWallet: wallet }],
        },
      });
      return {
        id: d.id,
        name: d.name,
        email: d.email,
        walletAddress: d.walletAddress,
        specialty: specialtyForDoctor(d.email),
        activeGrants: grantCount,
        views: viewCount,
        status: grantCount > 0 ? "active" : "onboarded",
      };
    })
  );

  const recentPatients = await prisma.user.findMany({
    where: { role: "PATIENT" },
    orderBy: { createdAt: "desc" },
    take: 16,
    select: {
      id: true,
      name: true,
      email: true,
      walletAddress: true,
      createdAt: true,
      _count: { select: { records: true, insights: true } },
      criticalInfo: {
        select: { bloodGroup: true, chronicConditions: true, published: true },
      },
    },
  });

  const departments = isRiverside
    ? [
        { name: "Primary Care", beds: 12, occupancy: 0.58, staff: 8 },
        { name: "Outpatient Labs", beds: 0, occupancy: 0.72, staff: 5 },
        { name: "Urgent Care", beds: 6, occupancy: 0.81, staff: 9 },
      ]
    : [
        { name: "Emergency", beds: 24, occupancy: 0.86, staff: 32 },
        { name: "Cardiology", beds: 18, occupancy: 0.74, staff: 14 },
        { name: "Internal Medicine", beds: 40, occupancy: 0.69, staff: 28 },
        { name: "Diagnostics / Imaging", beds: 0, occupancy: 0.63, staff: 16 },
        { name: "Pharmacy", beds: 0, occupancy: 0.55, staff: 11 },
      ];

  const policies = [
    {
      id: "p1",
      title: "Scoped record access",
      detail:
        "Providers only decrypt records listed in an active patient grant (or vault-wide grant).",
      status: "enforced",
    },
    {
      id: "p2",
      title: "Emergency break-glass",
      detail:
        "QR-token emergency claims are time-boxed, audited, and wallet-signed.",
      status: "enforced",
    },
    {
      id: "p3",
      title: "AI retention",
      detail:
        "Clinical AI briefs are generated on demand; educational insights are patient-owned.",
      status: "enforced",
    },
    {
      id: "p4",
      title: "Minimum necessary",
      detail:
        "Hospital admins see metadata + aggregates — not plaintext clinical files.",
      status: "enforced",
    },
  ];

  return {
    facility: {
      name: facilityName,
      code: network.code,
      region: network.region,
      adminName: admin.name,
      adminEmail: admin.email,
      network: "MediChain India Partner Network",
      beds: departments.reduce((n, d) => n + d.beds, 0),
    },
    stats: {
      patients,
      providers: doctors.length,
      records,
      activeGrants: grants,
      emergencyClaims: emergencyClaims.filter((c) => c.expiresAt > new Date())
        .length,
      aiInsights: insights,
      avgOccupancy: Math.round(
        (departments.reduce((n, d) => n + d.occupancy, 0) / departments.length) *
          100
      ),
    },
    providers: providerStats,
    departments,
    policies,
    recentPatients: recentPatients.map((p) => ({
      id: p.id,
      name: p.name,
      email: p.email,
      walletAddress: p.walletAddress,
      records: p._count.records,
      insights: p._count.insights,
      bloodGroup: p.criticalInfo?.published
        ? p.criticalInfo.bloodGroup || "—"
        : "—",
      conditions: p.criticalInfo?.published
        ? p.criticalInfo.chronicConditions || "—"
        : "—",
      emergencyPublished: p.criticalInfo?.published || false,
      createdAt: p.createdAt.toISOString(),
    })),
    emergencyClaims: emergencyClaims.map((c) => ({
      id: c.id,
      patientWallet: c.patientWallet,
      providerName: c.provider?.name || c.providerWallet,
      expiresAt: c.expiresAt.toISOString(),
      active: c.expiresAt > new Date(),
      durationSeconds: c.durationSeconds,
      createdAt: c.createdAt.toISOString(),
    })),
    recentAudit: audits.map((a) => ({
      id: a.id,
      eventType: a.eventType,
      meta: a.meta,
      patientWallet: a.patientWallet,
      actorWallet: a.actorWallet,
      createdAt: a.createdAt.toISOString(),
    })),
  };
}
