/**
 * Rich India-focused demo seed for MediChain AI.
 * Diverse Hindu / Muslim / Sikh / Christian names across patients,
 * doctors, and hospital networks — plus encrypted records, AI insights,
 * grants, emergency cards, and a full audit story.
 *
 *   npm run db:seed
 *   Password for ALL accounts: Demo1234
 */
/* eslint-disable @typescript-eslint/no-require-imports */
const { PrismaClient } = require("@prisma/client");
const bcrypt = require("bcryptjs");
const {
  createCipheriv,
  createHash,
  randomBytes,
} = require("crypto");
const fs = require("fs");
const path = require("path");
const { keccak256, stringToHex } = require("viem");
const {
  FACILITIES,
  LABS,
  PATIENTS,
  DOCTORS,
  HOSPITALS,
} = require("./seed-data");

const prisma = new PrismaClient();
const DEMO_PASSWORD = "Demo1234";
const LOCAL_IPFS = path.join(process.cwd(), ".data", "ipfs");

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
  return "0x" + createHash("sha256").update(String(seed)).digest("hex");
}

function pick(arr, i) {
  return arr[i % arr.length];
}

function slug(email) {
  return email.split("@")[0].replace(/\./g, "_");
}

function reportFor(patient, kind, extras = {}) {
  const lab = extras.lab || "City Diagnostics";
  const doctor = extras.doctor || "Attending Physician";
  const date = extras.date || "2026-03-01";
  const name = patient.name;

  const templates = {
    lipid: `${lab} — Lipid Panel
Patient: ${name}
Collected: ${date}  Fasting: Yes

Total cholesterol     ${extras.tc || 218} mg/dL     Ref: < 200
HDL                   ${extras.hdl || 46} mg/dL      Ref: > 40
LDL                   ${extras.ldl || 142} mg/dL     Ref: < 100
Triglycerides         ${extras.tg || 168} mg/dL     Ref: < 150

Notes: Lifestyle counselling recommended. Recheck in 12 weeks.
`,
    cmp: `${lab} — Comprehensive Metabolic Panel
Patient: ${name}
Collected: ${date}

Glucose (fasting)     ${extras.glu || 116} mg/dL     Ref: 70–99
BUN                   15 mg/dL      Ref: 7–20
Creatinine            ${extras.cr || 0.85} mg/dL    Ref: 0.6–1.2
eGFR                  ${extras.egfr || 94} mL/min     Ref: > 60
Sodium                140 mmol/L    Ref: 136–145
Potassium             4.2 mmol/L    Ref: 3.5–5.1
ALT                   21 U/L        Ref: 7–56
AST                   19 U/L        Ref: 10–40
`,
    hba1c: `${lab} — HbA1c
Patient: ${name}
Date: ${date}

HbA1c                 ${extras.hba1c || 6.2} %         Ref: < 5.7

Interpretation: Discuss targets with primary care physician.
`,
    cbc: `${lab} — Complete Blood Count
Patient: ${name}
Date: ${date}

WBC                   ${extras.wbc || 6.8} K/uL      Ref: 4.5–11.0
RBC                   5.1 M/uL      Ref: 4.5–5.9
Hemoglobin            ${extras.hb || 14.8} g/dL     Ref: 13.5–17.5
Hematocrit            44 %          Ref: 41–50
Platelets             240 K/uL      Ref: 150–400
`,
    thyroid: `${lab} — Thyroid Panel
Patient: ${name}
Date: ${date}

TSH                   ${extras.tsh || 2.1} mIU/L     Ref: 0.4–4.0
Free T4               1.2 ng/dL     Ref: 0.8–1.8
Free T3               3.1 pg/mL     Ref: 2.3–4.2
`,
    rx: `${extras.facility || "Clinic"} — Prescription
${doctor}
Patient: ${name}
Date: ${date}

${extras.drug || "Medication"}
Sig: ${extras.sig || "As directed"}
Qty: ${extras.qty || 30}  Refills: ${extras.refills ?? 1}
`,
    imaging: `${extras.facility || "Imaging Centre"} — ${extras.study || "Chest X-ray"}
Patient: ${name}
Date: ${date}
Radiologist: ${doctor}

Findings: ${extras.findings || "No acute abnormality identified."}
Impression: ${extras.impression || "Unremarkable study."}
`,
    discharge: `${extras.facility || "Hospital"} — Discharge Summary
Patient: ${name}
Admission: ${extras.admit || "2026-01-05"}  Discharge: ${extras.discharge || "2026-01-06"}
Attending: ${doctor}

Reason: ${extras.reason || "Observation — stable at discharge."}
Medications on discharge: continue home regimen.
Follow-up: PCP within 7 days.
`,
    other: `${extras.facility || "Clinic"} — Clinical Note
Patient: ${name}
Date: ${date}
Clinician: ${doctor}

${extras.note || "Routine follow-up. Patient counselled on lifestyle and adherence."}
`,
  };

  return templates[kind] || templates.other;
}

function buildRecordsForPatient(patient, index, doctors) {
  const s = slug(patient.email);
  const lab = pick(LABS, index);
  const facility = pick(FACILITIES, index + 3);
  const pcp = pick(doctors, index);
  const records = [];

  const add = (partial) => {
    records.push({
      id: `seed_rec_${s}_${partial.key}`,
      title: partial.title,
      type: partial.type,
      facility: partial.facility,
      provider: partial.provider,
      summary: partial.summary,
      fileName: partial.fileName,
      text: partial.text,
      createdAt: daysAgo(partial.daysAgo),
    });
  };

  // Everyone gets CBC + a prescription
  add({
    key: "cbc",
    title: `Complete blood count — ${patient.city}`,
    type: "lab",
    facility: lab,
    provider: lab,
    summary: "CBC reviewed for baseline health screening.",
    fileName: `cbc-${s}.txt`,
    text: reportFor(patient, "cbc", {
      lab,
      date: "2026-03-10",
      hb: patient.profile === "anemia" ? 9.8 : 13.2 + (index % 3) * 0.4,
    }),
    daysAgo: 3 + (index % 5),
  });

  add({
    key: "rx1",
    title: patient.meds.split(";")[0].trim().slice(0, 48),
    type: "prescription",
    facility: facility,
    provider: pcp.name,
    summary: `Active prescription for ${patient.name}.`,
    fileName: `rx-${s}.txt`,
    text: reportFor(patient, "rx", {
      facility,
      doctor: pcp.name,
      drug: patient.meds.split(";")[0].trim(),
      sig: "Take as directed by your physician",
      qty: 90,
      refills: 2,
      date: "2026-02-20",
    }),
    daysAgo: 10 + (index % 7),
  });

  // Profile-specific extras
  const profile = patient.profile;
  if (["diabetes", "prediabetes", "t1d", "pcos"].includes(profile)) {
    add({
      key: "hba1c",
      title: "HbA1c — glycaemic control",
      type: "lab",
      facility: lab,
      provider: lab,
      summary: "HbA1c for long-term sugar tracking.",
      fileName: `hba1c-${s}.txt`,
      text: reportFor(patient, "hba1c", {
        lab,
        hba1c: profile === "t1d" ? 7.4 : profile === "prediabetes" ? 5.9 : 6.3,
      }),
      daysAgo: 18,
    });
    add({
      key: "cmp",
      title: "Comprehensive metabolic panel",
      type: "lab",
      facility: lab,
      provider: lab,
      summary: "Metabolic panel with fasting glucose.",
      fileName: `cmp-${s}.txt`,
      text: reportFor(patient, "cmp", {
        lab,
        glu: profile === "t1d" ? 148 : 112,
      }),
      daysAgo: 5,
    });
  }

  if (["lipid", "cardiac", "diabetes"].includes(profile)) {
    add({
      key: "lipid",
      title: "Lipid panel",
      type: "lab",
      facility: lab,
      provider: lab,
      summary: "Cholesterol panel for CV risk discussion.",
      fileName: `lipid-${s}.txt`,
      text: reportFor(patient, "lipid", {
        lab,
        ldl: profile === "cardiac" ? 118 : 138,
        tc: 210,
      }),
      daysAgo: 7,
    });
  }

  if (["thyroid", "pcos"].includes(profile)) {
    add({
      key: "thyroid",
      title: "Thyroid panel",
      type: "lab",
      facility: lab,
      provider: lab,
      summary: "TSH / free T4 panel.",
      fileName: `thyroid-${s}.txt`,
      text: reportFor(patient, "thyroid", {
        lab,
        tsh: profile === "thyroid" ? 6.8 : 2.4,
      }),
      daysAgo: 12,
    });
  }

  if (["asthma", "athlete", "sleep"].includes(profile)) {
    add({
      key: "cxr",
      title: "Chest X-ray (PA)",
      type: "imaging",
      facility: facility,
      provider: "Dr. Radiology Desk",
      summary: "Chest imaging for respiratory workup.",
      fileName: `cxr-${s}.txt`,
      text: reportFor(patient, "imaging", {
        facility,
        doctor: "Dr. Radiology Desk",
        study: "Chest X-ray (PA)",
        findings:
          profile === "asthma"
            ? "Hyperinflation mild; no consolidation."
            : "Lungs clear. Heart size normal.",
      }),
      daysAgo: 20,
    });
  }

  if (["cardiac", "htn", "renal"].includes(profile)) {
    add({
      key: "ecg",
      title: "12-lead ECG report",
      type: "other",
      facility: facility,
      provider: "Dr. Rajesh Khanna",
      summary: "ECG documented for cardiac risk assessment.",
      fileName: `ecg-${s}.txt`,
      text: reportFor(patient, "other", {
        facility,
        doctor: "Dr. Rajesh Khanna",
        note:
          profile === "cardiac"
            ? "Sinus rhythm. Old inferior Q waves. No acute ST elevation."
            : "Sinus rhythm. Normal axis. No acute ischaemic changes.",
      }),
      daysAgo: 15,
    });
  }

  if (["ortho", "rheuma"].includes(profile)) {
    add({
      key: "xray_joint",
      title: profile === "ortho" ? "Knee X-ray (bilateral)" : "Hand X-ray",
      type: "imaging",
      facility: facility,
      provider: "Dr. Harpreet Gill",
      summary: "Joint imaging for chronic pain workup.",
      fileName: `joint-${s}.txt`,
      text: reportFor(patient, "imaging", {
        facility,
        doctor: "Dr. Harpreet Gill",
        study: profile === "ortho" ? "Bilateral knee X-ray" : "Bilateral hand X-ray",
        findings:
          profile === "ortho"
            ? "Medial joint space narrowing; osteophytes."
            : "Periarticular osteopenia; soft tissue swelling.",
      }),
      daysAgo: 25,
    });
  }

  if (profile === "antenatal") {
    add({
      key: "anc",
      title: "Antenatal visit note — 28 weeks",
      type: "other",
      facility: facility,
      provider: "Dr. Sana Qadri",
      summary: "Routine ANC; foetal growth appropriate.",
      fileName: `anc-${s}.txt`,
      text: reportFor(patient, "other", {
        facility,
        doctor: "Dr. Sana Qadri",
        note: "G2P1 at 28 weeks. BP 118/74. Fundal height appropriate. Next visit in 2 weeks. TT booster due.",
      }),
      daysAgo: 4,
    });
  }

  if (profile === "eye") {
    add({
      key: "ophtho",
      title: "Post-cataract follow-up note",
      type: "other",
      facility: "Aravind Eye Hospital Network",
      provider: "Dr. Mathew Abraham",
      summary: "Right eye phaco follow-up — healing well.",
      fileName: `eye-${s}.txt`,
      text: reportFor(patient, "other", {
        facility: "Aravind Eye Hospital Network",
        doctor: "Dr. Mathew Abraham",
        note: "POD-14 right eye. UCVA 6/9. Quiet anterior chamber. Continue drops taper.",
      }),
      daysAgo: 8,
    });
  }

  // Occasional discharge for variety
  if (index % 4 === 0) {
    add({
      key: "discharge",
      title: "Short-stay discharge summary",
      type: "discharge",
      facility: facility,
      provider: pcp.name,
      summary: "Discharged stable after short observation.",
      fileName: `discharge-${s}.txt`,
      text: reportFor(patient, "discharge", {
        facility,
        doctor: pcp.name,
        reason: "Short observation — symptoms resolved.",
      }),
      daysAgo: 40 + (index % 10),
    });
  }

  return records;
}

function insightFor(record, userId) {
  const flagged =
    record.type === "lab"
      ? [
          {
            name: "Key finding",
            value: "See summary",
            referenceRange: "Clinical context required",
            severity: "info",
            explanation:
              "This educational note highlights items often discussed with clinicians. It is not a diagnosis.",
          },
        ]
      : [];

  return {
    id: `seed_insight_${record.id.replace(/^seed_rec_/, "")}`,
    userId,
    recordId: record.id,
    recordTitle: record.title,
    recordType: record.type,
    summary: `**Plain-language note for ${record.title}.** ${record.summary} Ask your doctor how this fits your overall plan — MediChain AI does not diagnose or prescribe.`,
    flaggedValues: flagged,
    questions: [
      "What does this mean for my daily routine?",
      "When should we repeat this test or visit?",
      "Do any of my medicines need review?",
    ],
    sourceExcerpt: record.text.slice(0, 600),
    createdAt: new Date(record.createdAt.getTime() + 3600_000),
  };
}

async function createEncryptedRecord(user, def) {
  const { payload, keyRawBase64, ivBase64, size } = encryptTextPayload(
    def.text,
    def.fileName
  );
  const envelope = Buffer.from(JSON.stringify(payload), "utf8");
  const cid = pinLocal(envelope, `${def.fileName}.enc.json`);
  const wallet = user.walletAddress.toLowerCase();

  return prisma.medicalRecord.upsert({
    where: { id: def.id },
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
      onChainRecordId: onChainRecordId(def.id, wallet),
      patientWallet: wallet,
      wrappedAesKey: wrapAesKey(keyRawBase64),
      iv: ivBase64,
      status: "confirmed",
      txHash: fakeTx(`tx-${def.id}`),
      chainId: 80002,
      createdAt: def.createdAt,
    },
    create: {
      id: def.id,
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
      onChainRecordId: onChainRecordId(def.id, wallet),
      patientWallet: wallet,
      wrappedAesKey: wrapAesKey(keyRawBase64),
      iv: ivBase64,
      status: "confirmed",
      txHash: fakeTx(`tx-${def.id}`),
      chainId: 80002,
      createdAt: def.createdAt,
    },
  });
}

async function main() {
  const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 12);
  console.log("═══════════════════════════════════════════════════");
  console.log("  MediChain AI — India-rich demo seed");
  console.log("  Password for ALL accounts:", DEMO_PASSWORD);
  console.log("═══════════════════════════════════════════════════\n");

  const allUsers = [
    ...PATIENTS.map((p) => ({
      name: p.name,
      email: p.email,
      role: "PATIENT",
      walletAddress: p.wallet,
    })),
    ...DOCTORS.map((d) => ({
      name: d.name,
      email: d.email,
      role: "DOCTOR",
      walletAddress: d.wallet,
    })),
    ...HOSPITALS.map((h) => ({
      name: h.name,
      email: h.email,
      role: "HOSPITAL_ADMIN",
      walletAddress: h.wallet,
    })),
  ];

  // Wipe previous demo universe (all *@demo.medichain)
  const existing = await prisma.user.findMany({
    where: { email: { endsWith: "@demo.medichain" } },
    select: { id: true, walletAddress: true },
  });
  const existingIds = existing.map((u) => u.id);
  if (existingIds.length) {
    console.log(`Clearing ${existingIds.length} prior demo users…`);
    await prisma.aiInsight.deleteMany({ where: { userId: { in: existingIds } } });
    await prisma.medicalRecord.deleteMany({
      where: { userId: { in: existingIds } },
    });
    await prisma.auditEvent.deleteMany({
      where: {
        OR: [
          { userId: { in: existingIds } },
          { patientWallet: { in: existing.map((u) => u.walletAddress || "").filter(Boolean) } },
        ],
      },
    });
    await prisma.emergencyClaim.deleteMany({});
    await prisma.emergencyAccessToken.deleteMany({
      where: { userId: { in: existingIds } },
    });
    await prisma.emergencyCriticalInfo.deleteMany({
      where: { userId: { in: existingIds } },
    });
    // Remove users not in the new roster (keep upserts for those who remain)
    const keepEmails = new Set(allUsers.map((u) => u.email));
    const stale = await prisma.user.findMany({
      where: {
        email: { endsWith: "@demo.medichain" },
        NOT: { email: { in: [...keepEmails] } },
      },
      select: { id: true },
    });
    if (stale.length) {
      await prisma.user.deleteMany({
        where: { id: { in: stale.map((u) => u.id) } },
      });
    }
  }

  const byEmail = {};
  console.log("Upserting users…");
  for (const u of allUsers) {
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
    byEmail[u.email] = {
      ...user,
      walletAddress: u.walletAddress.toLowerCase(),
    };
    console.log(
      `  ✓ ${u.role.padEnd(16)} ${u.email.padEnd(40)} ${u.name}`
    );
  }

  const doctorUsers = DOCTORS.map((d) => byEmail[d.email]);
  const hassan = byEmail["doctor@demo.medichain"];
  const fatima = byEmail["doctor2@demo.medichain"];
  const anika = byEmail["anika.patel@demo.medichain"];
  const sana = byEmail["sana.qadri@demo.medichain"];
  const rajesh = byEmail["rajesh.khanna@demo.medichain"];

  // Emergency cards for all patients
  console.log("\nEmergency cards + QR tokens…");
  for (let i = 0; i < PATIENTS.length; i++) {
    const p = PATIENTS[i];
    const user = byEmail[p.email];
    const token = `demo-er-${slug(p.email)}`;
    await prisma.emergencyCriticalInfo.upsert({
      where: { userId: user.id },
      update: {
        bloodGroup: p.bloodGroup,
        allergies: p.allergies,
        chronicConditions: p.conditions,
        currentMedications: p.meds,
        emergencyContact: p.contact,
        notes: p.notes,
        published: true,
        payloadHash: fakeTx(`crit-${p.email}`).slice(0, 66),
      },
      create: {
        userId: user.id,
        bloodGroup: p.bloodGroup,
        allergies: p.allergies,
        chronicConditions: p.conditions,
        currentMedications: p.meds,
        emergencyContact: p.contact,
        notes: p.notes,
        published: true,
        payloadHash: fakeTx(`crit-${p.email}`).slice(0, 66),
      },
    });
    await prisma.emergencyAccessToken.upsert({
      where: { userId: user.id },
      update: {
        token,
        patientWallet: user.walletAddress,
        active: true,
      },
      create: {
        userId: user.id,
        token,
        patientWallet: user.walletAddress,
        active: true,
      },
    });
    // Keep classic Ayesha token alias used in docs
    if (p.email === "patient@demo.medichain") {
      await prisma.emergencyAccessToken.update({
        where: { userId: user.id },
        data: { token: "demo-emergency-token-ayesha" },
      });
    }
  }
  console.log(`  ✓ ${PATIENTS.length} emergency cards published`);

  // Active ER claim: Hassan → Ayesha
  await prisma.emergencyClaim.create({
    data: {
      patientWallet: byEmail["patient@demo.medichain"].walletAddress,
      providerWallet: hassan.walletAddress,
      providerUserId: hassan.id,
      durationSeconds: 3600,
      expiresAt: new Date(Date.now() + 50 * 60 * 1000),
      txHash: fakeTx("emergency-claim-ayesha-hassan"),
      chainId: 80002,
      createdAt: daysAgo(0),
    },
  });
  // Another claim: Sana → Sneha antenatal (active)
  await prisma.emergencyClaim.create({
    data: {
      patientWallet: byEmail["sneha.deshmukh@demo.medichain"].walletAddress,
      providerWallet: sana.walletAddress,
      providerUserId: sana.id,
      durationSeconds: 7200,
      expiresAt: new Date(Date.now() + 90 * 60 * 1000),
      txHash: fakeTx("emergency-claim-sneha-sana"),
      chainId: 80002,
      createdAt: daysAgo(0),
    },
  });
  console.log("  ✓ active emergency claims (Hassan→Ayesha, Sana→Sneha)");

  // Records + insights
  console.log("\nEncrypting medical records + AI insights…");
  let recordCount = 0;
  let insightCount = 0;
  const patientRecordMap = {};

  for (let i = 0; i < PATIENTS.length; i++) {
    const p = PATIENTS[i];
    const user = byEmail[p.email];
    const defs = buildRecordsForPatient(p, i, DOCTORS);
    patientRecordMap[p.email] = defs;
    for (const def of defs) {
      await createEncryptedRecord(user, def);
      recordCount++;
      // Insight on labs + imaging
      if (def.type === "lab" || def.type === "imaging" || i < 5) {
        const ins = insightFor(def, user.id);
        await prisma.aiInsight.upsert({
          where: { id: ins.id },
          update: {
            recordTitle: ins.recordTitle,
            recordType: ins.recordType,
            summary: ins.summary,
            flaggedValuesJson: JSON.stringify(ins.flaggedValues),
            questionsJson: JSON.stringify(ins.questions),
            sourceExcerpt: ins.sourceExcerpt,
            model: "mistral-small-latest",
            createdAt: ins.createdAt,
          },
          create: {
            id: ins.id,
            userId: ins.userId,
            recordId: ins.recordId,
            recordTitle: ins.recordTitle,
            recordType: ins.recordType,
            summary: ins.summary,
            flaggedValuesJson: JSON.stringify(ins.flaggedValues),
            questionsJson: JSON.stringify(ins.questions),
            sourceExcerpt: ins.sourceExcerpt,
            model: "mistral-small-latest",
            createdAt: ins.createdAt,
          },
        });
        insightCount++;
      }
    }
    console.log(`  ✓ ${p.name.padEnd(22)} ${defs.length} records`);
  }

  // Grants + audit story
  console.log("\nSeeding grants & audit timeline…");
  const audits = [];

  const pushAudit = (row) => audits.push(row);

  // Primary story: Ayesha vault-wide to Hassan; HbA1c grant/revoke Fatima
  const ayesha = byEmail["patient@demo.medichain"];
  const ayeshaRecs = patientRecordMap["patient@demo.medichain"];

  for (const def of ayeshaRecs) {
    pushAudit({
      userId: ayesha.id,
      patientWallet: ayesha.walletAddress,
      actorWallet: ayesha.walletAddress,
      eventType: "upload",
      recordId: def.id,
      txHash: fakeTx(`tx-${def.id}`),
      meta: `Uploaded ${def.title}`,
      createdAt: def.createdAt,
    });
  }

  pushAudit({
    userId: ayesha.id,
    patientWallet: ayesha.walletAddress,
    actorWallet: ayesha.walletAddress,
    eventType: "critical_update",
    meta: "Published emergency critical info",
    createdAt: daysAgo(30),
  });

  const ayeshaHba1c = ayeshaRecs.find((r) => r.id.includes("hba1c"));

  pushAudit({
    userId: ayesha.id,
    patientWallet: ayesha.walletAddress,
    actorWallet: ayesha.walletAddress,
    eventType: "grant",
    provider: fatima.walletAddress,
    recordId: ayeshaHba1c?.id || "ALL_RECORDS",
    txHash: fakeTx("grant-ayesha-fatima"),
    meta: "Granted Dr Fatima Noor access to HbA1c (30 days)",
    createdAt: daysAgo(21),
  });

  pushAudit({
    userId: ayesha.id,
    patientWallet: ayesha.walletAddress,
    actorWallet: fatima.walletAddress,
    eventType: "view",
    provider: fatima.walletAddress,
    recordId: ayeshaHba1c?.id,
    meta: "Dr Fatima viewed HbA1c",
    createdAt: daysAgo(20),
  });

  pushAudit({
    userId: ayesha.id,
    patientWallet: ayesha.walletAddress,
    actorWallet: ayesha.walletAddress,
    eventType: "grant",
    provider: hassan.walletAddress,
    recordId: "ALL_RECORDS",
    txHash: fakeTx("grant-ayesha-hassan-all"),
    meta: "Granted Dr Hassan Raza vault-wide access",
    createdAt: daysAgo(5),
  });

  // Hassan also follows several chronic-care patients (rich doctor dashboard)
  for (const email of [
    "lakshmi.narayan@demo.medichain",
    "mohammed.irfan@demo.medichain",
    "joseph.thomas@demo.medichain",
    "rahul.verma@demo.medichain",
    "nusrat.jahan@demo.medichain",
    "imran.siddiqui@demo.medichain",
  ]) {
    const u = byEmail[email];
    if (!u) continue;
    pushAudit({
      userId: u.id,
      patientWallet: u.walletAddress,
      actorWallet: u.walletAddress,
      eventType: "grant",
      provider: hassan.walletAddress,
      recordId: "ALL_RECORDS",
      meta: `Granted Dr Hassan Raza vault-wide access`,
      createdAt: daysAgo(4),
    });
  }

  pushAudit({
    userId: ayesha.id,
    patientWallet: ayesha.walletAddress,
    actorWallet: hassan.walletAddress,
    eventType: "view",
    provider: hassan.walletAddress,
    recordId: ayeshaRecs[0]?.id,
    meta: "Dr Hassan viewed lipid / latest labs",
    createdAt: daysAgo(3),
  });

  pushAudit({
    userId: ayesha.id,
    patientWallet: ayesha.walletAddress,
    actorWallet: ayesha.walletAddress,
    eventType: "revoke",
    provider: fatima.walletAddress,
    recordId: ayeshaHba1c?.id,
    txHash: fakeTx("revoke-ayesha-fatima"),
    meta: "Revoked Dr Fatima access to HbA1c",
    createdAt: daysAgo(2),
  });

  pushAudit({
    userId: ayesha.id,
    patientWallet: ayesha.walletAddress,
    actorWallet: hassan.walletAddress,
    eventType: "emergency",
    provider: hassan.walletAddress,
    meta: "Emergency access claimed by Dr Hassan",
    createdAt: daysAgo(0),
  });

  // Anika = family physician vault access for several patients
  const anikaPatients = [
    "priya.sharma@demo.medichain",
    "rahul.verma@demo.medichain",
    "joseph.thomas@demo.medichain",
    "aditya.kapoor@demo.medichain",
  ];
  for (const email of anikaPatients) {
    const u = byEmail[email];
    pushAudit({
      userId: u.id,
      patientWallet: u.walletAddress,
      actorWallet: u.walletAddress,
      eventType: "grant",
      provider: anika.walletAddress,
      recordId: "ALL_RECORDS",
      meta: `Granted ${anika.name} vault-wide access`,
      createdAt: daysAgo(8),
    });
  }

  // Cardiology network
  for (const email of [
    "lakshmi.narayan@demo.medichain",
    "mohammed.irfan@demo.medichain",
    "patient@demo.medichain",
  ]) {
    const u = byEmail[email];
    const recs = patientRecordMap[email] || [];
    const target =
      recs.find((r) => r.id.includes("lipid") || r.id.includes("ecg")) ||
      recs[0];
    if (!target) continue;
    pushAudit({
      userId: u.id,
      patientWallet: u.walletAddress,
      actorWallet: u.walletAddress,
      eventType: "grant",
      provider: rajesh.walletAddress,
      recordId: target.id,
      meta: `Granted ${rajesh.name} access to ${target.title}`,
      createdAt: daysAgo(6),
    });
  }

  // OB-GYN
  pushAudit({
    userId: byEmail["sneha.deshmukh@demo.medichain"].id,
    patientWallet: byEmail["sneha.deshmukh@demo.medichain"].walletAddress,
    actorWallet: byEmail["sneha.deshmukh@demo.medichain"].walletAddress,
    eventType: "grant",
    provider: sana.walletAddress,
    recordId: "ALL_RECORDS",
    meta: "Granted Dr Sana Qadri vault-wide antenatal access",
    createdAt: daysAgo(4),
  });

  // Bilal CBC to Hassan
  const bilal = byEmail["patient2@demo.medichain"];
  const bilalCbc = (patientRecordMap["patient2@demo.medichain"] || []).find((r) =>
    r.id.includes("cbc")
  );
  pushAudit({
    userId: bilal.id,
    patientWallet: bilal.walletAddress,
    actorWallet: bilal.walletAddress,
    eventType: "grant",
    provider: hassan.walletAddress,
    recordId: bilalCbc?.id || "ALL_RECORDS",
    meta: "Granted Dr Hassan access to CBC",
    createdAt: daysAgo(2),
  });

  // Sara thyroid to Fatima
  const sara = byEmail["client@demo.medichain"];
  const saraThy = (patientRecordMap["client@demo.medichain"] || []).find((r) =>
    r.id.includes("thyroid")
  );
  pushAudit({
    userId: sara.id,
    patientWallet: sara.walletAddress,
    actorWallet: sara.walletAddress,
    eventType: "grant",
    provider: fatima.walletAddress,
    recordId: saraThy?.id || "ALL_RECORDS",
    meta: "Granted Dr Fatima access to thyroid panel",
    createdAt: daysAgo(7),
  });

  for (const [pEmail, dEmail] of [
    ["gurpreet.singh@demo.medichain", "harpreet.gill@demo.medichain"],
    ["kavitha.nair@demo.medichain", "divya.menon@demo.medichain"],
    ["deepika.banerjee@demo.medichain", "shreya.chatterjee@demo.medichain"],
    ["meenakshi.krishnan@demo.medichain", "mathew.abraham@demo.medichain"],
    ["vikram.reddy@demo.medichain", "doctor2@demo.medichain"],
    ["fatima.begum@demo.medichain", "anika.patel@demo.medichain"],
    ["imran.siddiqui@demo.medichain", "kabir.ansari@demo.medichain"],
    ["zoya.qureshi@demo.medichain", "anika.patel@demo.medichain"],
    ["harshad.mehta@demo.medichain", "divya.menon@demo.medichain"],
    ["nusrat.jahan@demo.medichain", "doctor2@demo.medichain"],
    ["arjun.patel@demo.medichain", "anika.patel@demo.medichain"],
    ["ananya.iyer@demo.medichain", "sana.qadri@demo.medichain"],
  ]) {
    const u = byEmail[pEmail];
    const d = byEmail[dEmail];
    if (!u || !d) continue;
    pushAudit({
      userId: u.id,
      patientWallet: u.walletAddress,
      actorWallet: u.walletAddress,
      eventType: "grant",
      provider: d.walletAddress,
      recordId: "ALL_RECORDS",
      meta: `Granted ${d.name} vault-wide access`,
      createdAt: daysAgo(3 + Math.floor(Math.random() * 10)),
    });
  }

  // Upload audits for non-Ayesha patients (sample)
  for (const p of PATIENTS.slice(1)) {
    const u = byEmail[p.email];
    const recs = patientRecordMap[p.email] || [];
    for (const def of recs.slice(0, 2)) {
      pushAudit({
        userId: u.id,
        patientWallet: u.walletAddress,
        actorWallet: u.walletAddress,
        eventType: "upload",
        recordId: def.id,
        meta: `Uploaded ${def.title}`,
        createdAt: def.createdAt,
      });
    }
  }

  // Persist audits
  for (const a of audits) {
    if (!a.recordId && a.eventType === "grant") a.recordId = "ALL_RECORDS";
    await prisma.auditEvent.create({
      data: {
        userId: a.userId,
        patientWallet: a.patientWallet,
        actorWallet: a.actorWallet,
        eventType: a.eventType,
        provider: a.provider,
        recordId: a.recordId || undefined,
        txHash: a.txHash,
        chainId: a.txHash ? 80002 : undefined,
        meta: a.meta,
        createdAt: a.createdAt,
      },
    });
  }

  console.log(`  ✓ ${audits.length} audit events`);
  console.log(`  ✓ ${recordCount} encrypted records`);
  console.log(`  ✓ ${insightCount} AI insights`);

  console.log("\n═══════════════════════════════════════════════════");
  console.log("  SEED COMPLETE");
  console.log("═══════════════════════════════════════════════════");
  console.log(`\n  Patients:  ${PATIENTS.length}`);
  console.log(`  Doctors:   ${DOCTORS.length}`);
  console.log(`  Hospitals: ${HOSPITALS.length}`);
  console.log(`  Records:   ${recordCount}`);
  console.log(`  Insights:  ${insightCount}`);
  console.log(`  Audits:    ${audits.length}`);
  console.log("\n  Password for ALL accounts: Demo1234\n");
  console.log("  Primary demos:");
  console.log("    patient@demo.medichain     Ayesha Khan");
  console.log("    doctor@demo.medichain      Dr. Hassan Raza");
  console.log("    hospital@demo.medichain    Apollo Spectra Mumbai");
  console.log("\n  Also try: priya.sharma@ / vikram.reddy@ / sneha.deshmukh@");
  console.log("            anika.patel@ / rajesh.khanna@ / hospital3@\n");
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
