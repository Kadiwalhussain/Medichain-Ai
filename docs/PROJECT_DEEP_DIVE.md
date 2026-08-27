# MediChain AI — Complete Project Deep Dive

> **Purpose of this document:** Explain *how we built the system*, *what every important file/function does*, *how APIs work end-to-end*, and *how to answer interview / group-leader questions* about the project.
>
> Read this before a viva, demo, or technical interview.

---

## Table of contents

1. [One-line pitch](#1-one-line-pitch)
2. [Problem we solve](#2-problem-we-solve)
3. [High-level architecture](#3-high-level-architecture)
4. [How we built it (layer by layer)](#4-how-we-built-it-layer-by-layer)
5. [Folder & file map (what each file does)](#5-folder--file-map-what-each-file-does)
6. [Core libraries — functions explained](#6-core-libraries--functions-explained)
7. [API reference — every route in depth](#7-api-reference--every-route-in-depth)
8. [Smart contracts explained](#8-smart-contracts-explained)
9. [Database (Prisma) explained](#9-database-prisma-explained)
10. [End-to-end flows (interview favorites)](#10-end-to-end-flows-interview-favorites)
11. [Security model](#11-security-model)
12. [Interview / group-leader Q&A](#12-interview--group-leader-qa)
13. [How to demo](#13-how-to-demo)
14. [Limitations & future work](#14-limitations--future-work)

---

## 1. One-line pitch

**MediChain AI** is a full-stack healthcare platform where patients own encrypted medical records (AES-GCM in the browser → ciphertext on IPFS → hashes on Polygon), grant/revoke doctor access, prepare emergency critical-info cards, and get plain-language AI explanations via Mistral — with dual audit trails (Postgres + on-chain).

---

## 2. Problem we solve

| Stakeholder | Pain today | MediChain answer |
| --- | --- | --- |
| Patient | Records stuck in hospital silos; hard to share/revoke | Patient vault + explicit grants |
| Doctor | Incomplete history at visit | Shared workspace of authorized records + AI visit prep |
| Hospital | Fragmented systems, weak audit | Network ops view + activity logs |
| Everyone | Clinical text on vulnerable databases | Encrypt before upload; chain stores hashes only |

---

## 3. High-level architecture

```
┌──────────────────────────────────────────────────────────────┐
│  Browser (Next.js App Router UI)                             │
│  • Encrypt/decrypt AES-GCM (Web Crypto)                      │
│  • Wallet signatures (wagmi / RainbowKit)                    │
│  • Dashboards: Patient / Doctor / Hospital                   │
└───────────────┬──────────────────────────┬───────────────────┘
                │ HTTPS APIs               │ Wallet txs
                ▼                          ▼
┌───────────────────────────┐   ┌─────────────────────────────┐
│  Next.js API routes       │   │  Polygon Amoy / Sepolia     │
│  NextAuth JWT sessions    │   │  AuditLog                   │
│  Prisma → PostgreSQL      │   │  AccessControlRegistry      │
│  Pinata / local IPFS      │   │  PatientRecords             │
│  Mistral AI (server key)  │   └─────────────────────────────┘
└───────────────────────────┘
```

**Golden rule (say this in interviews):**

> Plaintext medical files exist **only in the browser** during encrypt/decrypt.  
> IPFS holds **ciphertext only**.  
> Blockchain holds **hashes + permissions**, never clinical free text.  
> Postgres holds **metadata**, wrapped keys, AI summaries, and an audit mirror.

---

## 4. How we built it (layer by layer)

### Layer 1 — App shell (Next.js 14)

- **App Router** with route groups: `(marketing)`, `(auth)`, `dashboard/*`, `emergency/[token]`
- Shared providers: theme, React Query, NextAuth session, deferred Web3
- Middleware protects `/dashboard` and requires a linked wallet

### Layer 2 — Auth & roles

- Email/password via **NextAuth Credentials** + bcrypt
- JWT session stores `id`, `role`, `walletAddress`
- Roles: `PATIENT` | `DOCTOR` | `HOSPITAL_ADMIN`
- Role decides post-login redirect (`lib/routing.ts`)

### Layer 3 — Encryption & storage

1. Browser: `encryptFile()` → AES-256-GCM envelope JSON  
2. `POST /api/ipfs/upload` → Pinata or local `.data/ipfs`  
3. `POST /api/records` → wrap AES key with server KEK, save metadata  
4. Optional: wallet calls `PatientRecords.addRecord(recordId, ipfsCidHash)`

### Layer 4 — Access control

- On-chain: `AccessControlRegistry.grantAccess / revokeAccess / hasAccess`
- Offline/hybrid: `AuditEvent` grants in Postgres (demo works without deployed contracts)
- Unified check: `lib/access/check-access.ts` → `checkRecordAccess()`

### Layer 5 — AI

- Server-only `MISTRAL_API_KEY`
- Analyze reports, chat, clinical brief (doctor), facility ops (hospital)
- Always show non-dismissible medical disclaimer

### Layer 6 — Emergency

- Patient publishes critical subset (blood group, allergies, meds…)
- QR → `/emergency/{token}`
- Provider claims time-boxed access (must be logged-in non-patient)

---

## 5. Folder & file map (what each file does)

### Root / config

| File | What it does |
| --- | --- |
| `package.json` | Scripts: `dev`, `build`, `db:seed`, `contracts:*` |
| `next.config.mjs` | Webpack aliases (stub RN async-storage for MetaMask), transpile wallet pkgs |
| `hardhat.config.ts` | Solidity 0.8.20, Amoy/Sepolia networks, TypeChain |
| `middleware.ts` | Auth gate for dashboard; wallet required; optional Supabase cookie refresh |
| `tailwind.config.ts` | Design tokens, medical color palette |
| `.env.example` | All env vars documented |

### `app/` — pages & APIs

| Path | Role |
| --- | --- |
| `app/layout.tsx` | Root HTML, fonts, metadata, `<Providers>` |
| `app/(marketing)/page.tsx` | Landing page composition |
| `app/(auth)/login/page.tsx` | Login page |
| `app/(auth)/register/page.tsx` | Register with role picker |
| `app/(auth)/onboarding/wallet/page.tsx` | Link MetaMask / wallet after signup |
| `app/dashboard/page.tsx` | Patient overview |
| `app/dashboard/records/page.tsx` | Patient vault UI |
| `app/dashboard/permissions/page.tsx` | Grant/revoke UI |
| `app/dashboard/insights/page.tsx` | AI insights list + chat |
| `app/dashboard/emergency/page.tsx` | Emergency card setup + QR |
| `app/dashboard/audit/page.tsx` | Audit log viewer |
| `app/dashboard/doctor/page.tsx` | Doctor workspace |
| `app/dashboard/hospital/page.tsx` | Hospital ops |
| `app/emergency/[token]/page.tsx` | Public ER critical-info claim page |
| `app/api/**/route.ts` | Backend HTTP handlers (see §7) |

### `components/` — UI

| Folder | Responsibility |
| --- | --- |
| `components/landing/` | Marketing sections (Hero, Problem, Solution, Features…) |
| `components/auth/` | Login/register forms, wallet link flow |
| `components/patient/` | Sidebar, records grid, upload dialog, secure viewer, permissions |
| `components/ai/` | Disclaimer, analysis cards, markdown rendering, insights page |
| `components/emergency/` | Setup + high-contrast ER view |
| `components/dashboard/` | Doctor & hospital dashboards |
| `components/audit/` | Audit table/filters |
| `components/providers/` | Session, Query, Theme, Web3 |
| `components/ui/` | shadcn primitives (Button, Card, Dialog…) |

### `lib/` — business logic (most interview questions live here)

| File | Responsibility |
| --- | --- |
| `lib/auth.ts` | NextAuth options, credentials authorize, JWT callbacks |
| `lib/auth-request.ts` | Resolve user from cookie session **or** mobile Bearer JWT |
| `lib/prisma.ts` | Singleton Prisma client |
| `lib/crypto/aes-client.ts` | Browser encrypt/decrypt |
| `lib/crypto/key-wrap-server.ts` | Server KEK wrap/unwrap of file keys |
| `lib/ipfs/pinata.ts` | Pin/fetch encrypted blobs |
| `lib/access/check-access.ts` | Owner / on-chain / offline grant checks |
| `lib/contracts/ids.ts` | `toOnChainRecordId`, `toIpfsCidHash` |
| `lib/contracts/addresses.ts` | Env → contract addresses per chain |
| `lib/contracts/abis.ts` | Minimal ABIs for wagmi writes/reads |
| `lib/provider/access.ts` | Doctor + hospital workspace aggregations |
| `lib/ai/mistral.ts` | Mistral HTTP helpers + mock fallback |
| `lib/audit/log-event.ts` | Write Postgres audit rows |
| `lib/routing.ts` | Role → dashboard path |
| `lib/web3-config.ts` | wagmi/RainbowKit config |
| `lib/emergency/hashes.ts` | Hash critical fields for on-chain commitments |

### `contracts/`

| File | Contract |
| --- | --- |
| `AuditLog.sol` | Append-only event log |
| `AccessControl.sol` | `AccessControlRegistry` permissions + emergency |
| `PatientRecords.sol` | On-chain index of CID hashes |

### `hooks/` / `store/`

| File | Role |
| --- | --- |
| `hooks/use-secure-upload.ts` | Full upload pipeline (encrypt → IPFS → DB → chain) |
| `hooks/use-records.ts` | Fetch patient records |
| `hooks/use-insights.ts` | Fetch AI insights |
| `store/patient-records.ts` | Zustand UI state for vault |
| `store/notifications.ts` | In-app notification toast store |

### `prisma/`

| File | Role |
| --- | --- |
| `schema.prisma` | Data models |
| `seed.js` + `seed-data.js` | Rich India demo universe |

---

## 6. Core libraries — functions explained

### `lib/crypto/aes-client.ts` (browser)

| Function | What it does |
| --- | --- |
| `generateFileKey()` | Creates AES-256-GCM CryptoKey via Web Crypto |
| `exportKeyRawBase64(key)` | Exports raw key for wrapping/transport |
| `importKeyRawBase64(b64)` | Imports raw key for decrypt |
| `encryptFile(file)` | Encrypts File → `{ payload, key, keyRawBase64 }` |
| `decryptPayload(payload, keyB64)` | Decrypts envelope → Blob |
| `payloadToBlob(payload)` | JSON envelope as uploadable Blob |
| `parseEncryptedPayload(data)` | Validates `v:1` + `alg:AES-GCM` |

**Interview line:** “We never send plaintext to the server. The server only sees a JSON envelope of ciphertext.”

### `lib/crypto/key-wrap-server.ts` (server)

| Function | What it does |
| --- | --- |
| `getKek()` | Derives 32-byte KEK from `RECORD_KEK` (SHA-256) |
| `wrapAesKey(rawB64)` | AES-GCM encrypts the file key → store in DB |
| `unwrapAesKey(wrapped)` | Decrypts wrapped key for authorized callers only |

**Interview line:** “This is a prototype KMS. Production should use AWS KMS / Vault / patient-held keys.”

### `lib/ipfs/pinata.ts`

| Function | What it does |
| --- | --- |
| `isPinataConfigured()` | JWT or API key pair present? |
| `pinEncryptedBlob(bytes)` | Pinata pin, else local `.data/ipfs` fallback |
| `fetchEncryptedBlob(cid)` | Read local file or gateway |
| `ipfsGatewayUrl(cid)` | Build gateway URL |

### `lib/contracts/ids.ts`

| Function | Formula |
| --- | --- |
| `toOnChainRecordId(offChainId, wallet)` | `keccak256(offChainId + ":" + walletLower)` |
| `toIpfsCidHash(cid)` | `keccak256(cid string)` |

**Why?** Chain never stores the human CID string or cuid in clear if you prefer hash-only; IDs stay deterministic and unique per patient.

### `lib/access/check-access.ts`

| Function | Logic |
| --- | --- |
| `checkOnChainAccess(...)` | Calls `AccessControl.hasAccess` via viem |
| `checkOfflineGrant(...)` | Reads `AuditEvent` grants/revokes in Postgres |
| `checkRecordAccess(...)` | **1)** owner → **2)** on-chain if configured → **3)** offline grant |

Used by: `GET /api/records/[id]`, `POST .../decrypt-key`.

### `lib/auth.ts`

| Piece | Behavior |
| --- | --- |
| `authorize()` | Find user by email, bcrypt compare password |
| `jwt` callback | On login set token fields; on `update` **reload role/wallet from DB** (prevents role escalation) |
| `session` callback | Expose `id`, `role`, `walletAddress` to client |

### `hooks/use-secure-upload.ts` — the star client hook

Steps inside `upload()`:

1. Require connected wallet + correct chain  
2. `encryptFile(file)`  
3. `POST /api/ipfs/upload` with ciphertext JSON  
4. `POST /api/records` with metadata + raw AES key (server wraps immediately)  
5. If contracts configured → `writeContract(PatientRecords.addRecord)` → wait receipt → `PATCH` confirmed  
6. Else → offline confirm `PATCH` status=`confirmed`

---

## 7. API reference — every route in depth

### Auth

| Method | Path | Auth | What it does |
| --- | --- | --- | --- |
| * | `/api/auth/[...nextauth]` | — | NextAuth handler (CSRF, callback, session) |
| POST | `/api/auth/register` | Public | Create user (name, email, password, role); bcrypt hash |
| POST | `/api/auth/mobile/login` | Public | Issue Bearer JWT for mobile clients |
| GET | `/api/auth/mobile/me` | Bearer | Current mobile user |

### User

| Method | Path | Auth | What it does |
| --- | --- | --- | --- |
| POST | `/api/user/link-wallet` | Session | Attach unique wallet to user; reject if taken |
| GET | `/api/user/link-wallet` | Session | Return current wallet |

### Records

| Method | Path | Auth | What it does |
| --- | --- | --- | --- |
| GET | `/api/records` | Patient session | List own records (no wrapped keys) |
| POST | `/api/records` | Patient + linked wallet | Create metadata; wrap AES key; audit `upload` |
| GET | `/api/records/[id]` | Session + access check | Metadata if owner or granted |
| PATCH | `/api/records/[id]` | Owner | Update status / txHash / chainId after chain confirm |
| POST | `/api/records/[id]/decrypt-key` | Session + access | Unwrap AES key; audit `view` for providers |

### IPFS

| Method | Path | Auth | What it does |
| --- | --- | --- | --- |
| POST | `/api/ipfs/upload` | Session | Accept ciphertext JSON only (must start with `{`) |
| GET | `/api/ipfs/[cid]` | Session + known CID | Proxy encrypted blob |

### Permissions

| Method | Path | Auth | What it does |
| --- | --- | --- | --- |
| GET | `/api/permissions` | Patient | List grants + doctors + records |
| POST | `/api/permissions` | Patient | `grant` / `revoke` → AuditEvent (hybrid); optional txHash |

### Emergency

| Method | Path | Auth | What it does |
| --- | --- | --- | --- |
| GET/PUT | `/api/emergency/critical-info` | Patient | Read/update critical info + QR token |
| GET | `/api/emergency/token/[token]` | Public | Teaser only (no PHI beyond name/published flag) |
| POST | `/api/emergency/token/[token]` | Provider/owner | Return critical fields if claim/on-chain OK |
| POST | `/api/emergency/claim` | Provider session | Create time-boxed claim; wallet must match session |

### AI

| Method | Path | Auth | What it does |
| --- | --- | --- | --- |
| POST | `/api/ai/analyze-report` | Session | Mistral (or mock) analysis; optional persist `AiInsight` |
| POST | `/api/ai/chat` | Session | Follow-up chat about an insight |
| GET | `/api/ai/insights` | Session | List insights |
| GET | `/api/ai/insights/[id]` | Session | One insight |
| POST | `/api/ai/clinical-brief` | Doctor | Visit-prep brief for a shared patient |
| POST | `/api/ai/facility-ops` | Hospital | Ops brief from facility aggregates |

### Workspaces & audit

| Method | Path | Auth | What it does |
| --- | --- | --- | --- |
| GET | `/api/provider/workspace` | Doctor | Patients from grants/claims + visible records |
| GET | `/api/hospital/workspace` | Hospital admin | Facility stats, staff, patients, policies |
| GET | `/api/audit` | Session | Postgres audit (+ optional chain merge) |

---

## 8. Smart contracts explained

### Deploy order (`scripts/deploy.ts`)

1. Deploy `AuditLog`  
2. Deploy `AccessControlRegistry(auditLog)`  
3. Deploy `PatientRecords(auditLog, accessControl)`  
4. `auditLog.setWriter(accessControl, true)`  
5. `auditLog.setWriter(patientRecords, true)`  

### `AuditLog.sol`

- `logAction(actor, patient, action, recordId, dataHash)` — writers only  
- Stores **no clinical strings** — only bytes32 tags/hashes  
- Queryable append-only history

### `AccessControlRegistry` (`AccessControl.sol`)

| Function | Caller | Meaning |
| --- | --- | --- |
| `grantAccess(provider, recordId, expiry)` | Patient | Activate permission (`recordId=0` = all records) |
| `revokeAccess(provider, recordId)` | Patient | Deactivate |
| `hasAccess(provider, patient, recordId)` | Anyone (view) | Specific grant OR vault-wide OR emergency (limited) |
| `setCriticalInfo(hashes…)` | Patient | Publish hash commitments |
| `emergencyAccess(patient, provider, duration)` | Provider | ≤ 7 days break-glass for critical subset |

### `PatientRecords.sol`

| Function | Meaning |
| --- | --- |
| `addRecord(patient, recordId, ipfsCidHash)` | Index a new encrypted file commitment |
| `getRecords(patient)` | List on-chain index |

`canWrite`: msg.sender is patient **or** has AccessControl permission.

---

## 9. Database (Prisma) explained

| Model | Stores | Does NOT store |
| --- | --- | --- |
| `User` | name, email, passwordHash, role, wallet | — |
| `MedicalRecord` | title, type, CID, hashes, **wrapped** AES key, status, tx | plaintext file, raw AES key |
| `AiInsight` | educational summary, flagged JSON, questions | full medical PDF |
| `EmergencyCriticalInfo` | ER subset fields (prototype cleartext) | full vault |
| `EmergencyAccessToken` | QR token | — |
| `EmergencyClaim` | provider, expiry, optional txHash | full records |
| `AuditEvent` | upload/grant/revoke/view/emergency… | clinical free text |

---

## 10. End-to-end flows (interview favorites)

### A) Upload a record

```
UI UploadDialog
 → useSecureUpload.upload()
   → encryptFile (browser)
   → POST /api/ipfs/upload
   → POST /api/records  (wrap key, pending_chain)
   → PatientRecords.addRecord (optional)
   → PATCH /api/records/:id confirmed
```

### B) Doctor decrypts a shared record

```
Doctor opens record
 → POST /api/records/:id/decrypt-key
    → checkRecordAccess (owner? chain? offline grant?)
    → unwrapAesKey
 → GET /api/ipfs/:cid
 → decryptPayload in browser → view
```

### C) Grant access

```
Permissions UI
 → POST /api/permissions { action:"grant", providerWallet, recordId }
 → AuditEvent row
 → (optional) wallet: AccessControl.grantAccess
 → Doctor workspace picks up grant via lib/provider/access.ts
```

### D) Emergency

```
Patient publishes critical info + QR
 → Provider opens /emergency/{token}
 → Must be logged in as DOCTOR/HOSPITAL + matching wallet
 → POST /api/emergency/claim
 → POST /api/emergency/token/{token} → critical card
```

---

## 11. Security model

| Control | Implementation |
| --- | --- |
| Confidentiality of files | Client AES-GCM before upload |
| Key storage | KEK-wrapped in Postgres (prototype) |
| Authorization | Owner OR on-chain hasAccess OR offline audit grant |
| Chain privacy | Hashes only |
| Role escalation | JWT `update` reloads role from DB only |
| Emergency abuse | Claim requires authenticated provider + wallet match |
| AI safety | Disclaimer; educational tone; server-side API key |
| IPFS scrape | Requires session + CID must exist in MedicalRecord |

---

## 12. Interview / group-leader Q&A

### Q1. What is MediChain AI?

**A:** A patient-owned medical records platform combining client-side encryption, IPFS storage, blockchain access control, and Mistral AI explanations for patients, doctors, and hospitals.

### Q2. Why blockchain if files aren’t on-chain?

**A:** Blockchain gives **tamper-evident audit** and **patient-controlled permissions** without putting PHI on-chain. We store only `recordId`, `ipfsCidHash`, and permission structs.

### Q3. Where is the plaintext file at each step?

**A:** Only in the browser memory during encrypt/decrypt. Never in Postgres. Never on IPFS. Never on-chain.

### Q4. Explain `onChainRecordId`.

**A:** `keccak256(offChainRecordId + ":" + patientWalletLowercase)` — deterministic bytes32 linking off-chain row to chain index without storing the cuid string on-chain.

### Q5. How does a doctor get access?

**A:** Patient grants via Permissions UI (audit mirror) and/or `AccessControl.grantAccess`. Decrypt-key calls `checkRecordAccess` which accepts owner, on-chain grant, or offline grant.

### Q6. What if contracts aren’t deployed?

**A:** Hybrid mode: encrypt + IPFS + Postgres still work; grants via AuditEvent; emergency claims via Postgres. Chain features activate when addresses are set.

### Q7. How is the AES key protected?

**A:** Generated in browser → sent once over HTTPS to `/api/records` → immediately wrapped with server `RECORD_KEK` → only unwrapped after access check on decrypt-key. Prototype; production needs KMS.

### Q8. Difference between emergency access and normal grant?

**A:** Normal grant can open encrypted medical files. Emergency unlocks **critical-info subset** (allergies, meds, blood group) for a time box — not the whole vault (doctor workspace respects this).

### Q9. How does AI fit without leaking PHI to the model train set?

**A:** We send report text/images to Mistral API for inference only (server-side key). Outputs are educational. UI forces a medical disclaimer. We store summaries as `AiInsight`, not as source-of-truth records.

### Q10. Walk me through authentication.

**A:** Register → bcrypt hash in User → login via NextAuth Credentials → JWT with role/wallet → middleware blocks `/dashboard` without session → wallet onboarding if missing → role-based dashboard route.

### Q11. Which file implements upload?

**A:** Client orchestration: `hooks/use-secure-upload.ts`. Crypto: `lib/crypto/aes-client.ts`. APIs: `app/api/ipfs/upload`, `app/api/records`. Chain: `PatientRecords.addRecord` via wagmi.

### Q12. Which file decides if decrypt is allowed?

**A:** `lib/access/check-access.ts` (`checkRecordAccess`), called from `app/api/records/[id]/decrypt-key/route.ts`.

### Q13. How do you prevent a patient from claiming emergency access on someone else?

**A:** `/api/emergency/claim` requires session, rejects `role === PATIENT`, requires `providerWallet === session.walletAddress`.

### Q14. Tech stack?

**A:** Next.js 14, TypeScript, Tailwind/shadcn, Prisma/PostgreSQL, NextAuth, wagmi/viem/RainbowKit, Hardhat/Solidity, Pinata IPFS, Mistral AI, Framer Motion, Zustand, TanStack Query.

### Q15. What would you change for production/HIPAA?

**A:** Real KMS / patient-held keys; encrypt emergency fields at rest; SIWE for wallet link; facility-scoped hospital ACL; rate limits; audit retention policy; formal threat model; no mock offline grants as sole auth; pen-test; BAA with cloud vendors.

### Q16. Explain doctor workspace data source.

**A:** `lib/provider/access.ts` → `getDoctorWorkspace` reads grant/revoke/view `AuditEvent`s + `EmergencyClaim`s, resolves patients, filters records by vault/record scope (not ER for full files).

### Q17. What does the hospital admin see?

**A:** Aggregates (patient/provider/record counts), departments, policies, recent patients metadata, emergency claims — **not** plaintext medical files (`getHospitalWorkspace`).

### Q18. Why Next.js App Router API routes instead of a separate Nest/Express backend?

**A:** Colocation with UI, simpler deploy on Vercel, shared TypeScript types, edge-ready middleware — good for a full-stack prototype. A separate API service is fine later for scaling.

---

## 13. How to demo

```bash
npm install
cp .env.example .env   # DATABASE_URL, NEXTAUTH_*, RECORD_KEK
npx prisma db push
npm run db:seed
npm run dev
```

| Account | Email | Password |
| --- | --- | --- |
| Patient | `patient@demo.medichain` | `Demo1234` |
| Doctor | `doctor@demo.medichain` | `Demo1234` |
| Hospital | `hospital@demo.medichain` | `Demo1234` |

See also [`DEMO_ACCOUNTS.md`](../DEMO_ACCOUNTS.md) for 22 patients / 10 doctors / 4 hospitals.

**Demo script (5 minutes):**

1. Login Ayesha → Records → Decrypt lipid panel  
2. AI Insights → show disclaimer + summary  
3. Permissions → explain grant  
4. Login Hassan → shared patients → decrypt  
5. Hospital Apollo → stats / providers  
6. Optional: `/emergency/demo-emergency-token-ayesha`

---

## 14. Limitations & future work

| Area | Current | Next |
| --- | --- | --- |
| Key management | Server KEK prototype | KMS / threshold / wallet-bound |
| Permissions on-chain UI | Hybrid audit + optional chain | Full wallet grant UX with receipts |
| Hospital tenancy | Global demo aggregates | Per-facility scoping |
| Mobile | Bearer login routes exist | Full mobile app |
| Compliance | Educational prototype | HIPAA/GDPR hardening |
| IPFS | Local pseudo-CID in dev | Always Pinata/Filecoin in prod |

---

## Quick “who owns what” cheat sheet

| Concern | Primary files |
| --- | --- |
| Login/session | `lib/auth.ts`, `middleware.ts` |
| Upload | `hooks/use-secure-upload.ts`, `api/ipfs/*`, `api/records` |
| Decrypt | `api/records/[id]/decrypt-key`, `lib/access/check-access.ts`, `secure-viewer.tsx` |
| Grants | `api/permissions`, `lib/provider/access.ts`, `AccessControl.sol` |
| Emergency | `api/emergency/*`, `components/emergency/*` |
| AI | `lib/ai/mistral.ts`, `api/ai/*` |
| Chain deploy | `scripts/deploy.ts`, `contracts/*` |
| Demo data | `prisma/seed.js`, `prisma/seed-data.js` |

---

*Document version: aligned with MediChain AI main branch. For product overview & Mermaid diagrams, see the root [README.md](../README.md).*
