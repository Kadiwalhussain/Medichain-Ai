<div align="center">

# MediChain AI

### Patient-owned medical records · blockchain access control · AI insights

**Your health records. Safe, shared, simple.**

[![Next.js](https://img.shields.io/badge/Next.js-14-black?style=for-the-badge&logo=next.js)](https://nextjs.org/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5-3178C6?style=for-the-badge&logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
[![Solidity](https://img.shields.io/badge/Solidity-0.8.20-363636?style=for-the-badge&logo=solidity)](https://soliditylang.org/)
[![Polygon](https://img.shields.io/badge/Polygon-Amoy-8247E5?style=for-the-badge&logo=polygon)](https://polygon.technology/)
[![Prisma](https://img.shields.io/badge/Prisma-PostgreSQL-2D3748?style=for-the-badge&logo=prisma)](https://www.prisma.io/)
[![Mistral AI](https://img.shields.io/badge/Mistral-AI-FF7000?style=for-the-badge)](https://mistral.ai/)

[Features](#-features) · [Architecture](#-architecture) · [Quick start](#-quick-start) · [Demo accounts](#-demo-accounts) · [Smart contracts](#-smart-contracts) · [Deploy](#-deployment)

</div>

---

## Overview

**MediChain AI** is a full-stack healthcare platform that puts patients in control of their medical data. Records are encrypted on the client, stored as ciphertext on IPFS, and indexed on-chain with hashes only — never clinical free text. Patients grant and revoke provider access, prepare emergency critical-info cards for ER teams, and use Mistral-powered AI to understand labs and reports in plain language.

| Who | What they get |
| --- | --- |
| **Patients** | Private vault, granular permissions, AI insights, emergency QR card, full audit trail |
| **Doctors** | Shared-patient workspace, visit prep briefs, time-limited emergency claims |
| **Hospital admins** | Facility ops view, staff load, network patients, access policies, AI ops brief |

> **Prototype notice:** This project demonstrates production-minded architecture (encryption, chain commitments, dual audit). Some key-management and emergency fields are intentionally simplified for demos — see [Privacy & security](#-privacy--security).

---

## Why MediChain?

Healthcare data is still fragmented, hard to own, and hard to trust:

- **Scattered** — labs, clinics, and hospitals each keep their own copy  
- **Opaque** — patients rarely know who accessed what, and when  
- **Locked in** — switching providers means retelling your story from scratch  
- **Jargon-heavy** — results arrive without context patients can act on  

MediChain addresses this with three principles:

1. **Store safely** — client-side AES-GCM encryption before anything leaves the device  
2. **Share with permission** — on-chain grants/revokes + emergency time-boxed access  
3. **Understand with AI** — educational summaries and follow-up chat (always with a medical disclaimer)

---

## Features

### Patient vault
- Encrypted document upload (labs, imaging, prescriptions, discharge summaries, and more)
- Step-by-step upload flow: encrypt → pin to IPFS → confirm on-chain (or offline confirm when contracts are unset)
- Record library with filters, detail sheets, and secure in-browser decrypt & view
- Activity feed and health-oriented overview cards

### Access control
- Patient-controlled grants per provider and optional per-record scope
- Expiry support and full revoke lifecycle
- Doctor and hospital workspaces that only surface authorized patients/records

### Emergency access
- Patient-authored critical info (blood group, allergies, meds, conditions, contacts)
- QR / token link → high-contrast emergency card for clinicians
- Wallet-signed `emergencyAccess` with duration limits
- Offline claim path when contracts are not deployed

### AI (Mistral)
- On-demand report analysis (text + vision models for image reports)
- Flagged values, suggested questions for the next visit, follow-up streaming chat
- Clinical brief / visit prep for doctors; facility ops brief for hospital admins
- **Non-dismissible medical disclaimer** on all AI surfaces — guidance, not diagnosis

### Audit & trust
- Append-only on-chain `AuditLog` for protocol events  
- Postgres audit mirror always available (upload, grant, revoke, view, emergency, critical_update)
- Explorer links when a `txHash` is present

### Auth & multi-role UX
- NextAuth email/password for dashboards  
- RainbowKit / wagmi wallet link for chain actions  
- Role-aware routing: Patient · Doctor · Hospital Admin  
- Marketing landing, polished dark/light UI (shadcn/ui + Framer Motion)

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         MediChain AI (Next.js 14)                        │
│  Marketing · Auth · Patient / Doctor / Hospital dashboards · Emergency  │
└────────────┬──────────────────────────┬───────────────────┬─────────────┘
             │                          │                   │
             ▼                          ▼                   ▼
    ┌────────────────┐       ┌──────────────────┐   ┌─────────────────┐
    │  PostgreSQL    │       │  IPFS (Pinata or │   │  Polygon Amoy / │
    │  (Prisma)      │       │  local .data/)   │   │  Sepolia        │
    │  metadata,     │       │  ciphertext only │   │  hashes +       │
    │  wrapped keys, │       │                  │   │  permissions +  │
    │  audit mirror, │       │                  │   │  audit trail    │
    │  AI summaries  │       │                  │   │                 │
    └────────────────┘       └──────────────────┘   └─────────────────┘
             │
             ▼
    ┌────────────────┐
    │  Mistral AI    │  server-side only (analyze · chat · briefs)
    └────────────────┘
```

### Data flow (upload)

```
Browser                    Server / IPFS                 Blockchain
───────                    ────────────                 ──────────
1. Select file
2. AES-GCM encrypt
   (key generated client-side)
3. Upload ciphertext  ──►  Pin to IPFS (CID)
4. Wrap AES key       ──►  Store metadata + wrapped key
                           in Postgres (prototype KEK)
5. Wallet tx          ──────────────────────────────►  PatientRecords
                                                        recordId +
                                                        keccak256(CID)
6. Audit event        ──►  Postgres mirror  +  ─────►  AuditLog
```

**Rule of thumb:** clinical free text never goes on-chain. IPFS holds ciphertext only. Postgres holds metadata, prototype key wraps, emergency fields (demo), and educational AI text.

---

## Tech stack

| Layer | Stack |
| --- | --- |
| **App** | Next.js 14 (App Router), TypeScript, React 18 |
| **UI** | Tailwind CSS, shadcn/ui (Radix), Framer Motion, Recharts, Lucide |
| **State / data** | Zustand, TanStack Query, React Hook Form + Zod |
| **Auth** | NextAuth (credentials), bcryptjs |
| **Web3** | wagmi, viem, RainbowKit, Hardhat, ethers, Solidity 0.8.20 |
| **Storage** | Pinata IPFS (or local `.data/ipfs` fallback) |
| **Database** | PostgreSQL + Prisma (Supabase-friendly) |
| **AI** | Mistral (`mistral-small-latest`, `pixtral-12b-2409` for vision) |
| **Deploy** | Vercel (frontend) · Polygon Amoy / Sepolia (contracts) |

---

## Smart contracts

Solidity contracts live in [`/contracts`](./contracts):

| Contract | Role |
| --- | --- |
| **`AuditLog.sol`** | Append-only, queryable trail. Writers only. Metadata / hashes — never clinical content. |
| **`AccessControl.sol`** (`AccessControlRegistry`) | Grants, revokes, critical-info hash commitments, time-limited `emergencyAccess`. |
| **`PatientRecords.sol`** | On-chain index: `recordId` + `ipfsCidHash` + uploader + timestamp. Patient or authorized writer only. |

### Notable actions (hashed tags)

- `UPLOAD_RECORD`
- `GRANT_ACCESS` / `REVOKE_ACCESS`
- `CRITICAL_INFO_UPDATE`
- `EMERGENCY_ACCESS`

Deploy scripts: [`scripts/deploy.ts`](./scripts/deploy.ts) via Hardhat.

```bash
npm run contracts:compile
npm run contracts:test
npm run contracts:deploy:amoy    # or :local
```

Copy printed addresses into `.env`:

```bash
NEXT_PUBLIC_AUDIT_LOG_ADDRESS=0x...
NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS=0x...
NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS=0x...
NEXT_PUBLIC_CHAIN=polygonAmoy   # or sepolia
```

Without contract addresses, the app still works in **offline / hybrid mode**: encrypt + pin, Postgres audit, and emergency claims offline.

---

## Project structure

```
medichain-ai/
├── app/
│   ├── (marketing)/          # Landing page
│   ├── (auth)/               # Login, register, wallet onboarding
│   ├── dashboard/            # Role dashboards (patient, doctor, hospital, …)
│   ├── emergency/[token]/   # Public ER critical-info view
│   └── api/                  # Auth, records, IPFS, AI, audit, emergency, workspaces
├── components/
│   ├── landing/              # Hero, problem, solution, features, stats
│   ├── patient/              # Vault UI, upload, records, overview
│   ├── ai/                   # Insights, chat, disclaimer, analysis
│   ├── emergency/            # Setup + high-contrast ER view
│   ├── audit/                # Audit log UI
│   ├── dashboard/            # Doctor & hospital shells
│   ├── auth/                 # Forms & wallet link flow
│   └── ui/                   # shadcn primitives
├── contracts/                # Solidity (AuditLog, AccessControl, PatientRecords)
├── lib/                      # crypto, IPFS, contracts, AI, auth, audit helpers
├── prisma/                   # schema + seed (demo accounts)
├── scripts/                  # Hardhat deploy, icon generation
├── test/                     # Hardhat tests
├── hooks/ store/ types/      # Client hooks, Zustand, shared types
├── docs/                     # Deploy & API key notes
└── public/                   # Brand assets & favicons
```

---

## Quick start

### Prerequisites

- **Node.js** 18+
- **npm** 9+
- **PostgreSQL** (local or hosted, e.g. Supabase / Neon)

### Install & run

```bash
git clone https://github.com/Kadiwalhussain/Medichain-Ai.git
cd Medichain-Ai   # or medichain-ai if your folder name differs

cp .env.example .env
# Fill DATABASE_URL, NEXTAUTH_*, RECORD_KEK, and optional keys (see below)

npm install
npx prisma db push
npm run db:seed          # optional but recommended for demos
npm run dev              # Turbo dev server → http://localhost:3000
```

### Scripts

| Command | Description |
| --- | --- |
| `npm run dev` | Dev server (Turbopack) |
| `npm run dev:webpack` | Dev server (Webpack) |
| `npm run build` | `prisma generate` + production build |
| `npm run start` | Production server |
| `npm run lint` | ESLint |
| `npm run db:push` | Push Prisma schema |
| `npm run db:studio` | Prisma Studio |
| `npm run db:seed` | Seed demo users, records, insights, audit story |
| `npm run contracts:compile` | Compile Solidity |
| `npm run contracts:test` | Hardhat tests |
| `npm run contracts:deploy:amoy` | Deploy to Polygon Amoy |
| `npm run contracts:deploy:local` | Deploy on Hardhat network |
| `npm run icons:generate` | Regenerate app icons |

---

## Environment variables

Copy [`.env.example`](./.env.example) → `.env`. **Never** prefix secrets with `NEXT_PUBLIC_`.

| Variable | Required | Purpose |
| --- | --- | --- |
| `DATABASE_URL` | **Yes** | PostgreSQL connection string |
| `NEXTAUTH_URL` | **Yes** | App URL (`http://localhost:3000` locally) |
| `NEXTAUTH_SECRET` | **Yes** | Session encryption secret |
| `RECORD_KEK` | **Yes (prod)** | Server KEK wrapping per-file AES keys (**prototype** — use KMS in production) |
| `NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID` | Prod | [WalletConnect Cloud](https://cloud.walletconnect.com) project ID |
| `NEXT_PUBLIC_CHAIN` | No | `polygonAmoy` (default) or `sepolia` |
| `PINATA_JWT` / key+secret | No | Pinata IPFS; without it, local `.data/ipfs` is used |
| `PINATA_GATEWAY` / `NEXT_PUBLIC_IPFS_GATEWAY` | No | IPFS HTTP gateway base |
| `MISTRAL_API_KEY` | No | Enables real analysis; mock/sample path if unset |
| `MISTRAL_MODEL` | No | Default `mistral-small-latest` |
| `MISTRAL_VISION_MODEL` | No | Default `pixtral-12b-2409` |
| `AMOY_RPC_URL` / `SEPOLIA_RPC_URL` | Deploy | RPC endpoints |
| `DEPLOYER_PRIVATE_KEY` | Deploy | Deployer key (**never commit**) |
| `NEXT_PUBLIC_*_ADDRESS` | Chain features | Deployed contract addresses |
| `NEXT_PUBLIC_SUPABASE_URL` | Optional | Supabase client helpers |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | Optional | Supabase anon/publishable key |

More deploy detail: [`docs/VERCEL_DEPLOY.md`](./docs/VERCEL_DEPLOY.md) · API keys: [`docs/API_KEYS.md`](./docs/API_KEYS.md)

---

## Demo accounts

Seed the database, then sign in. **Password for every account:** `Demo1234`

```bash
npm run db:seed
npm run dev
```

### Patients

| Name | Email | Seeded content |
| --- | --- | --- |
| **Ayesha Khan** (primary) | `patient@demo.medichain` | 7 encrypted records, 3 AI insights, full audit timeline, emergency card + QR |
| Bilal Ahmed | `patient2@demo.medichain` | 2 records, 1 AI insight, emergency card |
| Sara Malik | `client@demo.medichain` | 2 records, 1 AI insight, emergency card |

### Doctors

| Name | Email | Workspace |
| --- | --- | --- |
| **Dr. Hassan Raza** (primary) | `doctor@demo.medichain` | Ayesha vault-wide + Bilal CBC + active ER claim; AI visit prep |
| Dr. Fatima Noor | `doctor2@demo.medichain` | Sara thyroid grant; Ayesha HbA1c revoked (access lifecycle demo) |

### Hospital admins

| Name | Email | Workspace |
| --- | --- | --- |
| City Hospital Admin | `hospital@demo.medichain` | City General — departments, staff, network patients, policies, AI ops |
| Riverside Clinic Admin | `hospital2@demo.medichain` | Smaller clinic variant |

All seeded users have a **pre-linked wallet** so dashboards open without MetaMask for UI demos.

Full walkthrough of Ayesha’s records, AI insights, and audit story: **[`DEMO_ACCOUNTS.md`](./DEMO_ACCOUNTS.md)**

---

## End-to-end acceptance flow

1. **Register** as Patient → **link wallet** (or use a seeded demo account).  
2. **My Records** → encrypt/upload a file → appears after confirm.  
3. **Permissions** (or second account) → grant access on-chain when contracts are set.  
4. Open a record → **AI Insight** → Analyze (or sample lab) → disclaimer always visible.  
5. **AI Insights** page → follow-up chat streams.  
6. **Emergency Access** → save critical info → QR → open `/emergency/{token}` in another wallet → sign `emergencyAccess` → critical card.  
7. **Audit Log** → filter by type; explorer links when `txHash` is present.  
8. **Doctor** login → shared patients → AI visit prep.  
9. **Hospital** login → capacity / providers / network patients / AI ops.

---

## API surface (high level)

| Area | Routes (under `/api`) |
| --- | --- |
| **Auth** | `auth/[...nextauth]`, `auth/register` |
| **Records** | `records`, `records/[id]`, `records/[id]/decrypt-key` |
| **IPFS** | `ipfs/upload`, `ipfs/[cid]` |
| **AI** | `ai/analyze-report`, `ai/chat`, `ai/insights`, `ai/clinical-brief`, `ai/facility-ops` |
| **Emergency** | `emergency/critical-info`, `emergency/token/[token]`, `emergency/claim` |
| **Audit** | `audit` |
| **Workspaces** | `provider/workspace`, `hospital/workspace` |
| **User** | `user/link-wallet` |

AI routes keep `MISTRAL_API_KEY` **server-side only**.

---

## Privacy & security

| Principle | Implementation |
| --- | --- |
| No clinical free text on-chain | Only hashes, record IDs, wallets, action tags |
| Ciphertext-only IPFS | AES-GCM envelope pinned; gateways serve encrypted blobs |
| Client-side encryption | Keys generated in the browser before upload |
| Key wrapping (prototype) | Server `RECORD_KEK` wraps AES keys in Postgres — **replace with KMS / threshold encryption for production** |
| Emergency fields (prototype) | Critical info stored off-chain for demo — **encrypt at rest in production** |
| AI safety | Educational summaries only; non-dismissible medical disclaimer; minimal retention of source excerpts |
| Secrets | Never `NEXT_PUBLIC_` for API keys, KEKs, or private keys |

---

## Deployment

### Frontend (Vercel)

1. Import [Kadiwalhussain/Medichain-Ai](https://github.com/Kadiwalhussain/Medichain-Ai) into Vercel.  
2. Framework: **Next.js** · Root: `./` · Build: `npm run build`.  
3. Set production env vars (hosted Postgres `DATABASE_URL`, `NEXTAUTH_URL`, secrets).  
4. Prefer Supabase **session/transaction pooler** for `DATABASE_URL` on serverless.  
5. Update WalletConnect / callback URLs to your domain.  
6. Redeploy after adding contract addresses.

See **[`docs/VERCEL_DEPLOY.md`](./docs/VERCEL_DEPLOY.md)** for a full checklist.

### Contracts (Polygon Amoy)

1. Fund a deployer with Amoy MATIC.  
2. Set `AMOY_RPC_URL`, `DEPLOYER_PRIVATE_KEY`, `NEXT_PUBLIC_CHAIN=polygonAmoy`.  
3. `npm run contracts:compile && npm run contracts:test && npm run contracts:deploy:amoy`  
4. Paste addresses into Vercel / local `.env` and restart.

---

## Roles at a glance

```
PATIENT ─────────── vault, permissions, AI insights, emergency card, audit
DOCTOR  ─────────── shared patients, authorized records, visit prep AI, ER claims
HOSPITAL_ADMIN ──── facility overview, staff, network patients, policies, ops AI
```

Routing and nav are role-aware via NextAuth session + middleware.

---

## Design & product principles

- **Patient first** — every share is explicit; revoke is first-class  
- **Honest AI** — plain language, visit questions, never a silent diagnosis  
- **Hybrid resilience** — product works with or without live contracts  
- **Beautiful defaults** — marketing-grade landing, soft clinical UI, dark mode  
- **Auditability** — dual trail (chain + Postgres) for demos and real networks  

---

## Contributing

Contributions, issues, and feature ideas are welcome.

1. Fork the repo  
2. Create a branch: `git checkout -b feature/your-feature`  
3. Commit clearly and open a PR against `main`  

Please avoid committing `.env`, private keys, or real PHI.

---

## License

This project is provided for educational and demonstration purposes. Review and harden cryptography, key management, compliance (HIPAA/GDPR as applicable), and clinical workflows before any production healthcare use.

---

## Links

| Resource | URL |
| --- | --- |
| **Repository** | https://github.com/Kadiwalhussain/Medichain-Ai |
| **Demo accounts** | [DEMO_ACCOUNTS.md](./DEMO_ACCOUNTS.md) |
| **Vercel deploy guide** | [docs/VERCEL_DEPLOY.md](./docs/VERCEL_DEPLOY.md) |
| **API keys notes** | [docs/API_KEYS.md](./docs/API_KEYS.md) |
| **Env template** | [.env.example](./.env.example) |

---

<div align="center">

**MediChain AI** — *Your health records. Safe, shared, simple.*

Built with Next.js · Solidity · IPFS · Mistral AI

</div>
