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

[How it works](#-how-it-works-background-deep-dive) · [Database](#-database-postgresql--prisma) · [Smart contracts](#-smart-contracts-solidity) · [Mermaid diagrams](#-mermaid-diagrams) · [Quick start](#-quick-start)

> **Interview / viva prep:** Full file-by-file, function-level, API, and Q&A guide → **[`docs/PROJECT_DEEP_DIVE.md`](./docs/PROJECT_DEEP_DIVE.md)**

</div>

---

## Overview

**MediChain AI** is a full-stack healthcare platform that puts patients in control of their medical data.

| Layer | What lives there | What never lives there |
| --- | --- | --- |
| **Browser** | AES-GCM encryption/decryption, wallet signatures | — |
| **PostgreSQL (Prisma)** | User accounts, record *metadata*, wrapped AES keys, AI summaries, emergency critical fields, audit mirror | Plaintext medical files |
| **IPFS (Pinata or local)** | Encrypted JSON envelopes (ciphertext only) | Plaintext clinical content |
| **Blockchain (Polygon Amoy / Sepolia)** | Hashes, record IDs, permission grants, audit action tags | Clinical free text, file bytes, AES keys |

| Who | What they get |
| --- | --- |
| **Patients** | Private vault, granular permissions, AI insights, emergency QR card, full audit trail |
| **Doctors** | Shared-patient workspace, visit prep briefs, time-limited emergency claims |
| **Hospital admins** | Facility ops view, staff load, network patients, access policies, AI ops brief |

> **Prototype notice:** Key wrapping uses a server `RECORD_KEK` and some emergency fields are stored clearly in Postgres for demos. Production should use KMS / threshold encryption and encrypt-at-rest for clinical-adjacent data.

---

## Features

- **Dual auth** — NextAuth email/password + RainbowKit wallet link  
- **Client-side AES-GCM** → IPFS ciphertext → on-chain CID hash  
- **Permissions** — grant/revoke vault-wide or per-record (hybrid offline + on-chain)  
- **Emergency card** — critical-info subset + QR + time-boxed provider claim  
- **Mistral AI** — report analysis, streaming chat, clinical brief, facility ops  
- **Dual audit** — Postgres always; on-chain `AuditLog` when contracts are deployed  
- **Role dashboards** — Patient · Doctor · Hospital Admin  

---

## How it works (background deep dive)

This section explains **exactly** what happens under the hood so you can reason about the system when debugging or extending it.

### The golden rule

```
Plaintext medical file  →  only exists in the browser during encrypt/decrypt
Ciphertext              →  IPFS
Hashes + permissions    →  blockchain
Accounts + metadata     →  PostgreSQL
```

If someone steals your database dump, they get **wrapped** keys (not raw AES keys in clear if KEK is separate), metadata, and AI text — **not** the raw PDFs unless they also have `RECORD_KEK` and the IPFS blobs. If someone steals IPFS pins alone, they get **ciphertext** they cannot decrypt without the AES key.

---

### 1. Authentication & sessions

```
User registers (email + password + role)
  → password hashed with bcrypt (cost 12)
  → User row in Postgres

User logs in
  → NextAuth Credentials provider verifies bcrypt
  → JWT session stores: id, role, walletAddress
  → middleware protects /dashboard/* and requires wallet for dashboards

User links wallet (onboarding)
  → POST /api/user/link-wallet
  → walletAddress unique on User
  → session.update() refreshes JWT
```

**Roles** (`enum Role`): `PATIENT` | `DOCTOR` | `HOSPITAL_ADMIN`  
Routing helpers in `lib/routing.ts` send each role to the right dashboard.

---

### 2. Uploading a medical record (end-to-end)

This is the core write path. Implemented mainly in:

- Client: `hooks/use-secure-upload.ts` + `lib/crypto/aes-client.ts`  
- API: `/api/ipfs/upload`, `/api/records`  
- Chain: `PatientRecords.addRecord`  
- DB: `MedicalRecord` + `AuditEvent`

**Step by step:**

| Step | Where | What happens |
| --- | --- | --- |
| 1. Encrypt | Browser | `crypto.subtle` generates AES-256-GCM key + 12-byte IV. File → ciphertext. Envelope JSON: `{ v, alg, iv, ciphertext, mimeType, fileName }`. |
| 2. Pin | Server `/api/ipfs/upload` | Accepts **only** JSON envelope (must start with `{`). Pins to Pinata if `PINATA_JWT` set, else local `.data/ipfs/` with pseudo-CID `bafydev…`. |
| 3. Save metadata | Server `/api/records` POST | Computes `onChainRecordId = keccak256(offChainId:wallet)` and `ipfsCidHash = keccak256(CID)`. **Wraps** AES key with server KEK (`lib/crypto/key-wrap-server.ts`). Inserts `MedicalRecord` with `status: pending_chain`. Logs audit `upload`. |
| 4a. Chain (if configured) | Wallet | User signs `PatientRecords.addRecord(patient, recordId, ipfsCidHash)`. Only hash goes on-chain. |
| 4b. Offline | Client | If no contract addresses, PATCH status → `confirmed` without tx (dev/demo). |
| 5. Finalize | Server PATCH | Stores `txHash`, `chainId`, `status: confirmed`. |

**Important IDs:**

```
MedicalRecord.id          = off-chain cuid-like string (e.g. rec_… or seed_rec_…)
onChainRecordId           = keccak256( id + ":" + walletLowercase )   → bytes32 on chain
ipfsCid                   = IPFS content id of encrypted blob
ipfsCidHash               = keccak256(ipfsCid string)               → bytes32 on chain
wrappedAesKey             = AES-GCM(KEK, rawKeyBase64)              → only in Postgres
```

---

### 3. Decrypting / viewing a record

```
Client SecureViewer
  → POST /api/records/:id/decrypt-key
       server: checkRecordAccess (owner | on-chain | offline grant)
       server: unwrapAesKey(wrappedAesKey) → raw key base64
       (never logged)
  → GET /api/ipfs/:cid  (ciphertext JSON)
  → decryptPayload in browser → Blob URL for PDF/image/text
```

**Access check order** (`lib/access/check-access.ts`):

1. **Owner** — `record.userId === session.user.id`  
2. **On-chain** — if contracts configured: `AccessControl.hasAccess(provider, patient, recordId)`  
3. **Offline hybrid** — Postgres `AuditEvent` grants for provider wallet (not revoked), matching `ALL_RECORDS`, off-chain `record.id`, or `onChainRecordId`  

Emergency claims **do not** unlock full medical files — only the critical-info subset via emergency APIs.

---

### 4. Permissions (grant / revoke)

UI: `/dashboard/permissions` · API: `/api/permissions`

| Mode | Behavior |
| --- | --- |
| **Hybrid / offline** (no contracts) | Grant/revoke written as `AuditEvent` (`grant` / `revoke`). Doctor workspace + decrypt-key honor these immediately. |
| **With contracts** | Patient should also call `AccessControl.grantAccess` / `revokeAccess` from wallet; pass `txHash` into the API for explorer links. On-chain is source of truth; audit mirror still used for UI history. |

**Vault-wide grant:** `recordId = "ALL_RECORDS"` (off-chain) maps to `bytes32(0)` on-chain (`AccessControlRegistry.ALL_RECORDS`).

---

### 5. Emergency access

1. Patient saves critical info (blood group, allergies, meds, …) → Postgres `EmergencyCriticalInfo`  
2. Optional on-chain: `setCriticalInfo` stores **hashes only**  
3. Patient gets QR → `/emergency/{token}`  
4. Provider connects wallet → claims with duration (max 7 days)  
5. `EmergencyClaim` row + audit `emergency`  
6. Provider sees high-contrast critical card — **not** the full vault  

---

### 6. AI pipeline

| Endpoint | Purpose |
| --- | --- |
| `POST /api/ai/analyze-report` | Mistral (or mock) → summary, flagged values, questions → optional `AiInsight` row |
| `POST /api/ai/chat` | Follow-up streaming chat with disclaimer |
| `POST /api/ai/clinical-brief` | Doctor visit-prep brief |
| `POST /api/ai/facility-ops` | Hospital ops brief |
| `GET /api/ai/insights` | List patient insights |

- API key: **server-only** `MISTRAL_API_KEY`  
- UI always shows non-dismissible medical disclaimer  
- Insights are educational, not a legal medical record of truth  

---

### 7. Hybrid mode (works without deployed contracts)

When `NEXT_PUBLIC_*_ADDRESS` are empty / zero:

| Feature | Offline behavior |
| --- | --- |
| Upload | Encrypt + pin + DB; status confirmed offline |
| Decrypt (owner) | Works |
| Decrypt (doctor) | Works if audit **grant** exists |
| Permissions UI | Full grant/revoke via audit mirror |
| Emergency claim | Works via Postgres |
| Audit page | Postgres events (no explorer links) |
| Doctor workspace | Built from grant/view/emergency audit rows |

---

## Mermaid diagrams

> GitHub renders these natively in the README.

### System architecture

```mermaid
flowchart TB
  subgraph Client["Browser (Next.js client)"]
    UI[Dashboards / Landing]
    AES[AES-GCM encrypt / decrypt]
    W3[wagmi + RainbowKit wallet]
  end

  subgraph Next["Next.js App Router + API"]
    Auth[NextAuth JWT]
    API[API routes]
    KEK[Key wrap / unwrap KEK]
    Mistral[Mistral AI server calls]
  end

  subgraph Data["Data plane"]
    PG[(PostgreSQL via Prisma)]
    IPFS[(IPFS Pinata or .data/ipfs)]
    CHAIN[(Polygon Amoy / Sepolia)]
  end

  UI --> Auth
  UI --> API
  AES --> API
  W3 --> CHAIN
  API --> KEK
  API --> PG
  API --> IPFS
  API --> Mistral
  API -.->|optional reads/writes| CHAIN
  W3 -->|addRecord / grantAccess / emergencyAccess| CHAIN
```

### Upload sequence

```mermaid
sequenceDiagram
  autonumber
  actor P as Patient (browser)
  participant API as Next.js API
  participant IPFS as IPFS
  participant DB as PostgreSQL
  participant BC as PatientRecords (chain)

  P->>P: AES-256-GCM encrypt file
  P->>API: POST /api/ipfs/upload (ciphertext JSON)
  API->>IPFS: pinEncryptedBlob
  IPFS-->>API: CID
  API-->>P: CID + gateway URL

  P->>API: POST /api/records (metadata + raw AES key)
  API->>API: wrapAesKey with RECORD_KEK
  API->>DB: INSERT MedicalRecord (pending_chain)
  API->>DB: INSERT AuditEvent upload
  API-->>P: recordId, onChainRecordId, ipfsCidHash

  alt Contracts configured
    P->>BC: addRecord(patient, recordId, ipfsCidHash)
    BC-->>P: txHash
    P->>API: PATCH status=confirmed + txHash
  else Offline / hybrid
    P->>API: PATCH status=confirmed (no tx)
  end
  API->>DB: UPDATE MedicalRecord
```

### Decrypt sequence

```mermaid
sequenceDiagram
  autonumber
  actor U as User (patient or doctor)
  participant API as Next.js API
  participant AC as Access check
  participant DB as PostgreSQL
  participant IPFS as IPFS
  participant BC as AccessControl (optional)

  U->>API: POST /api/records/:id/decrypt-key
  API->>DB: load MedicalRecord
  API->>AC: checkRecordAccess

  alt Owner
    AC-->>API: allowed owner
  else Contracts live
    AC->>BC: hasAccess(provider, patient, recordId)
    BC-->>AC: true/false
  else Hybrid offline
    AC->>DB: AuditEvent grants / revokes
    DB-->>AC: active grant?
  end

  alt Denied
    API-->>U: 403 ACCESS_DENIED
  else Allowed
    API->>API: unwrapAesKey
    API-->>U: aesKeyRawBase64 + ipfsCid
    U->>API: GET /api/ipfs/:cid
    API->>IPFS: fetch ciphertext
    IPFS-->>U: encrypted envelope
    U->>U: decrypt in browser → view
  end
```

### Grant / revoke access

```mermaid
sequenceDiagram
  actor Patient
  participant UI as Permissions UI
  participant API as /api/permissions
  participant DB as AuditEvent
  participant AC as AccessControlRegistry

  Patient->>UI: Grant doctor wallet + scope
  UI->>API: POST action=grant
  API->>DB: log grant (provider, recordId)
  opt Contracts configured
    Patient->>AC: grantAccess(provider, recordId, expiry)
    AC->>AC: emit AccessGranted + AuditLog
  end

  Note over DB: Doctor decrypt-key / workspace<br/>reads active grants

  Patient->>UI: Revoke
  UI->>API: POST action=revoke
  API->>DB: log revoke
  opt Contracts configured
    Patient->>AC: revokeAccess(provider, recordId)
  end
```

### Smart contract relationships

```mermaid
flowchart LR
  Deployer -->|deploys| AL[AuditLog]
  Deployer -->|deploys with audit addr| ACR[AccessControlRegistry]
  Deployer -->|deploys with audit + access| PR[PatientRecords]
  Deployer -->|setWriter| AL

  ACR -->|logAction| AL
  PR -->|logAction| AL
  PR -->|hasAccess check| ACR

  Patient -->|grantAccess / revokeAccess / setCriticalInfo| ACR
  Provider -->|emergencyAccess| ACR
  Patient -->|addRecord| PR
```

### Database entity relationship

```mermaid
erDiagram
  User ||--o{ MedicalRecord : owns
  User ||--o{ AiInsight : has
  User ||--o| EmergencyCriticalInfo : authors
  User ||--o| EmergencyAccessToken : has
  User ||--o{ AuditEvent : "optional userId"
  User ||--o{ EmergencyClaim : "provider claims"
  MedicalRecord ||--o{ AiInsight : "optional link"

  User {
    string id PK
    string email UK
    string passwordHash
    enum role
    string walletAddress UK
  }

  MedicalRecord {
    string id PK
    string userId FK
    string ipfsCid
    string ipfsCidHash
    string onChainRecordId
    string wrappedAesKey
    string iv
    string status
    string txHash
  }

  AiInsight {
    string id PK
    string userId FK
    string recordId FK
    string summary
    string flaggedValuesJson
    string questionsJson
    string model
  }

  EmergencyCriticalInfo {
    string id PK
    string userId UK
    string bloodGroup
    string allergies
    bool published
    string payloadHash
  }

  EmergencyAccessToken {
    string token UK
    string userId UK
    string patientWallet
    bool active
  }

  EmergencyClaim {
    string id PK
    string patientWallet
    string providerWallet
    datetime expiresAt
  }

  AuditEvent {
    string id PK
    string patientWallet
    string actorWallet
    string eventType
    string provider
    string recordId
    string txHash
  }
```

### Role → data access

```mermaid
flowchart TB
  subgraph Patient
    P1[Own records decrypt]
    P2[Grant / revoke]
    P3[AI insights]
    P4[Emergency publish + QR]
    P5[Audit log of own vault]
  end

  subgraph Doctor
    D1[Shared patients from grants]
    D2[Decrypt only granted records]
    D3[Clinical brief AI]
    D4[Emergency claim critical info]
  end

  subgraph HospitalAdmin
    H1[Aggregates + staff load]
    H2[Network patient metadata]
    H3[Policies view]
    H4[Facility ops AI]
    H5[No plaintext file decrypt]
  end
```

---

## Database (PostgreSQL + Prisma)

Schema: [`prisma/schema.prisma`](./prisma/schema.prisma)

### Models (what each table is for)

| Model | Purpose |
| --- | --- |
| **User** | Account: name, email, bcrypt hash, role, optional unique wallet |
| **MedicalRecord** | Off-chain index of an encrypted file: title, type, CID, hashes, **wrapped** AES key, status/tx |
| **AiInsight** | Educational AI output linked to user (and optionally a record) |
| **EmergencyCriticalInfo** | Patient-authored ER subset (prototype: cleartext in DB) |
| **EmergencyAccessToken** | Opaque token for QR `/emergency/{token}` |
| **EmergencyClaim** | Time-boxed provider claim (mirrors chain emergency when used) |
| **AuditEvent** | Always-on audit mirror: upload, grant, revoke, view, emergency, critical_update |

### What is intentionally NOT in the DB

- Raw PDF/image bytes  
- Unwrapped AES keys (only KEK-wrapped)  
- Full clinical free text on-chain either — DB may hold short AI summaries / emergency fields for the demo  

### Seed data

```bash
npm run db:seed
```

Creates demo patients, doctors, hospital admins, encrypted sample records under `.data/ipfs`, AI insights, grants/revokes, and an emergency claim story. See [`DEMO_ACCOUNTS.md`](./DEMO_ACCOUNTS.md).

---

## Smart contracts (Solidity)

Source: [`contracts/`](./contracts) · Tests: [`test/AccessControl.ts`](./test/AccessControl.ts) · Deploy: [`scripts/deploy.ts`](./scripts/deploy.ts)

### Deploy order

1. **AuditLog** — empty trail, deployer is owner + writer  
2. **AccessControlRegistry(auditLog)**  
3. **PatientRecords(auditLog, accessControl)**  
4. `auditLog.setWriter(accessControl, true)`  
5. `auditLog.setWriter(patientRecords, true)`  

Addresses are printed and written to `deployments/{chainId}.json`.

### Contract responsibilities

#### `AuditLog.sol`

- Append-only list of `{ actor, patient, action, recordId, dataHash, timestamp }`  
- Only `isWriter` addresses (or owner) may `logAction`  
- **Never** stores clinical strings — only `bytes32` action tags and hashes  

#### `AccessControlRegistry` (`AccessControl.sol`)

| Function | Who | Effect |
| --- | --- | --- |
| `grantAccess(provider, recordId, expiry)` | Patient | Active permission (0 expiry = no expiry) |
| `revokeAccess(provider, recordId)` | Patient | Deactivates permission |
| `hasAccess(provider, patient, recordId)` | Anyone (view) | True if specific or `ALL_RECORDS` grant valid; emergency only for emergency record ids |
| `setCriticalInfo(hashes…)` | Patient | Publishes hash commitments |
| `emergencyAccess(patient, provider, duration)` | Provider | Time-boxed grant ≤ 7 days; requires published critical info |

Constants:

- `ALL_RECORDS = bytes32(0)` — vault-wide  
- `EMERGENCY_RECORD = keccak256("EMERGENCY_CRITICAL")`  

#### `PatientRecords.sol`

| Function | Who | Effect |
| --- | --- | --- |
| `addRecord(patient, recordId, ipfsCidHash)` | Patient or authorized provider | Indexes metadata; logs `UPLOAD_RECORD` |
| `getRecord` / `getRecords` / `recordExists` | Anyone (view) | Read index only |

`canWrite` modifier: `msg.sender == patient` OR `accessControl.hasAccess(...)`.

### On-chain vs off-chain mapping

```
Off-chain                          On-chain
─────────────────────────────────  ────────────────────────────────
MedicalRecord.id                   — (not stored; used to derive id)
onChainRecordId (0x…)              Record.recordId
ipfsCid (string)                   — (not stored in clear)
ipfsCidHash (0x…)                  Record.ipfsCidHash
AuditEvent.eventType "grant"       ACTION_GRANT + Permission
EmergencyCriticalInfo fields       CriticalInfo *Hash fields only
```

---

## Tech stack

| Layer | Stack |
| --- | --- |
| App | Next.js 14 App Router, TypeScript, React 18 |
| UI | Tailwind, shadcn/ui, Framer Motion, Recharts |
| State | Zustand, TanStack Query |
| Auth | NextAuth JWT, bcryptjs |
| Web3 | wagmi, viem, RainbowKit, Hardhat, ethers, Solidity 0.8.20 |
| Storage | Pinata IPFS or local `.data/ipfs` |
| DB | PostgreSQL + Prisma (Supabase-friendly) |
| AI | Mistral (`mistral-small-latest`, `pixtral-12b-2409`) |
| Deploy | Vercel + Polygon Amoy / Sepolia |

---

## Project structure

```
medichain-ai/
├── app/
│   ├── (marketing)/          # Landing
│   ├── (auth)/               # Login, register, wallet onboarding
│   ├── dashboard/            # Patient / doctor / hospital / insights / audit / permissions
│   ├── emergency/[token]/   # Public ER critical-info view
│   └── api/                  # REST: auth, records, ipfs, ai, permissions, emergency, audit
├── components/               # UI shells, patient vault, AI, emergency, landing
├── contracts/                # AuditLog, AccessControl, PatientRecords
├── lib/
│   ├── access/               # Unified access checks (chain + offline)
│   ├── crypto/               # AES client + server key wrap
│   ├── ipfs/                 # Pinata + local store
│   ├── contracts/            # ABIs, addresses, id helpers
│   ├── ai/                   # Mistral helpers
│   └── audit/                # Postgres audit writer
├── prisma/                   # schema + seed
├── scripts/                  # deploy.ts, icons
├── test/                     # Hardhat tests
└── docs/                     # Deploy notes
```

---

## Quick start

### Prerequisites

- Node.js 18+ · npm 9+ · PostgreSQL  

### Install & run

```bash
git clone https://github.com/Kadiwalhussain/Medichain-Ai.git
cd Medichain-Ai

cp .env.example .env
# Set at least: DATABASE_URL, NEXTAUTH_URL, NEXTAUTH_SECRET, RECORD_KEK

npm install
npx prisma db push
npm run db:seed          # recommended
npm run dev              # http://localhost:3000
```

### Scripts

| Command | Description |
| --- | --- |
| `npm run dev` | Dev server (Turbopack) |
| `npm run build` | `prisma generate` + production build |
| `npm run start` | Production server |
| `npm run lint` | ESLint |
| `npm run db:push` | Push Prisma schema |
| `npm run db:studio` | Prisma Studio |
| `npm run db:seed` | Seed demo universe |
| `npm run contracts:compile` | Compile Solidity |
| `npm run contracts:test` | Hardhat tests |
| `npm run contracts:deploy:amoy` | Deploy to Polygon Amoy |
| `npm run contracts:deploy:local` | Deploy on Hardhat network |

---

## Environment variables

Copy [`.env.example`](./.env.example) → `.env`. **Never** prefix secrets with `NEXT_PUBLIC_`.

| Variable | Required | Purpose |
| --- | --- | --- |
| `DATABASE_URL` | **Yes** | PostgreSQL connection string |
| `NEXTAUTH_URL` | **Yes** | App URL |
| `NEXTAUTH_SECRET` | **Yes** | JWT/session secret |
| `RECORD_KEK` | **Yes (prod)** | Server KEK for wrapping file AES keys |
| `NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID` | Prod | WalletConnect Cloud |
| `NEXT_PUBLIC_CHAIN` | No | `polygonAmoy` (default) or `sepolia` |
| `PINATA_JWT` | No | IPFS; else local `.data/ipfs` |
| `MISTRAL_API_KEY` | No | Real AI; mock path if unset |
| `AMOY_RPC_URL` / `DEPLOYER_PRIVATE_KEY` | Deploy | Contract deploy |
| `NEXT_PUBLIC_AUDIT_LOG_ADDRESS` | Chain | Deployed AuditLog |
| `NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS` | Chain | Deployed AccessControlRegistry |
| `NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS` | Chain | Deployed PatientRecords |

---

## Demo accounts

**Password for every account:** `Demo1234`

| Role | Email | Notes |
| --- | --- | --- |
| Patient (primary) | `patient@demo.medichain` | Ayesha — full vault + AI + emergency |
| Patient | `patient2@demo.medichain` | Bilal |
| Patient | `client@demo.medichain` | Sara |
| Doctor (primary) | `doctor@demo.medichain` | Hassan — vault-wide on Ayesha |
| Doctor | `doctor2@demo.medichain` | Fatima — revoked HbA1c story |
| Hospital | `hospital@demo.medichain` | City General |
| Hospital | `hospital2@demo.medichain` | Riverside |

Full story: [`DEMO_ACCOUNTS.md`](./DEMO_ACCOUNTS.md)

---

## End-to-end acceptance flow

1. Login as **Ayesha** → My Records → Decrypt & view a lab  
2. Upload a new file (wallet connected) → appears as confirmed  
3. **Permissions** → grant a doctor wallet vault or one record  
4. Login as **Dr Hassan** → shared patients → open record → decrypt  
5. **AI Insights** → analyze / chat (disclaimer visible)  
6. **Emergency** → publish critical info → open QR as another user → claim  
7. **Audit Log** → see upload / grant / view / emergency events  
8. Hospital admin → capacity, providers, AI ops  

---

## API surface

| Area | Routes |
| --- | --- |
| Auth | `/api/auth/[...nextauth]`, `/api/auth/register` |
| Records | `/api/records`, `/api/records/[id]`, `/api/records/[id]/decrypt-key` |
| IPFS | `/api/ipfs/upload`, `/api/ipfs/[cid]` |
| Permissions | `/api/permissions` |
| AI | `/api/ai/analyze-report`, `chat`, `insights`, `clinical-brief`, `facility-ops` |
| Emergency | `/api/emergency/critical-info`, `token/[token]`, `claim` |
| Workspaces | `/api/provider/workspace`, `/api/hospital/workspace` |
| Audit | `/api/audit` |
| User | `/api/user/link-wallet` |

---

## Privacy & security

| Principle | Implementation |
| --- | --- |
| No clinical free text on-chain | Only hashes, IDs, wallets, action tags |
| Ciphertext-only IPFS | AES-GCM envelope |
| Client-side encrypt/decrypt | Web Crypto in browser |
| Key wrap (prototype) | `RECORD_KEK` — replace with KMS for production |
| Emergency scope | Critical subset only — not full vault |
| AI safety | Disclaimer always; educational only |
| Secrets | Never `NEXT_PUBLIC_` for keys / KEKs / private keys |

---

## Deployment

### Frontend (Vercel)

1. Import [Kadiwalhussain/Medichain-Ai](https://github.com/Kadiwalhussain/Medichain-Ai)  
2. Build: `npm run build` · Root: `./`  
3. Set production env (hosted Postgres pooler recommended)  
4. Details: [`docs/VERCEL_DEPLOY.md`](./docs/VERCEL_DEPLOY.md)  

### Contracts (Polygon Amoy)

```bash
npm run contracts:compile
npm run contracts:test
npm run contracts:deploy:amoy
# paste printed addresses into .env / Vercel
```

---

## Recent fixes (maintenance)

- Hardhat toolbox peer dependencies installed so `contracts:compile` / `test` work  
- Unified **offline + on-chain** access checks so demo doctor grants can decrypt  
- Emergency no longer exposes full medical file list in doctor workspace  
- Permissions page + `/api/permissions` (was a placeholder)  
- `isContractsConfigured` requires all three contract addresses  
- `metadataBase` set for Open Graph URLs  
- API routes marked `force-dynamic` where session/headers are required  

---

## Contributing

1. Fork → branch → PR against `main`  
2. Never commit `.env`, private keys, or real PHI  

---

## License

Educational / demonstration purposes. Harden crypto, key management, and compliance before any production healthcare use.

---

## Links

| Resource | URL |
| --- | --- |
| Repository | https://github.com/Kadiwalhussain/Medichain-Ai |
| **Project deep dive (interview guide)** | **[docs/PROJECT_DEEP_DIVE.md](./docs/PROJECT_DEEP_DIVE.md)** — every file, API, function, Q&A |
| Demo accounts | [DEMO_ACCOUNTS.md](./DEMO_ACCOUNTS.md) |
| Vercel deploy | [docs/VERCEL_DEPLOY.md](./docs/VERCEL_DEPLOY.md) |
| Env template | [.env.example](./.env.example) |

---

<div align="center">

**MediChain AI** — *Your health records. Safe, shared, simple.*

Built with Next.js · Solidity · IPFS · Mistral AI · Prisma

</div>
