# Deploy MediChain AI to Vercel + Supabase

MediChain uses:

| Layer | Technology |
| --- | --- |
| App hosting | **Vercel** (Next.js) |
| Auth (dashboards) | **NextAuth** (email/password) |
| Database (Prisma) | **Supabase Postgres** via `DATABASE_URL` |
| Optional client | **Supabase JS** (`utils/supabase/*`) |

You do **not** need the sample `todos` page from Supabase docs.

---

## 1. Vercel project settings

| Field | Value |
| --- | --- |
| GitHub repo | `Kadiwalhussain/Medichain-Ai` · `main` |
| Framework | **Next.js** |
| Root Directory | **`./`** |
| Build Command | `npm run build` (runs `prisma generate && next build`) |
| Install Command | `npm install` |

---

## 2. Supabase setup

### A) Public API keys (already in your project)

```env
NEXT_PUBLIC_SUPABASE_URL=https://tqbgudwzuqabmmhsqdhg.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

### B) Postgres for Prisma (required)

1. Supabase Dashboard → **Project Settings → Database**
2. **Connection string → URI**
3. Prefer **Transaction** or **Session** pooler for Vercel
4. Paste password into the URI
5. Use that full string as `DATABASE_URL` on Vercel

### Working connection for this project (pooler)

Direct host `db.*.supabase.co` is **IPv6-only** and often fails from local/Vercel IPv4.
Use the **Session pooler** (port **5432**):

```env
DATABASE_URL="postgresql://postgres.tqbgudwzuqabmmhsqdhg:YOUR_PASSWORD@aws-1-ap-south-1.pooler.supabase.com:5432/postgres?sslmode=require"
```

Password has no special characters beyond `-` (no percent-encoding needed):
`Jezmah-1xydxe-zudhyd`

Other shapes (if dashboard shows them):

```env
# Direct (IPv6 — may not work everywhere)
postgresql://postgres:PASSWORD@db.tqbgudwzuqabmmhsqdhg.supabase.co:5432/postgres?sslmode=require

# Transaction pooler (port 6543) — use with ?pgbouncer=true for Prisma
postgresql://postgres.PROJECT_REF:PASSWORD@aws-0-REGION.pooler.supabase.com:6543/postgres?pgbouncer=true&sslmode=require
```

### C) Create tables + demo data (once)

```bash
export DATABASE_URL="YOUR_SUPABASE_URI"
npx prisma db push
npm run db:seed
```

---

## 3. Environment variables on Vercel

Add under **Settings → Environment Variables** (Production + Preview).

### Required

| Name | Example / notes |
| --- | --- |
| `DATABASE_URL` | Supabase Postgres URI (step 2B) |
| `NEXTAUTH_URL` | `https://YOUR-APP.vercel.app` (update after first deploy) |
| `NEXTAUTH_SECRET` | `openssl rand -base64 32` |
| `RECORD_KEK` | `openssl rand -base64 32` (do not rotate carelessly) |
| `NEXT_PUBLIC_SUPABASE_URL` | `https://tqbgudwzuqabmmhsqdhg.supabase.co` |
| `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` | your publishable key |
| `NEXT_PUBLIC_CHAIN` | `polygonAmoy` |
| `NEXT_PUBLIC_WALLETCONNECT_PROJECT_ID` | from cloud.walletconnect.com |

### Strongly recommended

| Name | Notes |
| --- | --- |
| `MISTRAL_API_KEY` | Live AI insights |
| `MISTRAL_MODEL` | `mistral-small-latest` |
| `MISTRAL_VISION_MODEL` | `pixtral-12b-2409` |
| `PINATA_JWT` | Real IPFS pins |
| `PINATA_GATEWAY` | `https://gateway.pinata.cloud/ipfs` |
| `NEXT_PUBLIC_IPFS_GATEWAY` | `https://gateway.pinata.cloud/ipfs` |

### Optional contract addresses

`NEXT_PUBLIC_AUDIT_LOG_ADDRESS`, `NEXT_PUBLIC_ACCESS_CONTROL_ADDRESS`, `NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS`, `AMOY_RPC_URL`

---

## 4. Deploy click path

1. Add env vars (especially `DATABASE_URL` + NextAuth + Supabase public keys)
2. Click **Deploy**
3. Copy the live URL
4. Set `NEXTAUTH_URL` to that URL → **Redeploy**
5. Run `prisma db push` + `db:seed` against production `DATABASE_URL` if not already done

---

## 5. What we installed in the repo

```bash
npm install @supabase/supabase-js @supabase/ssr
```

Helpers:

- `utils/supabase/client.ts` — browser
- `utils/supabase/server.ts` — server components / API
- `utils/supabase/middleware.ts` — session refresh
- `middleware.ts` — Supabase refresh **+** NextAuth dashboard protection

Login for patients/doctors remains **NextAuth** (`/login`). Supabase client is ready for storage/realtime if you extend the app later.

---

## 6. Demo accounts (after seed)

Password for all: `Demo1234`

- `patient@demo.medichain`
- `doctor@demo.medichain`
- `hospital@demo.medichain`
