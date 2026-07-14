/**
 * Rich demo seed for MediChain AI.
 * Creates users + encrypted sample records (local IPFS) + AI insights +
 * audit trail + emergency data so you can explore the full product flow.
 *
 *   npm run db:seed
 */
/* eslint-disable @typescript-eslint/no-require-imports */
const { PrismaClient } = require("@prisma/client");
const bcrypt = require("bcryptjs");
const {
  createCipheriv,
  createDecipheriv,
  createHash,
  randomBytes,
} = require("crypto");
const fs = require("fs");
const path = require("path");
const { keccak256, stringToHex, getAddress } = require("viem");

const prisma = new PrismaClient();
const DEMO_PASSWORD = "Demo1234";
const LOCAL_IPFS = path.join(process.cwd(), ".data", "ipfs");

// ─── crypto helpers (mirror app server) ─────────────────────────────
function getKek() {
  const secret =
    process.env.RECORD_KEK ||
    process.env.NEXTAUTH_SECRET ||
    "medichain-dev-record-kek-change-me";
  return createHash("sha256").update(secret).digest();
}

function wrapAesKey(keyRawBase64) {
  const kek = getKek();
  const iv = randomBytes(12);
  const cipher = createCipheriv("aes-256-gcm", kek, iv);
  const plain = Buffer.from(keyRawBase64, "utf8");
  const enc = Buffer.concat([cipher.update(plain), cipher.final()]);
  const tag = cipher.getAuthTag();
  return Buffer.concat([iv, tag, enc]).toString("base64");
}

function encryptTextPayload(plainText, fileName) {
  const key = randomBytes(32);
  const iv = randomBytes(12);
  const cipher = createCipheriv("aes-256-gcm", key, iv);
  const enc = Buffer.concat([
    cipher.update(Buffer.from(plainText, "utf8")),
    cipher.final(),
  ]);
  const tag = cipher.getAuthTag();
  // Web Crypto AES-GCM appends tag to ciphertext — match that layout
  const ciphertext = Buffer.concat([enc, tag]);

  const payload = {
    v: 1,
    alg: "AES-GCM",
    iv: iv.toString("base64"),
    ciphertext: ciphertext.toString("base64"),
    mimeType: "text/plain",
    fileName,
  };

  return {
    payload,
    keyRawBase64: key.toString("base64"),
    ivBase64: iv.toString("base64"),
    size: Buffer.byteLength(plainText, "utf8"),
  };
}

function pinLocal(bytes, fileName) {
  fs.mkdirSync(LOCAL_IPFS, { recursive: true });
  const hash = createHash("sha256").update(bytes).digest("hex");
  const cid = `bafydev${hash.slice(0, 46)}`;
  fs.writeFileSync(path.join(LOCAL_IPFS, `${cid}.bin`), bytes);
  fs.writeFileSync(
    path.join(LOCAL_IPFS, `${cid}.json`),
    JSON.stringify({
      cid,
      fileName,
      size: bytes.length,
      seeded: true,
      createdAt: new Date().toISOString(),
    })
  );
  return cid;
}

function onChainRecordId(offChainId, wallet) {
  return keccak256(stringToHex(`${offChainId}:${wallet.toLowerCase()}`));
}

function ipfsCidHash(cid) {
  return keccak256(stringToHex(cid));
}

function daysAgo(n) {
  const d = new Date();
  d.setDate(d.getDate() - n);
  return d;
}

function fakeTx(seed) {
  return (
    "0x" +
    createHash("sha256")
      .update(String(seed))
      .digest("hex")
  );
}

// ─── sample report texts ────────────────────────────────────────────
const REPORTS = {
  lipid: `CITY DIAGNOSTICS — Lipid Panel
Patient: Ayesha Khan
Collected: 2026-03-10 08:15  Fasting: Yes

Total cholesterol     218 mg/dL     Ref: < 200     H
HDL                   46 mg/dL      Ref: > 40
LDL                   142 mg/dL     Ref: < 100     H
Triglycerides         168 mg/dL     Ref: < 150     H

Notes: Lifestyle counseling recommended. Recheck in 12 weeks.
`,
  cmp: `CITY DIAGNOSTICS — Comprehensive Metabolic Panel
Patient: Ayesha Khan
Collected: 2026-03-10 08:15

Glucose (fasting)     116 mg/dL     Ref: 70–99     H
BUN                   15 mg/dL      Ref: 7–20
Creatinine            0.85 mg/dL    Ref: 0.6–1.2
eGFR                  94 mL/min     Ref: > 60
Sodium                140 mmol/L    Ref: 136–145
Potassium             4.2 mmol/L    Ref: 3.5–5.1
ALT                   21 U/L        Ref: 7–56
AST                   19 U/L        Ref: 10–40
`,
  hba1c: `METRO LABS — HbA1c
Patient: Ayesha Khan
Date: 2026-02-20

HbA1c                 6.2 %         Ref: < 5.7     H

Interpretation: Consistent with suboptimal glycemic control.
Discuss targets with primary care physician.
`,
  rx_metformin: `HARBOR FAMILY CLINIC — Prescription
Dr. Anika Patel
Patient: Ayesha Khan
Date: 2026-03-01

Metformin 500 mg tablets
Sig: Take 1 tablet by mouth twice daily with meals
Qty: 180  Refills: 2
`,
  rx_lisinopril: `HARBOR FAMILY CLINIC — Prescription
Dr. Anika Patel
Patient: Ayesha Khan
Date: 2026-02-15

Lisinopril 10 mg tablets
Sig: Take 1 tablet by mouth once daily
Qty: 90  Refills: 3
Monitor home BP weekly.
`,
  imaging: `RIVERSIDE IMAGING — Chest X-ray (PA/LAT)
Patient: Ayesha Khan
Date: 2026-01-28
Radiologist: Dr. Luis Ortega

Findings: Lungs clear. Heart size normal. No acute cardiopulmonary process.
Impression: Unremarkable study.
`,
  discharge: `RIVERSIDE GENERAL — Discharge Summary
Patient: Ayesha Khan
Admission: 2026-01-05  Discharge: 2026-01-06
Attending: Dr. Mei Chen

Reason: Observation for chest tightness (non-cardiac workup negative).
Medications on discharge: continue home regimen.
Follow-up: PCP within 7 days.
`,
  bilal_cbc: `CITY DIAGNOSTICS — Complete Blood Count
Patient: Bilal Ahmed
Date: 2026-03-12

WBC                   6.8 K/uL      Ref: 4.5–11.0
RBC                   5.1 M/uL      Ref: 4.5–5.9
Hemoglobin            14.8 g/dL     Ref: 13.5–17.5
Hematocrit            44 %          Ref: 41–50
Platelets             240 K/uL      Ref: 150–400
`,
  bilal_rx: `SPORTS MED CLINIC — Prescription
Dr. Hassan Raza
Patient: Bilal Ahmed
Date: 2026-03-08

Ibuprofen 400 mg
Sig: Take 1 tablet every 8 hours with food as needed for pain
Qty: 30  Refills: 0
`,
  sara_thyroid: `METRO LABS — Thyroid Panel
Patient: Sara Malik
Date: 2026-03-05

TSH                   2.1 mIU/L     Ref: 0.4–4.0
Free T4               1.2 ng/dL     Ref: 0.8–1.8
Free T3               3.1 pg/mL     Ref: 2.3–4.2

Impression: Euthyroid. Routine follow-up.
`,
  sara_rx: `WOMEN'S HEALTH CENTER — Prescription
Dr. Fatima Noor
Patient: Sara Malik
Date: 2026-02-28

Vitamin D3 2000 IU
Sig: Take 1 capsule daily with food
Qty: 90  Refills: 1
`,
};

// ─── users ──────────────────────────────────────────────────────────
const users = [
  {
    name: "Ayesha Khan",
    email: "patient@demo.medichain",
    role: "PATIENT",
    walletAddress: "0x1111111111111111111111111111111111111111",
  },
  {
    name: "Bilal Ahmed",
    email: "patient2@demo.medichain",
    role: "PATIENT",
    walletAddress: "0x1111111111111111111111111111111111111112",
  },
  {
    name: "Sara Malik",
    email: "client@demo.medichain",
    role: "PATIENT",
    walletAddress: "0x1111111111111111111111111111111111111113",
  },
  {
    name: "Dr. Hassan Raza",
    email: "doctor@demo.medichain",
    role: "DOCTOR",
    walletAddress: "0x2222222222222222222222222222222222222221",
  },
  {
    name: "Dr. Fatima Noor",
    email: "doctor2@demo.medichain",
    role: "DOCTOR",
    walletAddress: "0x2222222222222222222222222222222222222222",
  },
  {
    name: "City Hospital Admin",
    email: "hospital@demo.medichain",
    role: "HOSPITAL_ADMIN",
    walletAddress: "0x3333333333333333333333333333333333333331",
  },
  {
    name: "Riverside Clinic Admin",
    email: "hospital2@demo.medichain",
    role: "HOSPITAL_ADMIN",
    walletAddress: "0x3333333333333333333333333333333333333332",
  },
];

async function createEncryptedRecord(user, def) {
  const id = def.id;
  const { payload, keyRawBase64, ivBase64, size } = encryptTextPayload(
    def.text,
    def.fileName
  );
  const envelope = Buffer.from(JSON.stringify(payload), "utf8");
  const cid = pinLocal(envelope, `${def.fileName}.enc.json`);
  const wallet = user.walletAddress.toLowerCase();

  return prisma.medicalRecord.upsert({
    where: { id },
    update: {
      title: def.title,
      type: def.type,
      facility: def.facility,
      provider: def.provider,
      summary: def.summary,
      mimeType: "text/plain",
      fileName: def.fileName,
      fileSize: size,
      ipfsCid: cid,
      ipfsCidHash: ipfsCidHash(cid),
      onChainRecordId: onChainRecordId(id, wallet),
      patientWallet: wallet,
      wrappedAesKey: wrapAesKey(keyRawBase64),
      iv: ivBase64,
      status: "confirmed",
      txHash: fakeTx(`tx-${id}`),
      chainId: 80002,
      createdAt: def.createdAt,
    },
    create: {
      id,
      userId: user.id,
      title: def.title,
      type: def.type,
      facility: def.facility,
      provider: def.provider,
      summary: def.summary,
      mimeType: "text/plain",
      fileName: def.fileName,
      fileSize: size,
      ipfsCid: cid,
      ipfsCidHash: ipfsCidHash(cid),
      onChainRecordId: onChainRecordId(id, wallet),
      patientWallet: wallet,
      wrappedAesKey: wrapAesKey(keyRawBase64),
      iv: ivBase64,
      status: "confirmed",
      txHash: fakeTx(`tx-${id}`),
      chainId: 80002,
      createdAt: def.createdAt,
    },
  });
}

async function main() {
  const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 12);
  console.log("═══════════════════════════════════════════════════");
  console.log("  MediChain AI — rich demo seed");
  console.log("  Password for all accounts:", DEMO_PASSWORD);
  console.log("═══════════════════════════════════════════════════\n");

  // Clear dependent demo data for clean re-seed of content
  // (users are upserted; we delete their records/insights/audits first by email)
  const demoEmails = users.map((u) => u.email);
  const existing = await prisma.user.findMany({
    where: { email: { in: demoEmails } },
    select: { id: true, email: true },
  });
  const existingIds = existing.map((u) => u.id);
  if (existingIds.length) {
    await prisma.aiInsight.deleteMany({ where: { userId: { in: existingIds } } });
    await prisma.medicalRecord.deleteMany({
      where: { userId: { in: existingIds } },
    });
    await prisma.auditEvent.deleteMany({
      where: { userId: { in: existingIds } },
    });
    await prisma.emergencyClaim.deleteMany({
      where: {
        OR: [
          {
            patientWallet: {
              in: users
                .filter((u) => u.role === "PATIENT")
                .map((u) => u.walletAddress.toLowerCase()),
            },
          },
          {
            providerWallet: {
              in: users
                .filter((u) => u.role !== "PATIENT")
                .map((u) => u.walletAddress.toLowerCase()),
            },
          },
        ],
      },
    });
  }

  const byEmail = {};

  for (const u of users) {
    const user = await prisma.user.upsert({
      where: { email: u.email },
      update: {
        name: u.name,
        passwordHash,
        role: u.role,
        walletAddress: u.walletAddress.toLowerCase(),
      },
      create: {
        name: u.name,
        email: u.email,
        passwordHash,
        role: u.role,
        walletAddress: u.walletAddress.toLowerCase(),
      },
    });
    byEmail[u.email] = { ...user, walletAddress: u.walletAddress.toLowerCase() };
    console.log(`  ✓ user  ${u.role.padEnd(16)} ${u.email.padEnd(28)} ${u.name}`);
  }

  const ayesha = byEmail["patient@demo.medichain"];
  const bilal = byEmail["patient2@demo.medichain"];
  const sara = byEmail["client@demo.medichain"];
  const hassan = byEmail["doctor@demo.medichain"];
  const fatima = byEmail["doctor2@demo.medichain"];
  const hospital = byEmail["hospital@demo.medichain"];

  // ─── Emergency critical info (all patients) ─────────────────────
  const criticalByPatient = [
    {
      user: ayesha,
      token: "demo-emergency-token-ayesha",
      bloodGroup: "B+",
      allergies: "Penicillin, Peanuts",
      chronicConditions: "Type 2 diabetes, Mild hypertension",
      currentMedications: "Metformin 500mg BID; Lisinopril 10mg daily",
      emergencyContact: "Imran Khan · +92 300 1234567",
      notes: "Prefers Urdu/English. Wears medical alert bracelet.",
    },
    {
      user: bilal,
      token: "demo-emergency-token-bilal",
      bloodGroup: "O+",
      allergies: "None known",
      chronicConditions: "Seasonal asthma (mild)",
      currentMedications: "Salbutamol inhaler PRN",
      emergencyContact: "Nadia Ahmed · +92 321 7654321",
      notes: "Athlete — may under-report pain.",
    },
    {
      user: sara,
      token: "demo-emergency-token-sara",
      bloodGroup: "A+",
      allergies: "Sulfa drugs",
      chronicConditions: "Migraine with aura",
      currentMedications: "Sumatriptan 50mg PRN; Vitamin D3 2000 IU daily",
      emergencyContact: "Omar Malik · +92 333 9988776",
      notes: "Avoid bright lights during migraine attacks.",
    },
  ];

  for (const c of criticalByPatient) {
    await prisma.emergencyCriticalInfo.upsert({
      where: { userId: c.user.id },
      update: {
        bloodGroup: c.bloodGroup,
        allergies: c.allergies,
        chronicConditions: c.chronicConditions,
        currentMedications: c.currentMedications,
        emergencyContact: c.emergencyContact,
        notes: c.notes,
        published: true,
      },
      create: {
        userId: c.user.id,
        bloodGroup: c.bloodGroup,
        allergies: c.allergies,
        chronicConditions: c.chronicConditions,
        currentMedications: c.currentMedications,
        emergencyContact: c.emergencyContact,
        notes: c.notes,
        published: true,
      },
    });
    await prisma.emergencyAccessToken.upsert({
      where: { userId: c.user.id },
      update: {
        token: c.token,
        patientWallet: c.user.walletAddress,
        active: true,
      },
      create: {
        userId: c.user.id,
        token: c.token,
        patientWallet: c.user.walletAddress,
        active: true,
      },
    });
    console.log(`  ✓ emergency card + QR  ${c.user.email}  token=${c.token}`);
  }

  // Emergency claim: Dr Hassan claimed Ayesha's ER card (still active)
  await prisma.emergencyClaim.create({
    data: {
      patientWallet: ayesha.walletAddress,
      providerWallet: hassan.walletAddress,
      providerUserId: hassan.id,
      durationSeconds: 3600,
      expiresAt: new Date(Date.now() + 50 * 60 * 1000),
      txHash: fakeTx("emergency-claim-ayesha-hassan"),
      chainId: 80002,
      createdAt: daysAgo(0),
    },
  });
  console.log("  ✓ emergency claim   Dr Hassan → Ayesha (active ~50 min)");

  // ─── Medical records (encrypted, decryptable) ───────────────────
  const ayeshaRecords = [
    {
      id: "seed_rec_ayesha_lipid",
      title: "Lipid panel — Mar 2026",
      type: "lab",
      facility: "City Diagnostics",
      provider: "Lab Corp Network",
      summary: "LDL and triglycerides elevated vs target; HDL adequate.",
      fileName: "lipid-panel-2026-03-10.txt",
      text: REPORTS.lipid,
      createdAt: daysAgo(4),
    },
    {
      id: "seed_rec_ayesha_cmp",
      title: "Comprehensive metabolic panel",
      type: "lab",
      facility: "City Diagnostics",
      provider: "Lab Corp Network",
      summary: "Fasting glucose elevated; renal and liver markers normal.",
      fileName: "cmp-2026-03-10.txt",
      text: REPORTS.cmp,
      createdAt: daysAgo(4),
    },
    {
      id: "seed_rec_ayesha_hba1c",
      title: "HbA1c — Feb 2026",
      type: "lab",
      facility: "Metro Labs",
      provider: "Metro Labs",
      summary: "HbA1c 6.2% — discuss glycemic goals with PCP.",
      fileName: "hba1c-2026-02-20.txt",
      text: REPORTS.hba1c,
      createdAt: daysAgo(22),
    },
    {
      id: "seed_rec_ayesha_rx_met",
      title: "Metformin 500mg — refill",
      type: "prescription",
      facility: "Harbor Family Clinic",
      provider: "Dr. Anika Patel",
      summary: "Twice daily with meals. 90-day supply.",
      fileName: "rx-metformin-2026-03-01.txt",
      text: REPORTS.rx_metformin,
      createdAt: daysAgo(13),
    },
    {
      id: "seed_rec_ayesha_rx_lis",
      title: "Lisinopril 10mg",
      type: "prescription",
      facility: "Harbor Family Clinic",
      provider: "Dr. Anika Patel",
      summary: "Once daily. Monitor home BP weekly.",
      fileName: "rx-lisinopril-2026-02-15.txt",
      text: REPORTS.rx_lisinopril,
      createdAt: daysAgo(27),
    },
    {
      id: "seed_rec_ayesha_xray",
      title: "Chest X-ray (PA/LAT)",
      type: "imaging",
      facility: "Riverside Imaging Center",
      provider: "Dr. Luis Ortega",
      summary: "No acute cardiopulmonary process identified.",
      fileName: "cxr-2026-01-28.txt",
      text: REPORTS.imaging,
      createdAt: daysAgo(46),
    },
    {
      id: "seed_rec_ayesha_discharge",
      title: "Observation discharge summary",
      type: "discharge",
      facility: "Riverside General Hospital",
      provider: "Dr. Mei Chen",
      summary: "Discharged stable after non-cardiac chest pain observation.",
      fileName: "discharge-2026-01-06.txt",
      text: REPORTS.discharge,
      createdAt: daysAgo(68),
    },
  ];

  const bilalRecords = [
    {
      id: "seed_rec_bilal_cbc",
      title: "Complete blood count",
      type: "lab",
      facility: "City Diagnostics",
      provider: "Lab Corp Network",
      summary: "CBC within reference ranges.",
      fileName: "cbc-2026-03-12.txt",
      text: REPORTS.bilal_cbc,
      createdAt: daysAgo(2),
    },
    {
      id: "seed_rec_bilal_rx",
      title: "Ibuprofen 400mg PRN",
      type: "prescription",
      facility: "Sports Med Clinic",
      provider: "Dr. Hassan Raza",
      summary: "Short course for musculoskeletal pain.",
      fileName: "rx-ibuprofen-2026-03-08.txt",
      text: REPORTS.bilal_rx,
      createdAt: daysAgo(6),
    },
  ];

  const saraRecords = [
    {
      id: "seed_rec_sara_thyroid",
      title: "Thyroid panel",
      type: "lab",
      facility: "Metro Labs",
      provider: "Metro Labs",
      summary: "TSH and free T4/T3 within normal limits.",
      fileName: "thyroid-2026-03-05.txt",
      text: REPORTS.sara_thyroid,
      createdAt: daysAgo(9),
    },
    {
      id: "seed_rec_sara_rx",
      title: "Vitamin D3 2000 IU",
      type: "prescription",
      facility: "Women's Health Center",
      provider: "Dr. Fatima Noor",
      summary: "Daily supplement with food.",
      fileName: "rx-vitd-2026-02-28.txt",
      text: REPORTS.sara_rx,
      createdAt: daysAgo(14),
    },
  ];

  console.log("\nEncrypting & pinning sample records…");
  for (const def of ayeshaRecords) {
    await createEncryptedRecord(ayesha, def);
    console.log(`  ✓ record  Ayesha  ${def.title}`);
  }
  for (const def of bilalRecords) {
    await createEncryptedRecord(bilal, def);
    console.log(`  ✓ record  Bilal   ${def.title}`);
  }
  for (const def of saraRecords) {
    await createEncryptedRecord(sara, def);
    console.log(`  ✓ record  Sara    ${def.title}`);
  }

  // ─── AI insights (linked to records) ────────────────────────────
  console.log("\nSeeding AI insights…");
  const insights = [
    {
      id: "seed_insight_ayesha_lipid",
      userId: ayesha.id,
      recordId: "seed_rec_ayesha_lipid",
      recordTitle: "Lipid panel — Mar 2026",
      recordType: "lab",
      summary:
        "Your recent lipid panel shows total cholesterol and LDL (“bad” cholesterol) above common targets, and triglycerides a bit high. HDL is in an acceptable range. This pattern often leads clinicians to discuss diet, activity, and whether medication targets need adjusting — it is not a diagnosis by itself.",
      flaggedValues: [
        {
          name: "LDL cholesterol",
          value: "142 mg/dL",
          referenceRange: "< 100 mg/dL (common target)",
          severity: "moderate",
          explanation:
            "Higher LDL is associated with cardiovascular risk over time. Your doctor interprets this with age, BP, diabetes, and family history.",
        },
        {
          name: "Triglycerides",
          value: "168 mg/dL",
          referenceRange: "< 150 mg/dL",
          severity: "low",
          explanation:
            "Mildly elevated triglycerides can relate to meals, sugars, alcohol, or metabolic health. Fasting status matters.",
        },
        {
          name: "Total cholesterol",
          value: "218 mg/dL",
          referenceRange: "< 200 mg/dL",
          severity: "moderate",
          explanation:
            "Total cholesterol is a summary number; LDL and HDL give more actionable detail.",
        },
      ],
      questions: [
        "What LDL target is right for me given my diabetes?",
        "Should I change diet or start/adjust a statin?",
        "When should we repeat this panel?",
      ],
      sourceExcerpt: REPORTS.lipid.slice(0, 800),
      createdAt: daysAgo(3),
    },
    {
      id: "seed_insight_ayesha_hba1c",
      userId: ayesha.id,
      recordId: "seed_rec_ayesha_hba1c",
      recordTitle: "HbA1c — Feb 2026",
      recordType: "lab",
      summary:
        "Your HbA1c of 6.2% reflects average blood sugar over roughly 2–3 months. Many guidelines treat values at or above 5.7% as a signal to review lifestyle and medications with a clinician. Combined with your elevated fasting glucose on the CMP, this is worth a focused conversation — not an emergency by itself.",
      flaggedValues: [
        {
          name: "HbA1c",
          value: "6.2%",
          referenceRange: "Often < 5.7% without diabetes diagnosis context",
          severity: "moderate",
          explanation:
            "HbA1c is used to track long-term sugar control. Targets differ by person (age, hypoglycemia risk, comorbidities).",
        },
      ],
      questions: [
        "What HbA1c goal should I aim for?",
        "Do my Metformin dose or diet need changes?",
        "How often should we recheck HbA1c?",
      ],
      sourceExcerpt: REPORTS.hba1c,
      createdAt: daysAgo(20),
    },
    {
      id: "seed_insight_ayesha_cmp",
      userId: ayesha.id,
      recordId: "seed_rec_ayesha_cmp",
      recordTitle: "Comprehensive metabolic panel",
      recordType: "lab",
      summary:
        "Kidney and liver markers on this CMP look reassuring. The main callout is fasting glucose at 116 mg/dL, which sits above typical fasting ranges and aligns with your diabetes history. Electrolytes are stable.",
      flaggedValues: [
        {
          name: "Glucose (fasting)",
          value: "116 mg/dL",
          referenceRange: "70–99 mg/dL (typical fasting)",
          severity: "moderate",
          explanation:
            "Elevated fasting glucose should be interpreted with HbA1c, meds, and recent illness — not in isolation.",
        },
      ],
      questions: [
        "Is 116 consistent with my home glucometer readings?",
        "Should I adjust evening Metformin?",
      ],
      sourceExcerpt: REPORTS.cmp.slice(0, 600),
      createdAt: daysAgo(3),
    },
    {
      id: "seed_insight_bilal_cbc",
      userId: bilal.id,
      recordId: "seed_rec_bilal_cbc",
      recordTitle: "Complete blood count",
      recordType: "lab",
      summary:
        "Bilal’s CBC values fall within common reference ranges. No automated flags for anemia or infection on this snapshot. Always correlate with symptoms (fatigue, fever, bruising).",
      flaggedValues: [
        {
          name: "General review",
          value: "Within range",
          referenceRange: "",
          severity: "info",
          explanation:
            "No strong automated abnormalities detected. Clinical context still matters.",
        },
      ],
      questions: [
        "Do I need any sports-related blood work beyond CBC?",
      ],
      sourceExcerpt: REPORTS.bilal_cbc,
      createdAt: daysAgo(1),
    },
    {
      id: "seed_insight_sara_thyroid",
      userId: sara.id,
      recordId: "seed_rec_sara_thyroid",
      recordTitle: "Thyroid panel",
      recordType: "lab",
      summary:
        "Sara’s TSH, free T4, and free T3 are within typical ranges (euthyroid picture on paper). Migraine care and supplements remain separate topics for her clinician.",
      flaggedValues: [
        {
          name: "TSH",
          value: "2.1 mIU/L",
          referenceRange: "0.4–4.0",
          severity: "info",
          explanation: "Mid-range TSH; no automated hypo/hyperthyroid flag.",
        },
      ],
      questions: [
        "Could migraine symptoms ever relate to thyroid changes?",
        "How often should thyroid labs be repeated?",
      ],
      sourceExcerpt: REPORTS.sara_thyroid,
      createdAt: daysAgo(8),
    },
  ];

  for (const ins of insights) {
    await prisma.aiInsight.create({
      data: {
        id: ins.id,
        userId: ins.userId,
        recordId: ins.recordId,
        recordTitle: ins.recordTitle,
        recordType: ins.recordType,
        summary: ins.summary,
        flaggedValuesJson: JSON.stringify(ins.flaggedValues),
        questionsJson: JSON.stringify(ins.questions),
        sourceExcerpt: ins.sourceExcerpt,
        model: "demo-seed",
        createdAt: ins.createdAt,
      },
    });
    console.log(`  ✓ insight ${ins.recordTitle}`);
  }

  // ─── Audit trail (rich timeline) ────────────────────────────────
  console.log("\nSeeding audit events…");
  const audits = [
    // Ayesha lifecycle
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "critical_update",
      meta: "Published emergency critical info",
      createdAt: daysAgo(90),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_ayesha_discharge",
      txHash: fakeTx("tx-seed_rec_ayesha_discharge"),
      meta: "Uploaded discharge summary",
      createdAt: daysAgo(68),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_ayesha_xray",
      txHash: fakeTx("tx-seed_rec_ayesha_xray"),
      meta: "Uploaded chest X-ray report",
      createdAt: daysAgo(46),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_ayesha_hba1c",
      txHash: fakeTx("tx-seed_rec_ayesha_hba1c"),
      meta: "Uploaded HbA1c",
      createdAt: daysAgo(22),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "grant",
      provider: fatima.walletAddress,
      recordId: "seed_rec_ayesha_hba1c",
      txHash: fakeTx("grant-ayesha-fatima-hba1c"),
      meta: "Granted Dr Fatima access to HbA1c (30 days)",
      createdAt: daysAgo(21),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: fatima.walletAddress,
      eventType: "view",
      provider: fatima.walletAddress,
      recordId: "seed_rec_ayesha_hba1c",
      meta: "Provider viewed HbA1c after grant",
      createdAt: daysAgo(20),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_ayesha_rx_lis",
      meta: "Uploaded Lisinopril Rx",
      createdAt: daysAgo(27),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_ayesha_rx_met",
      meta: "Uploaded Metformin Rx",
      createdAt: daysAgo(13),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "grant",
      provider: hassan.walletAddress,
      recordId: "ALL_RECORDS",
      txHash: fakeTx("grant-ayesha-hassan-all"),
      meta: "Granted Dr Hassan vault-wide access (7 days)",
      createdAt: daysAgo(5),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_ayesha_lipid",
      txHash: fakeTx("tx-seed_rec_ayesha_lipid"),
      meta: "Uploaded lipid panel",
      createdAt: daysAgo(4),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_ayesha_cmp",
      txHash: fakeTx("tx-seed_rec_ayesha_cmp"),
      meta: "Uploaded CMP",
      createdAt: daysAgo(4),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: hassan.walletAddress,
      eventType: "view",
      provider: hassan.walletAddress,
      recordId: "seed_rec_ayesha_lipid",
      meta: "Dr Hassan viewed lipid panel",
      createdAt: daysAgo(3),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "revoke",
      provider: fatima.walletAddress,
      recordId: "seed_rec_ayesha_hba1c",
      txHash: fakeTx("revoke-ayesha-fatima"),
      meta: "Revoked Dr Fatima access to HbA1c",
      createdAt: daysAgo(2),
    },
    {
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: hassan.walletAddress,
      eventType: "emergency",
      provider: hassan.walletAddress,
      txHash: fakeTx("emergency-claim-ayesha-hassan"),
      meta: "duration=3600 emergencyAccess",
      createdAt: daysAgo(0),
    },
    // Bilal
    {
      userId: bilal.id,
      patientWallet: bilal.walletAddress,
      actorWallet: bilal.walletAddress,
      eventType: "critical_update",
      meta: "Published emergency critical info",
      createdAt: daysAgo(30),
    },
    {
      userId: bilal.id,
      patientWallet: bilal.walletAddress,
      actorWallet: bilal.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_bilal_rx",
      meta: "Uploaded ibuprofen Rx",
      createdAt: daysAgo(6),
    },
    {
      userId: bilal.id,
      patientWallet: bilal.walletAddress,
      actorWallet: bilal.walletAddress,
      eventType: "grant",
      provider: hassan.walletAddress,
      recordId: "seed_rec_bilal_cbc",
      meta: "Granted Dr Hassan access to CBC",
      createdAt: daysAgo(2),
    },
    {
      userId: bilal.id,
      patientWallet: bilal.walletAddress,
      actorWallet: bilal.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_bilal_cbc",
      meta: "Uploaded CBC",
      createdAt: daysAgo(2),
    },
    // Sara
    {
      userId: sara.id,
      patientWallet: sara.walletAddress,
      actorWallet: sara.walletAddress,
      eventType: "critical_update",
      meta: "Published emergency critical info",
      createdAt: daysAgo(40),
    },
    {
      userId: sara.id,
      patientWallet: sara.walletAddress,
      actorWallet: sara.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_sara_rx",
      meta: "Uploaded Vitamin D Rx",
      createdAt: daysAgo(14),
    },
    {
      userId: sara.id,
      patientWallet: sara.walletAddress,
      actorWallet: sara.walletAddress,
      eventType: "upload",
      recordId: "seed_rec_sara_thyroid",
      meta: "Uploaded thyroid panel",
      createdAt: daysAgo(9),
    },
    {
      userId: sara.id,
      patientWallet: sara.walletAddress,
      actorWallet: sara.walletAddress,
      eventType: "grant",
      provider: fatima.walletAddress,
      recordId: "seed_rec_sara_thyroid",
      meta: "Granted Dr Fatima access to thyroid panel",
      createdAt: daysAgo(8),
    },
    {
      userId: sara.id,
      patientWallet: sara.walletAddress,
      actorWallet: fatima.walletAddress,
      eventType: "view",
      provider: fatima.walletAddress,
      recordId: "seed_rec_sara_thyroid",
      meta: "Dr Fatima viewed thyroid panel",
      createdAt: daysAgo(8),
    },
  ];

  for (const a of audits) {
    await prisma.auditEvent.create({
      data: {
        userId: a.userId,
        patientWallet: a.patientWallet,
        actorWallet: a.actorWallet,
        eventType: a.eventType,
        provider: a.provider,
        recordId: a.recordId,
        txHash: a.txHash,
        chainId: 80002,
        meta: a.meta,
        createdAt: a.createdAt,
      },
    });
  }
  console.log(`  ✓ ${audits.length} audit events`);

  console.log("\n═══════════════════════════════════════════════════");
  console.log("  SEED COMPLETE — how to explore");
  console.log("═══════════════════════════════════════════════════");
  console.log(`
Password for ALL accounts:  ${DEMO_PASSWORD}

PATIENTS (clients)
  patient@demo.medichain   Ayesha Khan   → 7 records, 3 AI insights, full audit
  patient2@demo.medichain  Bilal Ahmed   → 2 records, 1 AI insight
  client@demo.medichain    Sara Malik    → 2 records, 1 AI insight

DOCTORS
  doctor@demo.medichain    Dr. Hassan Raza
  doctor2@demo.medichain   Dr. Fatima Noor

HOSPITAL ADMINS
  hospital@demo.medichain
  hospital2@demo.medichain

TRY THIS FLOW (Ayesha):
  1. Login patient@demo.medichain / ${DEMO_PASSWORD}
  2. Dashboard → My Records  (see 7 encrypted docs)
  3. Open "Lipid panel" → Document tab → Decrypt & view
  4. AI Insight tab → or AI Insights page (pre-seeded analyses)
  5. Audit Log → filter grant / upload / emergency
  6. Emergency Access → QR already set
  7. Open /emergency/demo-emergency-token-ayesha
     (Dr Hassan has an active emergency claim in seed data)

  npm run db:seed   # re-run anytime to reset demo content
`);
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
