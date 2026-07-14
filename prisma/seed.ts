/**
 * Seed demo users for local development.
 *
 * Run: npx ts-node --compiler-options '{"module":"CommonJS"}' prisma/seed.ts
 *  or: npm run db:seed
 */

import { PrismaClient, Role } from "@prisma/client";
import bcrypt from "bcryptjs";

const prisma = new PrismaClient();

const DEMO_PASSWORD = "Demo1234";

type SeedUser = {
  name: string;
  email: string;
  role: Role;
  walletAddress: string;
};

const users: SeedUser[] = [
  // Patients (clients)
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
  // Doctors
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
  // Hospital admins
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

async function main() {
  const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 12);

  console.log("Seeding MediChain demo users…");
  console.log(`Password for all accounts: ${DEMO_PASSWORD}\n`);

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

    // Sample critical info for primary patient
    if (u.email === "patient@demo.medichain") {
      await prisma.emergencyCriticalInfo.upsert({
        where: { userId: user.id },
        update: {
          bloodGroup: "B+",
          allergies: "Penicillin, Peanuts",
          chronicConditions: "Type 2 diabetes, Mild hypertension",
          currentMedications: "Metformin 500mg BID; Lisinopril 10mg daily",
          emergencyContact: "Imran Khan · +92 300 1234567",
          notes: "Prefers Urdu/English. Wearer of medical alert bracelet.",
          published: true,
        },
        create: {
          userId: user.id,
          bloodGroup: "B+",
          allergies: "Penicillin, Peanuts",
          chronicConditions: "Type 2 diabetes, Mild hypertension",
          currentMedications: "Metformin 500mg BID; Lisinopril 10mg daily",
          emergencyContact: "Imran Khan · +92 300 1234567",
          notes: "Prefers Urdu/English. Wearer of medical alert bracelet.",
          published: true,
        },
      });

      await prisma.emergencyAccessToken.upsert({
        where: { userId: user.id },
        update: {
          token: "demo-emergency-token-ayesha",
          patientWallet: u.walletAddress.toLowerCase(),
          active: true,
        },
        create: {
          userId: user.id,
          token: "demo-emergency-token-ayesha",
          patientWallet: u.walletAddress.toLowerCase(),
          active: true,
        },
      });

      await prisma.auditEvent.create({
        data: {
          userId: user.id,
          patientWallet: u.walletAddress.toLowerCase(),
          actorWallet: u.walletAddress.toLowerCase(),
          eventType: "critical_update",
          meta: "seed: emergency critical info published",
        },
      });
    }

    console.log(
      `  ✓ ${u.role.padEnd(15)} ${u.email.padEnd(28)} ${u.name}`
    );
  }

  console.log("\nDone. Sign in at /login with any email above.");
  console.log("Patient dashboard: /dashboard");
  console.log("Doctor dashboard:  /dashboard/doctor");
  console.log("Hospital admin:    /dashboard/hospital");
  console.log(
    "Emergency demo:    /emergency/demo-emergency-token-ayesha"
  );
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
