# MediChain AI — API keys & credentials guide

This document lists **every secret, API key, and configuration value** the MediChain AI app uses, where to get it, how to create an account, and how to put it in `.env`.

> **Security rules**
>
> - Never commit real keys to git. Keep them in `.env` (gitignored) or Vercel env vars.
> - Variables starting with `NEXT_PUBLIC_` are **exposed to the browser**. Only put non-secret IDs there.
> - Server-only secrets: `MISTRAL_API_KEY`, `PINATA_JWT`, `NEXTAUTH_SECRET`, `RECORD_KEK`, `DEPLOYER_PRIVATE_KEY`, database passwords.

---

## Quick map

| Env variable | What it is | Required? | Free tier? | Where to get it |
| --- | --- | --- | --- | --- |
| `DATABASE_URL` | PostgreSQL connection string | **Yes** | Yes (local / free cloud) | Local Postgres or Neon / Supabase |
| `NEXTAUTH_URL` | App public URL | **Yes** | N/A | You set this |
| `NEXTAUTH_SECRET` | Session signing secret | **Yes** | N/A | You generate it |
| `NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID` | WalletConnect Cloud project ID | **Yes** (wallet UI) | Yes | [cloud.walletconnect.com](https://cloud.walletconnect.com) |
| `NEXT_PUBLIC_CHAIN` | `polygonAmoy` or `sepolia` | Optional | N/A | You choose |
| `PINATA_JWT` | Pinata JWT for IPFS pin | Optional* | Yes | [pinata.cloud](https://pinata.cloud) |
| `PINATA_GATEWAY` / `NEXT_PUBLIC_IPFS_GATEWAY` | IPFS HTTP gateway | Optional | Yes | Pinata or public gateway |
| `RECORD_KEK` | Key encryption key for file AES keys | **Yes** (prod) | N/A | You generate it |
| `MISTRAL_API_KEY` | Mistral AI API key | Optional* | Free tier + paid | [console.mistral.ai](https://console.mistral.ai) |
| `MISTRAL_MODEL` | Chat model name | Optional | N/A | Default `mistral-small-latest` |
| `MISTRAL_VISION_MODEL` | Vision model for image reports | Optional | N/A | Default `pixtral-12b-2409` |
| `AMOY_RPC_URL` / `SEPOLIA_RPC_URL` | Blockchain RPC URL | For deploy / chain reads | Free public or Alchemy/Infura | Public RPC or [alchemy.com](https://www.alchemy.com) |
| `DEPLOYER_PRIVATE_KEY` | Wallet private key for Hardhat deploy | For deploy only | N/A | MetaMask export (test wallet!) |
| `NEXT_PUBLIC_*_ADDRESS` | Deployed contract addresses | For full chain features | N/A | After you deploy |

\*Without Pinata, files pin to local `.data/ipfs`. Without Mistral, AI runs in **mock demo mode**.

---

## 1. Database — `DATABASE_URL`

### What it powers

- User accounts (NextAuth credentials)
- Medical record **metadata** (not plaintext clinical files)
- AI insight storage, emergency critical info, audit mirror

### Option A — Local PostgreSQL (development)

1. Install Postgres (macOS example):

   ```bash
   brew install postgresql@14
   brew services start postgresql@14
   ```

2. Create a database:

   ```bash
   createdb medichain_ai
   ```

3. Put in `.env`:

   ```env
   DATABASE_URL="postgresql://YOUR_MAC_USERNAME@localhost:5432/medichain_ai?schema=public"
   ```

   If you set a password:

   ```env
   DATABASE_URL="postgresql://USER:PASSWORD@localhost:5432/medichain_ai?schema=public"
   ```

4. Apply schema:

   ```bash
   cd medichain-ai
   npx prisma db push
   ```

### Option B — Free cloud Postgres (Neon)

1. Go to [https://neon.tech](https://neon.tech) → **Sign up** (GitHub/Google/email).
2. **Create a project** → pick a region near you.
3. Open the project → **Dashboard** → **Connection string**.
4. Copy the **URI** (looks like):

   ```text
   postgresql://user:password@ep-xxx.region.aws.neon.tech/neondb?sslmode=require
   ```

5. Paste into `.env` as `DATABASE_URL=...`
6. Run `npx prisma db push`

### Option C — Supabase

1. Go to [https://supabase.com](https://supabase.com) → create project.
2. **Project Settings** → **Database** → **Connection string** → **URI**.
3. Replace `[YOUR-PASSWORD]` with the DB password you set.
4. Use as `DATABASE_URL`.

---

## 2. NextAuth — `NEXTAUTH_URL` + `NEXTAUTH_SECRET`

### What they power

- Email/password login sessions
- Protecting `/dashboard/*` routes

### `NEXTAUTH_URL`

Your app’s public base URL (no trailing slash).

| Environment | Value |
| --- | --- |
| Local | `http://localhost:3000` |
| Vercel | `https://your-app.vercel.app` |
| Custom domain | `https://app.yourdomain.com` |

```env
NEXTAUTH_URL="http://localhost:3000"
```

### `NEXTAUTH_SECRET`

A long random string used to encrypt/sign cookies. **Not from a website** — you generate it.

**Generate (recommended):**

```bash
openssl rand -base64 32
```

Or:

```bash
node -e "console.log(require('crypto').randomBytes(32).toString('base64'))"
```

```env
NEXTAUTH_SECRET="paste-the-generated-string-here"
```

Use a **different** secret in production.

---

## 3. WalletConnect — `NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID`

### What it powers

- RainbowKit “Connect Wallet” modal
- WalletConnect / mobile wallet deep links

### Full process

1. Open **[https://cloud.walletconnect.com](https://cloud.walletconnect.com)**  
   (Reown / WalletConnect Cloud — same product family.)
2. **Sign up / log in** (email or GitHub).
3. Click **Create** / **New project**.
4. Fill in:
   - **Name:** `MediChain AI` (or any name)
   - **Homepage URL:** `http://localhost:3000` for dev; add production URL later
5. Create the project.
6. Open the project dashboard → copy **Project ID**  
   (a long hex string, e.g. `a1b2c3d4e5...`).
7. Put in `.env`:

```env
NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID="your-project-id-here"
```

8. Restart `npm run dev`.

### Notes

- This value is **public** (safe in the browser). Still use your own project ID, not someone else’s.
- In WalletConnect Cloud, add **allowed origins** / app URLs when you deploy to Vercel so production wallets work.
- Without a valid ID, the connect modal may fail or show warnings.

---

## 4. Chain selection — `NEXT_PUBLIC_CHAIN`

Not an API key. Chooses which testnet RainbowKit and helpers target.

```env
NEXT_PUBLIC_CHAIN="polygonAmoy"
# or
NEXT_PUBLIC_CHAIN="sepolia"
```

| Value | Network | Chain ID |
| --- | --- | --- |
| `polygonAmoy` | Polygon Amoy testnet | 80002 |
| `sepolia` | Ethereum Sepolia | 11155111 |

---

## 5. Pinata (IPFS) — `PINATA_JWT` (+ gateways)

### What it powers

- Pinning **encrypted** medical file blobs to IPFS
- Without it, MediChain uses a **local fallback** folder: `.data/ipfs/` (fine for local demos)

### Full process (Pinata)

1. Go to **[https://pinata.cloud](https://app.pinata.cloud)** → **Sign up** (free tier available).
2. Complete email verification if asked.
3. Open the dashboard → left menu **API Keys** (or **Developers → API Keys**).
4. Click **New Key**.
5. Configure:
   - **Admin** or enable at least: `pinFileToIPFS` / pin file permissions
   - Give it a name: `medichain-dev`
6. Create → **copy the JWT immediately** (often shown only once).
7. Put in `.env`:

```env
PINATA_JWT="eyJhbGciOi...your-long-jwt..."
PINATA_GATEWAY="https://gateway.pinata.cloud/ipfs"
NEXT_PUBLIC_IPFS_GATEWAY="https://gateway.pinata.cloud/ipfs"
```

8. Restart the app. Uploads will try Pinata first, then fall back to local if pin fails.

### Dedicated gateway (optional)

1. In Pinata: **Gateways** → create a dedicated gateway subdomain if offered.
2. Use:

```env
PINATA_GATEWAY="https://YOUR-SUBDOMAIN.mypinata.cloud/ipfs"
NEXT_PUBLIC_IPFS_GATEWAY="https://YOUR-SUBDOMAIN.mypinata.cloud/ipfs"
```

### Free tier limits

- Free plans have monthly pin / bandwidth limits. Check Pinata pricing for current numbers.
- Never pin **plaintext** medical files — this app only pins encrypted envelopes.

---

## 6. Record key encryption — `RECORD_KEK`

### What it powers

- Server wraps each file’s AES key before saving in Postgres (prototype KMS).

### How to get it

Not from a vendor — **generate a strong secret**:

```bash
openssl rand -base64 48
```

```env
RECORD_KEK="paste-generated-secret-here"
```

In production, replace this with a real KMS (AWS KMS, GCP KMS, Vault, etc.). Losing `RECORD_KEK` means you **cannot unwrap** stored file keys.

---

## 7. Mistral AI — `MISTRAL_API_KEY` (+ models)

### What it powers

- `/api/ai/analyze-report` — lab/report summaries, flagged values, doctor questions (`lib/ai/mistral.ts`)
- `/api/ai/chat` — streaming follow-up questions
- Image-based reports use **Pixtral** (OCR-style extraction + analysis)

Without a key, the app uses **mock analysis** so UI still works.

### Full process

1. Go to **[https://console.mistral.ai](https://console.mistral.ai)**.
2. **Sign up / log in**.
3. Open **API Keys** (or **Workspace → API keys**).
4. Click **Create new key**.
5. Name it `medichain-ai-dev`.
6. **Copy the key** immediately — store it safely; you may not see it again.
7. Put in `.env` (**server only — no `NEXT_PUBLIC_`**):

```env
MISTRAL_API_KEY="your-mistral-key-here"
MISTRAL_MODEL="mistral-small-latest"
MISTRAL_VISION_MODEL="pixtral-12b-2409"
```

8. Restart `npm run dev` so Next.js reloads env.
9. Test: Dashboard → **AI Insights** → “Analyze sample lab”, or open a record → **AI Insight** tab.

### Model choice

| Env variable | Default | Notes |
| --- | --- | --- |
| `MISTRAL_MODEL` | `mistral-small-latest` | Fast / cost-effective text analysis + chat |
| `MISTRAL_VISION_MODEL` | `pixtral-12b-2409` | Image lab reports / OCR-style extraction |

Confirm latest model IDs at:  
[https://docs.mistral.ai/getting-started/models/](https://docs.mistral.ai/getting-started/models/)

### Billing

1. Console → **Billing** / **Usage**.
2. Add a payment method if free credits are exhausted.
3. Prefer smaller models for demos to control cost.

---

## 8. Blockchain RPC — `AMOY_RPC_URL` / `SEPOLIA_RPC_URL`

### What they power

- Hardhat deploy to testnet
- Server-side reads: `hasAccess`, audit log from chain, emergency checks

### Option A — Public free RPC (simplest for Amoy)

```env
AMOY_RPC_URL="https://rpc-amoy.polygon.technology"
```

For Sepolia public endpoints vary; many projects use Alchemy/Infura instead.

### Option B — Alchemy (reliable free tier)

1. Go to **[https://www.alchemy.com](https://www.alchemy.com)** → Sign up.
2. **Create App**:
   - Chain: **Polygon** → network **Polygon Amoy**  
     or **Ethereum** → **Sepolia**
3. Open the app → **API Key** → copy **HTTPS** URL.
4. Put in `.env`:

```env
# Polygon Amoy example
AMOY_RPC_URL="https://polygon-amoy.g.alchemy.com/v2/YOUR_ALCHEMY_KEY"

# Or Sepolia
SEPOLIA_RPC_URL="https://eth-sepolia.g.alchemy.com/v2/YOUR_ALCHEMY_KEY"
```

### Option C — Infura

1. [https://infura.io](https://infura.io) → create project.
2. Enable Polygon Amoy / Sepolia.
3. Copy HTTPS endpoint → same env vars as above.

### Test MATIC / ETH for gas

You need test tokens to deploy or send txs:

| Network | Faucet ideas (search current working faucets) |
| --- | --- |
| Polygon Amoy | “Polygon Amoy faucet” (Alchemy, official Polygon faucet, etc.) |
| Sepolia | “Sepolia faucet” (Alchemy, Google Cloud, etc.) |

Paste your **wallet address** (from MetaMask) into the faucet — never paste a private key into a website.

---

## 9. Deployer private key — `DEPLOYER_PRIVATE_KEY`

### What it powers

- Hardhat script: deploy `AuditLog`, `AccessControlRegistry`, `PatientRecords`

### Full process (test wallet only)

1. Install **MetaMask** ([https://metamask.io](https://metamask.io)).
2. Create a **new account** used only for testnet (not your main money).
3. Switch network to **Polygon Amoy** (or Sepolia):
   - MetaMask → Networks → Add network (chain ID `80002` for Amoy).
4. Fund it with faucet tokens.
5. Export private key:
   - MetaMask → account menu → **Account details** → **Show private key** → enter password → copy.
6. Put in `.env` (with or without `0x` prefix — Hardhat config accepts both if formatted correctly):

```env
DEPLOYER_PRIVATE_KEY="0xabc123...your_64_hex_chars"
```

7. Deploy:

```bash
npm run contracts:deploy:amoy
```

8. Copy printed addresses into:

```env
NEXT_PUBLIC_AUDIT_LOG_ADDRESS="0x..."
NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS="0x..."
NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS="0x..."
```

9. Restart the Next app.

### Warnings

- **Never** use a mainnet wallet with real funds for this.
- **Never** commit this key or paste it in Discord/chat.
- Anyone with the private key **owns that wallet**.

---

## 10. Contract addresses (after deploy)

Not third-party API keys. They come from **your** deploy output:

| Variable | Contract |
| --- | --- |
| `NEXT_PUBLIC_AUDIT_LOG_ADDRESS` | `AuditLog` |
| `NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS` | `AccessControlRegistry` |
| `NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS` | `PatientRecords` |

Without them:

- Uploads still encrypt + pin (offline confirm mode)
- Emergency claims work offline
- Audit events still log to Postgres

With them:

- Real on-chain CID writes, grants, emergency access, chain audit reads

---

## Minimal `.env` for local demo

Enough to run login, UI, local IPFS, mock AI:

```env
DATABASE_URL="postgresql://YOUR_USER@localhost:5432/medichain_ai?schema=public"
NEXTAUTH_URL="http://localhost:3000"
NEXTAUTH_SECRET="generate-with-openssl-rand-base64-32"
NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID="from-walletconnect-cloud"
NEXT_PUBLIC_CHAIN="polygonAmoy"
RECORD_KEK="generate-with-openssl-rand-base64-48"
```

## Full-featured `.env` (recommended when ready)

```env
DATABASE_URL="postgresql://..."
NEXTAUTH_URL="http://localhost:3000"
NEXTAUTH_SECRET="..."
NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID="..."
NEXT_PUBLIC_CHAIN="polygonAmoy"

PINATA_JWT="..."
PINATA_GATEWAY="https://gateway.pinata.cloud/ipfs"
NEXT_PUBLIC_IPFS_GATEWAY="https://gateway.pinata.cloud/ipfs"

RECORD_KEK="..."
MISTRAL_API_KEY="..."
MISTRAL_MODEL="mistral-small-latest"
MISTRAL_VISION_MODEL="pixtral-12b-2409"

AMOY_RPC_URL="https://rpc-amoy.polygon.technology"
DEPLOYER_PRIVATE_KEY="0x..."
NEXT_PUBLIC_AUDIT_LOG_ADDRESS="0x..."
NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS="0x..."
NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS="0x..."
```

---

## Setup checklist (order)

1. [ ] Postgres running → `DATABASE_URL` → `npx prisma db push`
2. [ ] Generate `NEXTAUTH_SECRET` + set `NEXTAUTH_URL`
3. [ ] Create WalletConnect Cloud project → `NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID`
4. [ ] Generate `RECORD_KEK`
5. [ ] (Optional) Pinata JWT for real IPFS
6. [ ] (Optional) Mistral API key for live AI analysis + chat
7. [ ] (Optional) MetaMask test wallet + faucet + `DEPLOYER_PRIVATE_KEY` + RPC
8. [ ] (Optional) Deploy contracts → paste three `NEXT_PUBLIC_*_ADDRESS` values
9. [ ] `npm run dev` → register → connect wallet → upload / AI / emergency

---

## Vercel (production) notes

1. Project → **Settings** → **Environment Variables**.
2. Add the same keys as production (use production `DATABASE_URL`, `NEXTAUTH_URL`, secrets).
3. Do **not** set `DEPLOYER_PRIVATE_KEY` on Vercel unless you intentionally run deploy from CI (usually you don’t).
4. Redeploy after changing env vars.

---

## Troubleshooting

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| Login / register 500 | Bad `DATABASE_URL` | Check Postgres is up; re-run `prisma db push` |
| Session doesn’t stick | Missing `NEXTAUTH_SECRET` / wrong `NEXTAUTH_URL` | Generate secret; match URL to browser |
| Wallet modal broken | Invalid WalletConnect Project ID | Create project at cloud.walletconnect.com |
| Upload “local only” | No `PINATA_JWT` | Optional — or add Pinata JWT |
| AI always “demo mode” | No `MISTRAL_API_KEY` | Add key from console.mistral.ai; restart dev server |
| Deploy fails | No funds / bad private key / bad RPC | Faucet + check RPC URL |
| On-chain features no-op | Empty contract addresses | Deploy and set `NEXT_PUBLIC_*_ADDRESS` |

---

## Official links (bookmark)

| Service | URL |
| --- | --- |
| WalletConnect Cloud | https://cloud.walletconnect.com |
| Pinata | https://app.pinata.cloud |
| Mistral Console | https://console.mistral.ai |
| Mistral models | https://docs.mistral.ai/getting-started/models/ |
| Alchemy | https://www.alchemy.com |
| Neon Postgres | https://neon.tech |
| Supabase | https://supabase.com |
| Polygon docs / Amoy | https://docs.polygon.technology |
| MetaMask | https://metamask.io |

---

## Related files in this repo

| File | Role |
| --- | --- |
| `.env.example` | Template of all variables |
| `.env` | Your local secrets (do not commit) |
| `README.md` | Deploy + env summary |
| `docs/API_KEYS.md` | This guide |

After filling `.env`, always restart the dev server:

```bash
cd medichain-ai
npm run dev
```
