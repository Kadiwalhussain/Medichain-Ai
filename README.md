# MediChain AI

Secure, decentralized medical records with AI-powered insights.

**Stack:** Next.js 14 (App Router) · TypeScript · Tailwind · shadcn/ui · Framer Motion · Zustand · TanStack Query · wagmi / viem / RainbowKit · Hardhat / Solidity · Pinata IPFS · Prisma / PostgreSQL · NextAuth · Mistral AI

**Deploy targets:** Vercel (frontend) · Polygon Amoy or Sepolia (contracts)

---

## Features

- Dual auth: email/password (NextAuth) + wallet link (RainbowKit)
- Patient dashboard: overview, encrypted records, permissions shell, AI insights, emergency card, audit log
- Client-side AES-GCM encryption → IPFS (ciphertext only) → on-chain CID hash (`PatientRecords`)
- Access grants / revokes (`AccessControlRegistry`) + append-only `AuditLog`
- Emergency critical-info subset + QR → physician wallet-signed `emergencyAccess`
- On-demand Mistral analysis (server-side API key only) with non-dismissible medical disclaimer

---

## Getting started

### Prerequisites

- Node.js 18+
- PostgreSQL
- npm 9+

### Install & run

```bash
cd medichain-ai
cp .env.example .env   # fill values
npm install
npx prisma db push
npm run dev
```

Open [http://localhost:3000](http://localhost:3000).

### Scripts

| Command | Description |
| --- | --- |
| `npm run dev` | Development server |
| `npm run build` | `prisma generate` + production build |
| `npm run start` | Production server |
| `npm run lint` | ESLint |
| `npm run db:push` | Push Prisma schema |
| `npm run contracts:compile` | Compile Solidity |
| `npm run contracts:test` | Hardhat tests |
| `npm run contracts:deploy:amoy` | Deploy to Polygon Amoy |
| `npm run contracts:deploy:local` | Deploy on Hardhat network |

---

## Environment variables

Copy `.env.example` → `.env`. **Never** prefix secrets with `NEXT_PUBLIC_`.

| Variable | Required | Purpose |
| --- | --- | --- |
| `DATABASE_URL` | Yes | PostgreSQL connection string |
| `NEXTAUTH_URL` | Yes | App URL (e.g. `http://localhost:3000`) |
| `NEXTAUTH_SECRET` | Yes | Session encryption secret |
| `NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID` | Yes (prod) | WalletConnect Cloud project ID |
| `NEXT_PUBLIC_CHAIN` | No | `polygonAmoy` (default) or `sepolia` |
| `PINATA_JWT` | No | Pinata API JWT; without it, local `.data/ipfs` is used |
| `PINATA_GATEWAY` / `NEXT_PUBLIC_IPFS_GATEWAY` | No | IPFS HTTP gateway base |
| `RECORD_KEK` | Yes (prod) | Server KEK wrapping per-file AES keys (**prototype** — use KMS in production) |
| `MISTRAL_API_KEY` | No | Mistral API; mock analysis if unset |
| `MISTRAL_MODEL` | No | Default `mistral-small-latest` |
| `MISTRAL_VISION_MODEL` | No | Default `pixtral-12b-2409` for image reports |
| `AMOY_RPC_URL` / `SEPOLIA_RPC_URL` | Deploy | RPC endpoints |
| `DEPLOYER_PRIVATE_KEY` | Deploy | Deployer key (**never commit**) |
| `NEXT_PUBLIC_AUDIT_LOG_ADDRESS` | Chain features | Deployed `AuditLog` |
| `NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS` | Chain features | Deployed `AccessControlRegistry` |
| `NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS` | Chain features | Deployed `PatientRecords` |

Without contract addresses, uploads still encrypt + pin (offline confirm), emergency claims work in offline mode, and audit events are stored in Postgres.

---

## Deploy contracts (Polygon Amoy)

1. Fund a deployer wallet with Amoy MATIC.
2. Set in `.env`:

```bash
AMOY_RPC_URL=https://rpc-amoy.polygon.technology
DEPLOYER_PRIVATE_KEY=0x...
NEXT_PUBLIC_CHAIN=polygonAmoy
```

3. Compile, test, deploy:

```bash
npm run contracts:compile
npm run contracts:test
npm run contracts:deploy:amoy
```

4. Copy printed addresses into `.env`:

```bash
NEXT_PUBLIC_AUDIT_LOG_ADDRESS=0x...
NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS=0x...
NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS=0x...
```

5. Redeploy/restart the Next app so env is picked up.

Contracts live in `/contracts`:

- `AuditLog.sol` — append-only trail (`GRANT_ACCESS`, `REVOKE_ACCESS`, `UPLOAD_RECORD`, `EMERGENCY_ACCESS`, …)
- `AccessControl.sol` (`AccessControlRegistry`) — grants, revokes, critical-info hashes, `emergencyAccess`
- `PatientRecords.sol` — recordId + `ipfsCidHash` index

---

## Deploy frontend to Vercel

1. Push the repo to GitHub.
2. [vercel.com](https://vercel.com) → **New Project** → import repo → root `medichain-ai` (or monorepo root if applicable).
3. Framework: **Next.js**. Build command: `npm run build`. Output: default.
4. Add **all** production env vars from the table above (including `DATABASE_URL` for a hosted Postgres such as Neon/Supabase, and `NEXTAUTH_URL=https://your-domain.vercel.app`).
5. Deploy.
6. Update WalletConnect / OAuth / callback URLs to the Vercel domain.
7. Re-run contract deploy only if you need new addresses; then update Vercel env and redeploy.

**Notes**

- Use a managed Postgres; do not rely on a local DB on Vercel.
- Set `NEXTAUTH_SECRET` to a long random value.
- Keep `MISTRAL_API_KEY`, `PINATA_JWT`, `RECORD_KEK`, and `DEPLOYER_PRIVATE_KEY` server-only.

---

## End-to-end user flow (acceptance)

1. **Register** as Patient → **link wallet** (or dev demo wallet).
2. **My Records** → encrypt/upload a file (stepper) → appears after confirm.
3. **Permissions** / second account: grant access on-chain when contracts are set.
4. **AI Insight** tab on a record → Analyze (or sample lab) → disclaimer always visible.
5. **AI Insights** page → follow-up chat streams.
6. **Emergency Access** → save critical info → QR → open `/emergency/{token}` in another wallet → sign `emergencyAccess` → high-contrast critical card.
7. **Audit Log** → filter by type; entries for upload / critical_update / emergency; explorer links when `txHash` present.

---

## Privacy

- **Never** put clinical free text on-chain — only hashes / metadata.
- IPFS holds **ciphertext only**.
- Prisma stores metadata, wrapped keys (prototype KEK), emergency critical fields (prototype — encrypt at rest in production), and AI educational summaries.
- AI outputs always show the non-dismissible disclaimer.

---

## Folder structure (high level)

```
medichain-ai/
├── app/                 # App Router (marketing, auth, dashboard, emergency, APIs)
├── components/          # UI, patient shell, landing, AI, emergency, audit
├── contracts/           # Solidity
├── lib/                 # auth, crypto, ipfs, contracts, AI, audit
├── prisma/              # schema
├── scripts/             # Hardhat deploy
├── test/                # Hardhat tests
└── hooks/ store/ types/
```
