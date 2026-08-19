# Native iPhone SwiftUI Clone of MediChain AI

| Field | Value |
| --- | --- |
| **Author** | MediChain AI iOS design |
| **Date** | 2026-08-18 |
| **Status** | Revised |
| **Audience** | Senior engineers implementing `/execute-plan` PRs |
| **Repo** | `/Users/muhammadhussainkadiwal/blockchain/medichain-ai` |
| **Proposed location** | `ios/MediChainAI/` (Xcode project inside this monorepo) |

---

## Overview

MediChain AI is a patient-owned healthcare vault: medical files are AES-256-GCM encrypted on the client, ciphertext is pinned to IPFS, metadata and wrapped keys live in Postgres, and permissions/audit optionally land on Polygon. The web product (`Next.js 14` + NextAuth JWT + Prisma) already implements three role dashboards — `PATIENT`, `DOCTOR`, `HOSPITAL_ADMIN` — plus emergency QR, Mistral insights, and a hybrid offline path that works when contracts are not deployed.

This document specifies a **native iPhone-only SwiftUI app (iOS 17+)** that clones every user-facing feature of that product at production visual quality. The iOS client must **not** couple to NextAuth **cookies**, Prisma, or Next.js page routes. It talks to a **stable JSON + Bearer JWT contract** through a protocol-oriented adapter: a **fixture/mock adapter** (demoable on day one with the `DEMO_ACCOUNTS.md` story), a **Next.js REST adapter** (existing routes + a small mobile-auth addition), and a **MongoDB adapter stub** the user will plug in later.

Mobile auth reuses **`next-auth/jwt` `encode` / `decode` against `NEXTAUTH_SECRET`**. The Bearer token is **identity-only**. `getRequestUser` verifies the signature, then loads `User` from Prisma by `id`/`sub`. JWT `role` and `walletAddress` are **never** used for authorization. `POST /api/user/link-wallet` and `GET /api/auth/mobile/me` re-issue a fresh access token so the Keychain copy stays current; the **same** pre-link Bearer still works because the server always trusts the DB row.

Golden rule (cloned verbatim from `README.md`):

```
Plaintext medical file  →  only exists on device during encrypt/decrypt
Ciphertext              →  IPFS (or fixture bundle)
Hashes + permissions    →  blockchain when configured; hybrid audit mirror otherwise
Accounts + metadata     →  backend (Postgres today, Mongo later)
Emergency claims        →  critical-info subset only — never full vault files
```

---

## Background & Motivation

### Current web state (source of truth)

The web app already ships the full product:

| Layer | Location | What it does |
| --- | --- | --- |
| Roles | `prisma/schema.prisma`, `lib/roles.ts` | `PATIENT` / `DOCTOR` / `HOSPITAL_ADMIN` |
| Auth | `lib/auth.ts`, `app/api/auth/register/route.ts` | Register + NextAuth credentials JWT, 30-day session |
| Routing | `lib/routing.ts`, `middleware.ts` | No wallet → `/onboarding/wallet`; else role dashboard |
| Client crypto | `lib/crypto/aes-client.ts` | AES-256-GCM envelope `{ v, alg, iv, ciphertext, mimeType, fileName }` |
| Server KEK | `lib/crypto/key-wrap-server.ts` | Wraps raw AES key before DB write |
| Access | `lib/access/check-access.ts` | Owner → on-chain `hasAccess` → offline `AuditEvent` grant (matches off-chain id **or** `onChainRecordId`) |
| Doctor/hospital | `lib/provider/access.ts` | Workspace aggregates; emergency does **not** unlock files |
| Upload | `hooks/use-secure-upload.ts` | Encrypt → `POST /api/ipfs/upload` → `POST /api/records` → PATCH `{ status, chainId }` |
| Patient IA | `components/patient/nav-config.ts` | Overview, Records, Permissions, Emergency, AI Insights, Audit |
| Design tokens | `app/globals.css`, `tailwind.config.ts` | Medical blue `#0B5FFF`, teal `#00C2A8`, radius `0.75rem` |
| Demo universe | `DEMO_ACCOUNTS.md`, `prisma/seed.js` | Ayesha / Hassan / City Hospital walkthrough |

### Pain points this app solves

1. **NextAuth cookie sessions are the wrong contract for a native client and a future Mongo API.** `URLSession` *can* store cookies; the real blockers are the Credentials CSRF dance (`GET /api/auth/csrf` + `POST /api/auth/callback/credentials`), `SameSite` / `__Secure-` cookie flags across ATS and LAN IPs, and the fact that a Mongo API will not speak NextAuth cookies. A **NextAuth-encoded Bearer JWT in JSON** is the stable contract.
2. **A WebView of the landing/dashboard is not a product.** The marketing page (`app/(marketing)/page.tsx`) and role shells are desktop-first (`lg:grid-cols-5`, sidebar in `components/patient/sidebar.tsx`). iPhone needs native navigation, document picker, camera QR, Keychain, and CryptoKit.
3. **Backend will change.** The user will provide a MongoDB API. If Swift views call `/api/records` shapes ad hoc, the rewrite will touch every screen.
4. **Demo must work offline of the Node server.** Reviewers and App Store screenshots cannot depend on `npm run dev`. The fixture adapter is a first-class backend.

### Why clone hybrid-first

`README.md` §7 and `lib/access/check-access.ts` already treat **hybrid/offline as a complete product path**: upload, decrypt (owner + granted doctor), permissions, emergency claim, audit, and doctor workspace all work from Postgres `AuditEvent` when `NEXT_PUBLIC_*_ADDRESS` are empty. iOS v1 **defaults to this path**. WalletConnect / on-chain `addRecord` / `grantAccess` are explicit non-goals for v1.

---

## Goals & Non-Goals

### Goals

1. Native Swift / SwiftUI iPhone app (iOS 17+, iPhone SE 3 through 16 Pro Max) that clones **all user-facing flows** of the web product (except items listed as non-goals).
2. Marketing/welcome experience implemented natively (Hero → Problem → Solution → Features → Stats → Philosophy → CTA), not a WebView of `app/(marketing)/page.tsx`.
3. Register (account + role) + login + sign out; post-auth wallet gate matching `lib/routing.ts` `postAuthRedirect`.
4. Hybrid wallet link: paste `0x` + generate a demo address (lowercase hex; server checksums). Persist via `POST /api/user/link-wallet`.
5. Patient: Overview, Records (list/detail/upload/decrypt/view), Permissions grant/revoke, Emergency card + QR + publish, AI Insights + analyze + streaming chat, Audit filters.
6. Doctor: shared patients from `GET /api/provider/workspace`, decrypt granted records only, `POST /api/ai/clinical-brief`, emergency claim via QR scan or pasted token.
7. Hospital admin: `GET /api/hospital/workspace` aggregates, policies, `POST /api/ai/facility-ops`. **No file decrypt. No emergency claim UI.**
8. Light + dark theme matching brand tokens in `app/globals.css`.
9. Keychain session + CryptoKit AES-GCM envelope **byte-compatible** with `lib/crypto/aes-client.ts`, proven by a **frozen** envelope/key/plaintext triple in the repo (not a live `db:seed` blob).
10. Accessibility (Dynamic Type, VoiceOver, Reduce Motion), empty/error/loading, offline-aware UI.
11. Protocol-oriented API client with three adapters: Fixture (`actor`), Next.js REST, Mongo stub.
12. Small Next.js mobile-auth addition (`/api/auth/mobile/login`, `/api/auth/mobile/me`) plus `getRequestUser(request)` so existing REST routes accept Bearer without breaking web cookies.

### Non-goals (v1)

- iPad split/column layouts, Mac Catalyst, watchOS, widgets, App Clip.
- WalletConnect / RainbowKit / wagmi / on-chain `PatientRecords.addRecord` / `AccessControl.grantAccess` from the phone.
- Replacing Prisma, migrating the web app to Mongo, or rewriting Next.js pages.
- Patient-held keys / KMS / threshold encryption (web is still `RECORD_KEK` prototype; iOS must not pretend otherwise).
- Storing plaintext medical files or unwrapped AES keys in iCloud / UserDefaults / logs.
- Real clinical-device vitals. Overview health chart clones `lib/mock/patient-data.ts` `mockHealthTrends` (the web Overview is already mock), labeled **Demo trends**.
- Push notifications, Face ID as the *only* unlock, HealthKit import.
- Hospital-admin decrypt, even if a confused API returns a CID.
- **Hospital-admin emergency claim.** The server allows any non-`PATIENT` role to `POST /api/emergency/claim`, but the web hospital shell has no claim UI. iOS does not add one. Deep links for `HOSPITAL_ADMIN` show the public teaser only.
- PDF text extraction / page rasterization for AI analyze. v1 analyze accepts **UTF-8 text** and **jpeg/png** only.
- Doctor follow-up chat on a patient’s insight (`POST /api/ai/chat` is owner-scoped in `app/api/ai/chat/route.ts`).
- Localizing beyond English (copy is English; architecture should not block later localization).
- Certificate pinning (ATS requires HTTPS in Release; that is not pinning).
- Reusing NextAuth **cookies** from `URLSession`.

---

## Proposed Design

### 1. Placement in the monorepo

```
medichain-ai/
├── app/api/                    # existing REST + new mobile-auth (PR2a)
├── lib/auth-request.ts         # NEW: Bearer JWT (identity) or NextAuth session
├── scripts/export-aes-fixture.ts
├── ios/
│   └── MediChainAI/
│       ├── MediChainAI.xcodeproj
│       ├── MediChainAI/        # app target
│       ├── MediChainAITests/
│       └── MediChainAI/Resources/Fixtures/
└── DEMO_ACCOUNTS.md
```

**Why in-repo, not a sibling repo:** the adapter contract, fixture payloads, and AES golden vectors must stay in lockstep with `lib/crypto/aes-client.ts` and `prisma/seed.js`.

**Why not SPM-only first:** PR1 must open in Xcode and run on Simulator with a design-system gallery. A single app target is independently reviewable.

Info.plist:

- `UIDeviceFamily = 1` (iPhone only)
- `LSRequiresIPhoneOS = YES`
- `UILaunchScreen` storyboard-less with brand blue
- Photo Library usage string lands in **PR3** (upload). Camera usage string lands in **PR5** (QR scan). Do not declare unused TCC keys in PR1.
- No `NSHealthShareUsageDescription`

Build settings / xcconfig keys (named, not invented at implement time):

| Key | Debug example | Release | Purpose |
| --- | --- | --- | --- |
| `MEDICHAIN_API_BASE_URL` | `http://127.0.0.1:3000` | `https://<staging-or-prod>` | Next/Mongo adapter origin |
| `MEDICHAIN_PUBLIC_ORIGIN` | `http://127.0.0.1:3000` | same public site as web QR | QR payload `{origin}/emergency/{token}` |
| `MEDICHAIN_ALLOW_LOCALHOST` | `YES` | `NO` | ATS exception for `http://127.0.0.1` and `http://localhost` only |
| `MEDICHAIN_API_BACKEND` | `fixture` | `next` | Default adapter |

`AppConfig` Swift mapping:

```swift
struct AppConfig {
    var apiBaseURL: URL            // MEDICHAIN_API_BASE_URL
    var publicOrigin: URL          // MEDICHAIN_PUBLIC_ORIGIN — NOT API_PUBLIC_ORIGIN
    var allowLocalhost: Bool       // MEDICHAIN_ALLOW_LOCALHOST
    var backend: APIBackend        // MEDICHAIN_API_BACKEND
    var targetChainId: Int         // 80002 (Polygon Amoy) — sent on hybrid PATCH
    var clientVersionHeader: String { "ios/\(Bundle.shortVersion)" }
}
```

Physical-device dogfood cannot use Simulator `localhost`. Use the Mac LAN IP (`http://192.168.x.x:3000`) with `MEDICHAIN_ALLOW_LOCALHOST=YES`, or a staging HTTPS URL. Release forbids cleartext.

### 2. Architecture

```mermaid
flowchart TB
  subgraph App["MediChainAI.app (SwiftUI, iOS 17+)"]
    UI[Role shells + screens]
    VM[Observation view models]
    DS[DesignSystem]
    Crypto[CryptoKit AES-GCM]
    Keychain[KeychainSessionStore]
    Cache[MetadataCache SwiftData]
  end

  subgraph Adapters["MediChainAPI protocol"]
    Fixture["actor FixtureAPIClient"]
    Next[NextAPIClient Bearer]
    Mongo[MongoAPIClient stub]
  end

  subgraph Backends["Backends"]
    Bundled[Bundled fixtures + frozen AES triple]
    NextJS["Next.js /api/* + next-auth/jwt Bearer"]
    Future["Future Mongo REST"]
    IPFS[IPFS ciphertext]
  end

  UI --> VM
  VM --> Adapters
  VM --> Crypto
  VM --> Keychain
  VM --> Cache
  Fixture --> Bundled
  Next --> NextJS
  Next --> IPFS
  Mongo --> Future
```

Layering rules:

| Layer | May import | Must not import |
| --- | --- | --- |
| `App` (composition root) | everything | — |
| `Features/*` | DesignSystem, Domain, Data | `UIKit` except QR/PDF hosts |
| `Domain` | Foundation only | SwiftUI, URLSession |
| `Data` | Domain | SwiftUI views |
| `DesignSystem` | SwiftUI | Domain models of PHI |

Composition root (`MediChainAIApp.swift`) injects a single `AppEnvironment`:

```swift
@MainActor
struct AppEnvironment {
    var api: any MediChainAPI
    var session: SessionStore
    var crypto: RecordCrypto
    var cache: MetadataStore
    var clock: any Clock
}
```

```swift
enum APIBackend: String, CaseIterable {
    case fixture   // default DEBUG / public “Try demo”
    case next      // existing Next.js REST
    case mongo     // same contract, different base URL
}
```

Every Next/Mongo request sets:

```
Authorization: Bearer <token>
Accept: application/json
X-MediChain-Client: ios/1.0.0
```

### 3. Navigation graph

iOS HIG allows **five** tab items. Web patient nav has **six** (`components/patient/nav-config.ts`). We keep all six destinations but collapse Insights + Audit into **More**.

```mermaid
flowchart TD
  Launch[Launch / session restore] --> AuthGate{Keychain session?}
  AuthGate -->|no| Welcome[Welcome / Marketing]
  Welcome --> Login[Login]
  Welcome --> Register[Register 3-step]
  Welcome --> Demo[Try demo → fixture login]
  Login --> WalletCheck
  Register --> WalletCheck
  AuthGate -->|yes| WalletCheck{walletAddress from me/DB?}
  WalletCheck -->|nil| WalletOnboarding[Wallet onboarding]
  WalletCheck -->|set| RoleRouter{role}

  RoleRouter -->|PATIENT| PTabs[Patient TabView]
  RoleRouter -->|DOCTOR| DTabs[Doctor TabView]
  RoleRouter -->|HOSPITAL_ADMIN| HTabs[Hospital TabView]

  PTabs --> PHome[Home / Overview]
  PTabs --> PRec[Records]
  PTabs --> PPerm[Permissions]
  PTabs --> PEr[Emergency]
  PTabs --> PMore[More]
  PMore --> PIns[AI Insights]
  PMore --> PAud[Audit Log]
  PMore --> PSet[Appearance / Wallet / Sign out]

  DTabs --> DHome[Overview]
  DTabs --> DPat[Shared patients]
  DTabs --> DScan[Scan / paste ER token]
  DTabs --> DMore[More: activity / settings]
  DScan --> DClaim[Claim duration picker]

  HTabs --> HHome[Capacity]
  HTabs --> HStaff[Providers]
  HTabs --> HNet[Network patients]
  HTabs --> HPol[Policies]
  HTabs --> HAI[AI ops]
```

Post-auth redirect clones `lib/routing.ts`. Wallet presence is taken from **`GET /api/auth/mobile/me` → DB user**, not from JWT claims.

Deep link / scanned URL `{publicOrigin}/emergency/{token}` and fixture `https://demo.medichain.local/emergency/{token}`:

| Signed-in role | Behavior |
| --- | --- |
| `DOCTOR` | Open claim sheet (scan already parsed the token) |
| `HOSPITAL_ADMIN` | Public teaser only. Copy: “Emergency claim is a provider (doctor) action in this version.” **No claim sheet.** |
| `PATIENT` | If token is theirs → Emergency preview; else teaser + “Sign in as a doctor to claim.” |
| Signed out | Teaser + Sign in |

Associated Domains are **not** v1 (host unknown). v1 parses scanned/pasted URLs only.

Sign out: wipe Keychain + in-memory decrypt cache + **all SwiftData rows whose `ownerUserId` equals the session user** + CID cache; pop to Welcome.

### 4. Swift module / folder layout

```
ios/MediChainAI/MediChainAI/
├── App/
│   ├── MediChainAIApp.swift
│   ├── AppEnvironment.swift
│   ├── RootView.swift
│   └── Config/
│       ├── AppConfig.swift
│       ├── Debug.xcconfig
│       └── Release.xcconfig
├── DesignSystem/
├── Domain/                      # value types, no Codable HTTP wrappers
├── Data/
│   ├── API/
│   │   ├── MediChainAPI.swift
│   │   ├── EnvelopeDecoding.swift   # unwrap convention
│   │   ├── APIError.swift
│   │   ├── HTTPClient.swift
│   │   ├── NextAPIClient.swift
│   │   ├── MongoAPIClient.swift
│   │   └── FixtureAPIClient.swift   # actor
│   ├── DTOs/                        # Codable 1:1 with Appendix A
│   ├── Session/
│   ├── Cache/
│   │   └── MetadataStore.swift
│   └── Crypto/
├── Features/
│   ├── Welcome/
│   ├── Auth/
│   ├── Wallet/
│   ├── Patient/
│   ├── Doctor/
│   │   ├── Scan/                    # PR5 only — do not rewrite in PR7
│   │   └── Workspace/               # PR7
│   ├── Hospital/                    # PR8
│   └── Settings/
└── Resources/
    ├── Assets.xcassets
    └── Fixtures/
        ├── demo-accounts.json
        ├── workspaces.json
        ├── keys.json                # recordId → aesKeyRawBase64
        └── envelopes/
            ├── README.md
            ├── lipid.enc.json       # frozen triple (envelope)
            ├── lipid.key.txt        # raw AES key Base64
            └── lipid.plain.txt      # expected plaintext
```

### 5. Design system (premium healthcare + crypto)

Clone tokens from `app/globals.css` and `tailwind.config.ts`. Do **not** invent a second palette.

| Token | Light | Dark | Source |
| --- | --- | --- | --- |
| Primary | `#0B5FFF` (hsl 217 100% 52%) | `#3377FF` (hsl 217 100% 58%) | `--primary` |
| Accent / teal | `#00C2A8` (hsl 172 100% 38%) | `#14C4B0` (hsl 172 80% 42%) | `--accent` |
| Background | hsl 210 40% 98% | hsl 222 47% 6% | `--background` |
| Card | `#FFFFFF` | hsl 222 40% 9% | `--card` |
| Foreground | hsl 222 47% 11% | hsl 210 40% 98% | `--foreground` |
| Muted fg | hsl 215 16% 42% | hsl 215 16% 70% | `--muted-foreground` |
| Destructive | hsl 0 84% 55% | hsl 0 62% 55% | `--destructive` |
| Radius | 12 pt (`0.75rem`) | same | `--radius` |
| Glass shadow | `0 8 32 0 rgba(11,95,255,0.08)` | `rgba(0,0,0,0.35)` | `shadow-glass` |
| Medical scale | `#eef5ff` … `#0a1f52` | — | `theme.colors.medical` |
| Teal scale | `#edfffb` … `#003230` | — | `theme.colors.teal` |

Typography: SF Pro Text (body), SF Pro Rounded semibold (display), SF Mono 12 pt (`AddressMono`). Theme: `@AppStorage("colorScheme")` system / light / dark. Nav tint `#0B5FFF` light, `#0a1f52` dark.

Record type chips match `typeColor` in `components/dashboard/doctor-dashboard.tsx` (lab sky, prescription violet, imaging amber, discharge teal). Emergency surfaces are high-contrast amber/rose. Upload is a 5-step capsule (Encrypt → Upload → Save → Confirm → Done) matching `components/patient/records/upload-dialog.tsx` `STEPS`. Reduce Motion disables mesh orbit (web: `app/globals.css`).

Landing stats copy is **verbatim** from `components/landing/stats.tsx`:

| Value | Label | Sublabel |
| --- | --- | --- |
| 100% | Patient-owned records | You decide who gets access |
| 3 | Roles supported | Patients · Doctors · Hospitals |
| 100% | Access is logged | See activity anytime |
| 0 | Guesswork required | Plain language + clear controls |

### 6. Auth & session

#### Why not cookies

Every mutating/data route today calls `getServerSession(authOptions)`. Credentials login still needs the CSRF cookie dance. That is a bad native contract and will not exist on Mongo. **Conclusion stands: no cookies.** Alternative C below is the chosen design: a **NextAuth-compatible Bearer JWT** (same `encode`/`decode`, same secret, no cookie jar).

#### JWT library (closed)

| Decision | Value |
| --- | --- |
| Encode/decode | `encode` / `decode` from `next-auth/jwt` |
| Secret | **`NEXTAUTH_SECRET` only** — no `MOBILE_JWT_SECRET`, no fallback string |
| Algorithm | whatever NextAuth v4 already uses for the web session JWT (do not invent HS256-by-hand) |
| `maxAge` | `30 * 24 * 60 * 60` (same as `lib/auth.ts`) |
| Identity claims written | `id` and `sub` = `user.id` (NextAuth session tokens use `token.id`; `sub` is set so either works) |
| Display claims written | `email`, `name`, `role`, `walletAddress` — **for the iOS Keychain snapshot only** |
| Authorization | **Ignore** JWT `role` and `walletAddress`. Always `prisma.user.findUnique({ where: { id } })`. |

`package.json` already depends on `next-auth@^4.24.14`. **Do not add `jose` or `jsonwebtoken`.**

#### `getRequestUser` (normative)

```ts
// lib/auth-request.ts
import { decode } from "next-auth/jwt";
import { getServerSession } from "next-auth";
import { getToken } from "next-auth/jwt";
import type { Role } from "@prisma/client";
import { authOptions } from "@/lib/auth";
import { prisma } from "@/lib/prisma";

export type RequestUser = {
  id: string;
  email: string | null;
  name: string | null;
  role: Role;
  walletAddress: string | null;
};

/** Default on. Set MOBILE_BEARER_AUTH=0 to ignore Authorization and use cookies only. */
export function isMobileBearerEnabled() {
  return process.env.MOBILE_BEARER_AUTH !== "0";
}

export async function getRequestUser(req: Request): Promise<RequestUser | null> {
  const header = req.headers.get("authorization");
  if (header?.startsWith("Bearer ") && isMobileBearerEnabled()) {
    const raw = header.slice("Bearer ".length).trim();
    const token = await decode({
      token: raw,
      secret: process.env.NEXTAUTH_SECRET,
    });
    const id = (token?.id as string | undefined) || (token?.sub as string | undefined);
    if (!id) return null;
    const user = await prisma.user.findUnique({
      where: { id },
      select: {
        id: true,
        email: true,
        name: true,
        role: true,
        walletAddress: true,
      },
    });
    return user;
  }

  const session = await getServerSession(authOptions);
  if (!session?.user?.id) return null;
  return {
    id: session.user.id,
    email: session.user.email ?? null,
    name: session.user.name ?? null,
    role: session.user.role,
    walletAddress: session.user.walletAddress ?? null,
  };
}
```

Rules:

1. Every migrated handler takes `request: Request` (or `{ request: Request }` + params). Handlers that today are `GET()` with no argument **gain** `request: Request`.
2. **Do not** call `getRequestUser` on public routes (see Appendix B).
3. Cookie path is unchanged for the browser (still `getServerSession` via the helper’s fallback).
4. Bearer path is identity-only. After `link-wallet`, `GET /api/records` with the **same** old Bearer succeeds because `walletAddress` is read from Prisma.

#### Token issue / re-issue

```ts
// lib/auth-mobile-token.ts
import { encode } from "next-auth/jwt";

export async function issueMobileToken(user: {
  id: string;
  email: string;
  name: string;
  role: Role;
  walletAddress: string | null;
}) {
  const expiresAt = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000);
  const token = await encode({
    token: {
      id: user.id,
      sub: user.id,
      email: user.email,
      name: user.name,
      role: user.role,
      walletAddress: user.walletAddress,
    },
    secret: process.env.NEXTAUTH_SECRET,
    maxAge: 30 * 24 * 60 * 60,
  });
  return { token, expiresAt: expiresAt.toISOString() };
}
```

| Endpoint | Token behavior |
| --- | --- |
| `POST /api/auth/mobile/login` | Issue. Body `{ token, expiresAt, user }` where `user` is `{ id, name, email, role, walletAddress }` |
| `GET /api/auth/mobile/me` | Load DB user; **re-issue** `{ token, expiresAt, user }` |
| `POST /api/user/link-wallet` | Existing `{ message, user: { id, walletAddress, role } }` **plus**, when the request used Bearer, `{ token, expiresAt }` so Keychain can refresh. Cookie clients ignore the extra fields. |
| `POST /api/auth/register` | Unchanged `{ message, user }`. iOS then calls `mobile/login`. |

iOS `SessionStore` after `link-wallet`: if the response includes `token`, replace Keychain; if not, keep the old token (still valid). Always treat `user.walletAddress` from the **response / subsequent `me`**, never from the old JWT.

#### Validation (unchanged)

`lib/validations/auth.ts`: name 2–80, email, password ≥ 8 + letter + number, confirm match, role enum. Login: email + non-empty password. Demo password `Demo1234`. Wallet: `^0x[a-fA-F0-9]{40}$`. iOS sends **lowercase** `0x` + 40 hex; `getAddress` on the server checksums. **Do not implement EIP-55 in Swift.**

#### Required test (PR2a)

`register → mobile/login → link-wallet → GET /api/records` with the **same** `Authorization` header from login. Expect 200 (empty list is fine). This test fails if anyone authorizes from JWT `walletAddress`.

#### iOS Keychain

`{ token, expiresAt, user }` under `kSecClassGenericPassword`, service `ai.medichain.session`, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, `kSecAttrSynchronizable = false`. On 401: clear session, route to Login.

### 7. Wallet onboarding (hybrid v1)

Web: RainbowKit in `components/auth/wallet-link-flow.tsx` plus a dev skip address. Seed users already have wallets (`prisma/seed.js`).

iOS v1 (no WalletConnect):

1. Call `me` (or use login `user`). If `walletAddress != nil` → skip.
2. Else four pills (Account · Role · Wallet · Dashboard).
3. **Paste** `0x` + 40 hex, or **Generate demo wallet** = 20 `SecRandomCopyBytes` → `"0x" + hex.lowercased()`. No keccak, no private key (v1 never signs).
4. `POST /api/user/link-wallet` `{ walletAddress }`. Replace Keychain token if returned. `me` to confirm. Enter role shell.

Hospital and doctor accounts still need a linked wallet because `GET /api/audit` and emergency claim require `session.user.walletAddress`.

### 8. Client crypto (must match web)

`lib/crypto/aes-client.ts` / `prisma/seed.js` `encryptTextPayload` envelope:

```ts
export type EncryptedPayload = {
  v: 1;
  alg: "AES-GCM";
  iv: string;          // Base64, 12 bytes
  ciphertext: string;  // Base64 (ciphertext || 16-byte GCM tag)
  mimeType: string;
  fileName: string;
};
```

CryptoKit `AES.GCM.SealedBox` splits ciphertext + tag. Concatenate on encode to match WebCrypto.

**Never persist `keyRawBase64`.** RAM only.

#### Frozen golden triple (not a live seed)

`prisma/seed.js` `encryptTextPayload` calls `randomBytes(32)` **every seed run**. Copying `.data/ipfs` without a frozen key cannot prove compatibility.

Commit under `ios/MediChainAI/MediChainAI/Resources/Fixtures/envelopes/`:

| File | Contents |
| --- | --- |
| `lipid.enc.json` | Envelope JSON (`v`, `alg`, `iv`, `ciphertext`, `mimeType`, `fileName`) |
| `lipid.key.txt` | Raw AES-256 key, standard Base64 |
| `lipid.plain.txt` | Expected UTF-8 plaintext (Ayesha lipid report text from `prisma/seed.js` `REPORTS.lipid`) |

Optional `scripts/export-aes-fixture.ts` may regenerate this triple using the same `encryptTextPayload` helper; the committed files are the source of truth. PR3 `CryptoTests` decrypts `lipid.enc.json` with `lipid.key.txt` and asserts `lipid.plain.txt`.

**Fixture `decryptKey` reads `Resources/Fixtures/keys.json` (`recordId → aesKeyRawBase64`). It never calls `RECORD_KEK` / `unwrapAesKey`.** Uploads created in-session store the raw key in the actor’s memory map only.

### 9. Feature-by-feature clone

#### 9.1 Welcome / marketing (native)

Sections and copy from `components/landing/*`. Primary CTA **Create free account**, secondary **Sign in**, tertiary **Try demo** (fixture backend + `patient@demo.medichain` / `Demo1234`). Stats labels are verbatim (§5). Demo hint card lists `patient@` / `doctor@` / `hospital@demo.medichain`.

**App Store:** **Try demo is public** (not a hidden 7-tap). Shipping bundled demo AES keys is accepted for reviewer access; they unlock only the committed demo text reports.

#### 9.2 Register + Login

Same 3-step machine as `components/auth/register-form.tsx`. Role cards clone `ROLE_OPTIONS` in `lib/roles.ts`. Then `POST /api/auth/register` → `POST /api/auth/mobile/login` → wallet gate.

#### 9.3 Patient — Overview

Clone `components/patient/overview/overview-page.tsx`. **No `/api/overview`.** Cards:

| Card | Source |
| --- | --- |
| Total records | `GET /api/records` → `records.count` |
| Active permissions | `GET /api/permissions` → grants where `active` |
| Last AI insight | first of `GET /api/ai/insights` → `summary`, truncated |
| Emergency card | `GET /api/emergency/critical-info` → `info?.published` |

Health chart: bundled `mockHealthTrends`, card title **Demo trends**.

Activity: `GET /api/audit`. If **400** `{ error: "No wallet linked" }` (see `app/api/audit/route.ts`), show an empty feed + “Link a wallet to see audit activity” — do not treat it as a hard Overview failure.

#### 9.4 Patient — Records

List: `GET /api/records` → unwrap `{ records }`. Filters: search, type (`prescription|lab|imaging|discharge|other`), date from/to.

Upload:

1. `PhotosPicker` / `fileImporter` for `public.image`, `com.adobe.pdf`, `public.plain-text`. Soft-cap the **original file at 20 MB**. After encrypt, if envelope UTF-8 bytes > 30 MB, refuse locally (server also 400s). Base64 of ciphertext is ~4/3 of plaintext; a 25 MB PDF will fail the envelope cap.
2. Title, type, facility (default `"Patient upload"`).
3. Hybrid path matching `hooks/use-secure-upload.ts` when contracts are unset:

```
encrypt File → UTF-8 JSON envelope
  → multipart POST /api/ipfs/upload
       field `file`     = envelope JSON bytes (first byte MUST be `{`)
       field `fileName` = optional string, default server-side "record.enc.json"
       400 if `file` missing or first byte ≠ `{`
       200 { cid, gatewayUrl, provider, pinataConfigured }
  → POST /api/records { title, type, facility, mimeType, fileName, fileSize,
                        ipfsCid, aesKeyRawBase64, iv, patientWallet }
  → PATCH /api/records/:id { status: "confirmed", chainId: AppConfig.targetChainId }
```

Do **not** send a JSON body, a field named `envelope`, or a raw PDF/image as `file`. The server (`app/api/ipfs/upload/route.ts`) reads `request.formData()`, requires `file instanceof Blob`, rejects `file.size > 30 MB`, and rejects any payload whose first byte is not `{`.

`patientWallet` must equal the linked wallet (server 403 otherwise). `chainId` is sent even in hybrid (web sends `targetChain.id`).

Secure viewer clones `components/patient/records/secure-viewer.tsx`:

```
POST /api/records/:id/decrypt-key
  → { aesKeyRawBase64, ipfsCid, mimeType, fileName, iv, access }   // access is a string reason
GET  /api/ipfs/:cid
decrypt → NSTemporaryDirectory → Image / PDFKit / text / Quick Look
```

**`GET /api/ipfs/:cid` is not an access-checked download.** It requires a signed-in session and a `MedicalRecord` row with that CID (`app/api/ipfs/[cid]/route.ts`). It does **not** call `checkRecordAccess`. Any authenticated role that knows a CID can fetch **ciphertext**. Authorization for plaintext is solely `decrypt-key`. Document this; do not imply the blob GET is owner-only.

On disappear: delete temp file, drop key. 403 `ACCESS_DENIED` shows the lock empty state.

Hospital admin UI never offers decrypt.

#### 9.5 Patient — Permissions

`GET /api/permissions` → unwrap `{ grants, doctors, records, contractsConfigured }`. Grant sheet: doctor picker or paste `0x`, scope `ALL_RECORDS` or one record id. `POST /api/permissions` `{ action, providerWallet, recordId, meta? }`. Hybrid banner when `contractsConfigured == false`. Cannot grant to self. Revoked rows stay visible, dimmed.

#### 9.6 Patient — Emergency

`GET /api/emergency/critical-info` → `{ info, token, hashes }`.

**`token` is an object**, not a string:

```ts
token: { token: string; active: boolean; patientWallet: string } | null
```

Web already does `data.token?.token` (`components/emergency/emergency-setup-page.tsx`). QR encodes:

```
\(AppConfig.publicOrigin)/emergency/\(token.token)
```

Fixture origin for QR display: `https://demo.medichain.local`.

`PUT` body always includes an explicit `published` boolean. Server default is `data.published ?? true` (`app/api/emergency/critical-info/route.ts`). A draft save that omits the field **publishes**. iOS:

- **Save draft** → `published: false`
- **Publish & show QR** → `published: true`

Never omit the field.

Required fields: `bloodGroup`, `allergies`, `chronicConditions`, `currentMedications`. Optional: `emergencyContact`, `notes`.

Ayesha seed: B+, Penicillin/Peanuts, Type 2 diabetes + mild hypertension, Metformin + Lisinopril, contact Imran Khan, token string `demo-emergency-token-ayesha`.

#### 9.7 Patient — AI Insights

- List: `GET /api/ai/insights` → unwrap `{ insights }`
- Detail: `GET /api/ai/insights/:id` → unwrap `{ insight }`
- Analyze: `POST /api/ai/analyze-report` — v1 body is **either** `{ text, title?, recordType?, recordId?, persist? }` **or** `{ imageBase64, imageMediaType: "image/jpeg"|"image/png", ... }`. Do not send `gif`/`webp` in v1. `persist` defaults **true** on the server if omitted; iOS sends `persist: true` explicitly.
- Chat: `POST /api/ai/chat` `{ insightId, question }` where `question.count >= 3`. **Patient-owned insight only** (`findFirst` `{ id, userId: session.user.id }`). Doctors and hospital admins must not call this. SSE:

```
data: {"text":"…"}
data: {"done":true}
data: {"error":"Stream failed"}
```

Parser must surface `{ error }` as a failed bubble / banner, not swallow it. Accept `\n\n` (normative) and lone `\n` after `data:`.

v1 analyze MIME:

| Decrypted type | Action |
| --- | --- |
| `text/plain`, `text/*` UTF-8 | Send `text` (cap well under 200_000 chars) |
| `image/jpeg`, `image/png` | Send `imageBase64` (no data-URL prefix) + `imageMediaType`. Cap so the JSON string stays under 8_000_000 chars |
| `application/pdf`, other images, `public.data` | Do **not** analyze. Banner: “Export text or a photo of the page.” |

`AiDisclaimerBanner` is non-dismissible on every AI surface. Copy from `components/ai/ai-disclaimer.tsx`:

> This is an AI-generated summary for educational purposes only and does not replace professional medical advice.

#### 9.8 Patient — Audit

`GET /api/audit?eventType&provider&from&to&q` → `{ events }`. Row field for time is **`timestamp`**, not `createdAt`. Also `source` (`db`|`chain`), `explorerUrl`, `actorWallet`. Requires a linked wallet; 400 otherwise.

#### 9.9 Doctor workspace

`GET /api/provider/workspace` → full `DoctorWorkspaceDTO` (Appendix A). Includes `doctor.specialty`, `stats.pendingReviews`, grants with `scope: record|vault|emergency`, records **only if granted** (vault or matching id / `onChainRecordId`), `criticalInfo` only if an **active** emergency claim exists.

- Home: stats cards.
- Shared patients, emergency-active first (server sort).
- Dossier: grants, decrypt granted records (reuse SecureViewer), read-only insights, **AI visit prep** → `POST /api/ai/clinical-brief` `{ patientId }` → unwrap `{ brief, aiConfigured }`. No chat.
- Scan tab: `AVCaptureSession` QR **or paste token** → `GET /api/emergency/token/:token` (public teaser, no auth) → duration picker → `POST /api/emergency/claim` → `POST /api/emergency/token/:token` to reveal.

Claim duration (server `min 60`, `max 7 * 24 * 3600`, default `3600`): discrete picker **60 / 300 / 3600 / 86400 / 604800** (1 min / 5 min / 1 hour / 1 day / 7 days). Default **3600**. Send `providerWallet` equal to the linked wallet; server 403s on mismatch. After Bearer migration, reveal/claim **require** the session user; body wallet that disagrees with the DB wallet is 403. Do not accept a body-only wallet with no Bearer.

Patients cannot claim (403). Emergency does **not** add records to `visibleRecords`.

Hassan demo: vault-wide Ayesha + Bilal CBC + active ER claim on Ayesha.

#### 9.10 Hospital workspace

`GET /api/hospital/workspace` → full `HospitalWorkspaceDTO` (Appendix A), including `facility.code`, `facility.region`, `facility.beds`, provider `views`/`status`, department occupancy, policies, `emergencyClaims`, `recentAudit`.

**PHI rule (client + server):** `recentPatients[].bloodGroup` and `conditions` are shown **only if `emergencyPublished == true`**. Today `getHospitalWorkspace` copies `criticalInfo.bloodGroup` / `chronicConditions` with **no published filter** and separately returns `emergencyPublished` — a real leak. PR2a changes `lib/provider/access.ts` so unpublished rows send `bloodGroup: "—"` and `conditions: "—"`. iOS still guards on `emergencyPublished` so a stale server cannot paint PHI.

**Hospital ER claim is a non-goal.** No Scan tab, no paste-token field, no claim sheet. Deep link: teaser only.

AI ops: `POST /api/ai/facility-ops` with a real `Request` (handler signature changes in PR2a). `{ brief, aiConfigured }`.

`HospitalViewModel` has no `RecordCrypto` / `decryptKey` dependency.

City vs Riverside is email-based on the server (`hospital2` → Riverside). iOS renders the payload.

### 10. Adapter protocol (stable API contract)

Views depend only on `MediChainAPI`. HTTP JSON field names stay **identical** to current Next routes.

#### Unwrap convention (once)

`NextAPIClient` / `MongoAPIClient` decode the **wire envelope**, then return the inner value the protocol names.

| Protocol method | HTTP JSON | Returns |
| --- | --- | --- |
| `listRecords` | `{ records }` | `[MedicalRecordDTO]` |
| `getRecord` | `{ record, access }` | `RecordDetailResponse` (`record` + `access: String`) |
| `createRecord` | `{ record }` | `MedicalRecordDTO` |
| `patchRecord` | `{ record }` **partial** (see DTO) | `PatchedRecordDTO` |
| `listInsights` | `{ insights }` | `[AiInsightListItem]` |
| `getInsight` | `{ insight }` | `AiInsightDetail` |
| `listPermissions` | `{ grants, doctors, records, contractsConfigured }` | `PermissionsResponse` |
| `audit` | `{ events }` | `[AuditEventDTO]` |
| `clinicalBrief` | `{ brief, aiConfigured }` | `ClinicalBriefResponse` |
| `facilityOps` | `{ brief, aiConfigured }` | `FacilityOpsResponse` |
| `analyzeReport` | `{ analysis, insightId, aiConfigured, … }` | `AnalyzeReportResponse` |
| `decryptKey` | flat object | `DecryptKeyResponse` |
| `doctorWorkspace` / `hospitalWorkspace` | top-level object | matching DTO |
| `getCriticalInfo` / `putCriticalInfo` | `{ info, token, hashes }` | `CriticalInfoResponse` |
| `login` / `me` | `{ token, expiresAt, user }` | `AuthSession` |

Do **not** declare `createRecord → MedicalRecordDTO` as if the HTTP body were bare.

#### Protocol

```swift
public protocol MediChainAPI: Sendable {
    func login(email: String, password: String) async throws -> AuthSession
    func register(_ body: RegisterRequest) async throws -> RegisterResponse
    func me() async throws -> AuthSession          // re-issued token
    func linkWallet(address: String) async throws -> LinkWalletResponse

    func listRecords() async throws -> [MedicalRecordDTO]
    func getRecord(id: String) async throws -> RecordDetailResponse
    func createRecord(_ body: CreateRecordRequest) async throws -> MedicalRecordDTO
    func patchRecord(id: String, _ body: PatchRecordRequest) async throws -> PatchedRecordDTO
    func decryptKey(recordId: String) async throws -> DecryptKeyResponse
    func uploadEncryptedEnvelope(_ data: Data, fileName: String) async throws -> IPFSUploadResponse
    func fetchEncryptedBlob(cid: String) async throws -> Data

    func listPermissions() async throws -> PermissionsResponse
    func updatePermission(_ body: PermissionActionRequest) async throws -> PermissionActionResponse

    func getCriticalInfo() async throws -> CriticalInfoResponse
    func putCriticalInfo(_ body: CriticalInfoRequest) async throws -> CriticalInfoResponse
    func getEmergencyTeaser(token: String) async throws -> EmergencyTeaser   // NO bearer required
    func claimEmergency(_ body: EmergencyClaimRequest) async throws -> EmergencyClaimDTO
    func revealEmergency(token: String, providerWallet: String) async throws -> EmergencyReveal

    func listInsights() async throws -> [AiInsightListItem]
    func getInsight(id: String) async throws -> AiInsightDetail
    func analyzeReport(_ body: AnalyzeReportRequest) async throws -> AnalyzeReportResponse
    func streamChat(insightId: String, question: String) -> AsyncThrowingStream<ChatSSEEvent, Error>
    func clinicalBrief(patientId: String) async throws -> ClinicalBriefResponse
    func facilityOps() async throws -> FacilityOpsResponse

    func doctorWorkspace() async throws -> DoctorWorkspaceDTO
    func hospitalWorkspace() async throws -> HospitalWorkspaceDTO

    func audit(_ filter: AuditFilter) async throws -> [AuditEventDTO]
}

enum ChatSSEEvent: Sendable {
    case text(String)
    case done
    case error(String)
}
```

`HTTPClient`: attach Bearer + `X-MediChain-Client`, decode `{ error }` into `APIError`, map 401 / 403 / 404 / 409 / 400. Timeouts: 30 s default, 60 s for AI.

Date decoding: custom `JSONDecoder.dateDecodingStrategy` that tries `ISO8601DateFormatter` with `[.withInternetDateTime, .withFractionalSeconds]` first, then `[.withInternetDateTime]`. Prisma `toISOString()` may include milliseconds.

`MongoAPIClient` is the same class as `NextAPIClient` with `AppConfig.apiBaseURL` pointed at Mongo. Throws `APIError.notConfigured` until that URL is set. Path prefix configurable later (`/v1`); DTOs do not change.

### 11. Fixture adapter (demoable immediately)

`actor FixtureAPIClient: MediChainAPI` — required because the protocol is `Sendable` and the graph mutates (grant, upload, claim).

Default backend for DEBUG Simulator and the public **Try demo** path.

Accounts, wallets, record IDs, tokens, grants, and ER story **must** match `DEMO_ACCOUNTS.md` + `prisma/seed.js` (table in the previous draft is unchanged: Ayesha `0x1111…1111` seven records, Hassan vault + Bilal CBC + active ER, Fatima revoked HbA1c, City vs Riverside).

#### Access engine (normative port)

Port `checkRecordAccess` / `checkOfflineGrant` from `lib/access/check-access.ts`, not a five-bullet paraphrase:

1. Owner (`record.userId == sessionUserId`) → allow `owner`.
2. No wallet → deny `no_wallet`.
3. On-chain branch: fixture has **no contracts**; skip (hybrid).
4. Offline grants for requester wallet vs patient wallet:
   - Vault `ALL_RECORDS` if not revoked (vault revoke after grant wins).
   - Grant `recordId` equals off-chain `MedicalRecord.id`.
   - Grant `recordId` equals `onChainRecordId` **case-insensitively**.
5. Emergency claims **never** allow `decryptKey`.
6. `HOSPITAL_ADMIN` → `decryptKey` throws `forbidden` even if a grant row exists.
7. `getDoctorWorkspace` matches grant ids case-insensitively against both off-chain id and on-chain hash; **never** adds ER claims to `visibleRecords`; `criticalInfo` only when an unexpired claim exists.

A Simulator upload (new `rec_…` + computed `onChainRecordId`) followed by a scoped grant on that id **must** decrypt.

Mutations stay inside the actor. Chat/analyze/briefs: canned Mistral-fallback tone; stream chat as `ChatSSEEvent.text` chunks then `.done`. Optional DEBUG reset in Settings.

### 12. Offline-aware UI (assigned to PR3)

`NWPathMonitor` drives `OfflineBanner`. Pull-to-refresh everywhere.

SwiftData (all rows carry `ownerUserId` = session user id):

| Model | Key | TTL (honor server `Cache-Control`) | Payload |
| --- | --- | --- | --- |
| `CachedRecordList` | `ownerUserId` | records `max-age=15`, SWR 30 | `{ records }` JSON |
| `CachedWorkspace` | `doctor:{id}` / `hospital:{id}` | workspace `max-age=10`, SWR 20 | workspace JSON |
| `CachedPermissions` | `ownerUserId` | 15 s (same as records) | permissions JSON |
| `CachedAudit` | `ownerUserId` | no server cache header — 15 s | `{ events }` JSON |
| `CachedInsightList` | `ownerUserId` | insights `max-age=15`, SWR 30 | `{ insights }` JSON |
| `CachedCID` | `cid` | IPFS `max-age=60` | raw ciphertext bytes |

**Do not** cache unwrapped AES keys or plaintext files.

Wipe rule: on sign-out, delete every row with `ownerUserId == signedOutId` and **all** `CachedCID` rows (CID is not user-keyed; safest is full blob flush).

Stale reads: show last-cached + “Updated {relative}”. Mutations disable when the path is unsatisfied.

### 13. Accessibility & states

Dynamic Type through `.xxxLarge`. VoiceOver labels on decrypt, QR, disclaimer. Status badges include text. `MCSkeleton` for lists. Empty illustrations + copy. Error codes `MC-401`, `MC-403-ACCESS`, `MC-IPFS`. Reduce Motion: skip count-up, mesh, parallax.

### 14. Expected load, latency, storage

| Path | Target (p95, Wi-Fi) |
| --- | --- |
| Login / me | < 400 ms fixture; < 800 ms Next |
| List records / workspace | < 500 ms warm (SwiftData first paint) |
| Upload 2 MB image | < 4 s + network |
| Decrypt + first paint | < 1.5 s after key |
| AI analyze | up to 60 s, cancelable |
| SSE first token | < 1.5 s when Mistral configured |
| Fixture bundle | < 3 MB |
| Metadata cache | < 2 MB |

Warn at 15 MB original file on cellular. Refuse original > 20 MB.

---

## API / Interface Changes

### Auth classification (do not blindly swap)

See Appendix B for the full table. Summary:

- **Public (no `getRequestUser`):** `POST /api/auth/register`, `POST /api/auth/mobile/login`, `GET /api/emergency/token/:token`.
- **Session-optional:** none after migration. Reveal `POST /api/emergency/token/:token` becomes **session-required** (Bearer or cookie) + DB wallet must match `providerWallet`.
- **Session-required:** everything else listed in Appendix B. Each handler **must** take `request: Request`.

`POST /api/ai/facility-ops` today is `export async function POST()` with no `Request`. PR2a changes it to `POST(request: Request)`.

### Existing JSON shapes — **no field renames**

Wire formats stay as they are. iOS DTOs in Appendix C match Appendix A 1:1.

`POST /api/user/link-wallet` success **adds optional** `token` + `expiresAt` when the caller used Bearer. `user` remains `{ id, walletAddress, role }` only (not a full `UserProfile`). iOS `LinkWalletResponse` is that object plus optional token fields.

`GET /api/user/link-wallet` remains `{ user: { id, walletAddress, role, name, email } }`. Prefer `GET /api/auth/mobile/me` from iOS.

### New Next.js surfaces (PR2a)

```
POST /api/auth/mobile/login     → { token, expiresAt, user }
GET  /api/auth/mobile/me        → { token, expiresAt, user }   // re-issue
lib/auth-request.ts             → getRequestUser(request)
lib/auth-mobile-token.ts        → issueMobileToken(user)
```

Feature flag: `MOBILE_BEARER_AUTH=0` disables the Bearer branch. **Rollback is this flag, not reverting handler signatures.**

### Hospital PHI server fix (PR2a)

In `getHospitalWorkspace` (`lib/provider/access.ts`), if `!p.criticalInfo?.published`, emit `bloodGroup: "—"` and `conditions: "—"`.

---

## Data Model Changes

### iOS (SwiftData, local only)

Models listed in §12. No `plaintextBlob`, no `aesKey`. Wipe on sign-out.

### Next.js / Prisma

**No schema changes.** Mobile JWT is stateless. `link-wallet` JSON gains optional `token`/`expiresAt` fields only.

### Migration

Additive. Cookie sessions remain valid. Bearer verify is feature-flagged.

---

## Alternatives Considered

### A. WKWebView shell around the existing Next app

**Pros:** Fastest “app.” **Cons:** desktop sidebar, no native crypto/QR/Keychain quality, dies when Mongo replaces pages. **Rejected.**

### B. Wait for the Mongo API; do not talk to Next.js

**Pros:** One production backend. **Cons:** blocks UI and CryptoKit proof. **Rejected for v1.** Fixture + Next now; Mongo is a base-URL swap.

### C. Reuse NextAuth **cookie** jar (`URLSession` + CSRF)

**Pros:** Zero new routes. **Cons:** CSRF dance, `SameSite` / `__Secure-` flags, LAN IP cookies, Mongo will not speak them. `URLSession` *can* hold cookies — that is not the blocker. **Rejected.**

### C2. NextAuth-compatible Bearer JWT (no cookies) — **chosen**

Return `encode()` from `next-auth/jwt` with `NEXTAUTH_SECRET` as a JSON `token`. `getRequestUser` `decode()`s it, then loads Prisma `User` by `id`/`sub`. Same claim dialect as the web session JWT (`id` + `sub`), no second secret, no `jose`. Authorization is always the DB row (stricter than web, which trusts JWT `role`/`walletAddress` until `session.update()`). Re-issue on `me` and `link-wallet` so the Keychain snapshot stays fresh; identity-only auth means the old token still works.

### D. WalletConnect v1 in the iOS app

**Pros:** RainbowKit parity. **Cons:** hybrid is the documented default. **Deferred.**

### E. Five-tab custom chrome vs `TabView` + More

**Rejected.** System `TabView`; Insights + Audit under More.

### F. Extract a Swift package before any screens

**Rejected.** Single app target first.

### G. Custom `jose` + `MOBILE_JWT_SECRET` with no NextAuth reuse

**Pros:** Isolated rotation. **Cons:** second dialect, `package.json` has no `jose`, Open Question on secret fallback caused the staging-outage risk this revision removes. **Rejected.**

---

## Security & Privacy Considerations

### Threat model (v1)

| Threat | Severity | Mitigation |
| --- | --- | --- |
| Stolen device, unlocked | High | JWT in Keychain `ThisDeviceOnly`; plaintext never persisted |
| Stolen device, locked | Medium | Keychain inaccessible before first unlock; no iCloud sync |
| MITM on debug cleartext | Medium | ATS exception **DEBUG + `MEDICHAIN_ALLOW_LOCALHOST` only**. Release = ATS HTTPS. **Not certificate pinning.** |
| Bearer token leak via logs | High | Never log `Authorization` or `aesKeyRawBase64` |
| Screenshot of ER card / decrypted PDF | Medium | Capture notify overlay; cannot fully prevent |
| Fixture keys in the app bundle | Medium | Frozen demo keys only; unlock committed demo text. Public Try demo is an accepted review trade-off |
| Confused deputy hospital decrypt | High | Hospital VM has no decrypt API; server `checkRecordAccess` |
| Hospital unpublished PHI on network patients | High | Server blanks fields unless `published`; iOS also requires `emergencyPublished` |
| Emergency token enumeration | Medium | Public GET is teaser only |
| Privilege escalation via JWT `role` / stale `walletAddress` | High | **Ignored.** DB is source of truth |
| AI treating output as diagnosis | High | Non-dismissible disclaimer |
| CID ciphertext scrape by any signed-in user | Medium | Already true on web; ciphertext only; document it |
| 30 MB envelope DoS | Low | 20 MB plaintext cap + 30 MB envelope cap |
| Pasteboard wallet / token | Low | No AES keys on pasteboard |

Prototype honesty: do not claim “only you have the key.” Correct copy: “Files are encrypted on your iPhone before upload. The service stores ciphertext and a wrapped key. Only you and people you grant can unlock.”

App Store: health-records organizer / education. No HIPAA, diagnosis, or 911 claims.

---

## Observability

### Client

- `os.Logger` subsystems: `api`, `auth`, `crypto`, `ui`.
- Breadcrumbs: method, path, status, ms, `X-MediChain-Client`. Never record/AI bodies.
- User-visible error codes: `MC-401`, `MC-403-ACCESS`, `MC-IPFS`, `MC-SSE`.

### Server

- Log `[mobile/login]` email domain + outcome, not password.
- Existing `view` audit on non-owner `decrypt-key` stays.
- **This repo has no metrics pipeline.** Do not invent a 5% / 5 min JWT-fail alert. Operators grep **Vercel function logs** for `[mobile/login]`, `[auth-request] decode failed`, and 5xx on `/api/auth/mobile/*`. A hosted metrics alert is a follow-up if the project adds one.

### Rollback

Keep `getRequestUser` and every `request: Request` signature. Set `MOBILE_BEARER_AUTH=0` so only cookies authenticate. In-field iOS builds will 401 until a store update — that is acceptable if Bearer verify is what broke. **Do not** revert signatures as the rollback plan.

---

## Rollout Plan

### Feature flags

| Flag | Default | Purpose |
| --- | --- | --- |
| `MEDICHAIN_API_BACKEND` | `fixture` DEBUG / `next` when base URL is production | Adapter |
| `MOBILE_BEARER_AUTH` | on (`!== "0"`) | Server Bearer branch |
| `enableCameraQR` | true after PR5 | Doctor scan |
| `enableUpload` | true after PR3 | Patient upload |
| `enableAIChat` | true after PR6 | SSE |
| `enableWalletConnect` | **false** | Dead in v1 |

### Staged delivery

1. Internal: fixture-only TestFlight, public **Try demo**, Ayesha 10-minute tour.
2. Dogfood: Next adapter against staging + seeded DB + `NEXTAUTH_SECRET`. Physical devices use LAN IP or HTTPS, not `localhost`.
3. External TestFlight + App Store: **Try demo** stays on Welcome; **Use my account** talks to Next/Mongo.

### Rollback

`MOBILE_BEARER_AUTH=0` + previous TestFlight. Fixture still works.

---

## Open Questions

Closed in this revision (do not contradict Key Decisions):

- Ship Next now vs wait for Mongo → **ship fixture + Next now** (KD 2).
- Include mobile-auth routes → **yes, PR2a** (KD 3).
- WalletConnect in v1 → **no** (KD 4).
- Demo in the App Store → **public Try demo** (KD 16).
- JWT secret / library → **`next-auth/jwt` + `NEXTAUTH_SECRET` only**; identity-only + re-issue (KD 3, 17).
- Overview health chart → **keep, labeled Demo trends** (KD 14).
- Hospital ER claim → **non-goal** (KD 18).
- Token after link-wallet → **re-issue on `me` and `link-wallet`; same old Bearer still authorized** (KD 17).

Still unresolved (need a host or a later product call, not blockers for v1 implementation):

1. **Universal Links host** for `/emergency/{token}` — needs the production domain. v1 parses QR/pasted URLs only.
2. **Face ID to open SecureViewer** — not required to clone the web. Candidate v1.1.
3. **Will the future Mongo API preserve Appendix A JSON?** Assumed yes; if not, only `MongoAPIClient` path-maps. Confirm when the API is provided.

---

## Key Decisions

1. **In-repo Xcode project at `ios/MediChainAI/`.** AES fixtures and the API contract stay next to `lib/crypto/aes-client.ts` and `app/api/**`.

2. **Protocol-oriented `MediChainAPI` with three adapters (Fixture actor, Next, Mongo stub).** Screens never import URL paths.

3. **NextAuth-compatible Bearer JWT via `next-auth/jwt` `encode`/`decode` and `NEXTAUTH_SECRET` only.** `getRequestUser` verifies then loads Prisma `User` by `id`/`sub`. JWT `role` and `walletAddress` are ignored for authorization. Cookie NextAuth stays for the browser.

4. **Hybrid/offline is the v1 default.** No WalletConnect, no `addRecord` from the phone. Upload PATCH-confirms with `{ status: "confirmed", chainId: 80002 }`.

5. **CryptoKit envelope is WebCrypto-compatible: Base64(ciphertext ∥ tag), 12-byte IV, `v: 1`, `alg: "AES-GCM"`.** Proven by the **frozen** `lipid.*` triple, not a live seed blob.

6. **Plaintext and raw AES keys never leave RAM / `NSTemporaryDirectory`.** Keychain holds only the session JWT. SwiftData holds metadata / ciphertext CIDs only. Fixture keys live in `keys.json` + the actor map.

7. **Emergency claims never unlock files.** Re-asserted in the Fixture port of `checkOfflineGrant`, Doctor dossier, and Hospital VM.

8. **iPhone-only `TabView` (5 tabs) + More for Insights/Audit.**

9. **Native marketing, not a WebView.** Stats copy is verbatim from `components/landing/stats.tsx`.

10. **Non-dismissible AI disclaimer on every AI surface.** Same sentence as `AI_DISCLAIMER_TEXT`.

11. **Fixture adapter is default in DEBUG and the public App Store Try demo path.**

12. **Hospital admin cannot decrypt.**

13. **Single app target for v1.**

14. **Overview summary cards are live counts.** Health sparkline stays bundled, labeled Demo trends.

15. **SSE chat uses `URLSession.bytes` and surfaces `text` / `done` / `error` frames.** Chat is patient-owned.

16. **App Store ships a public Try demo (fixture).** Not a hidden gesture.

17. **Re-issue the access token from `GET /api/auth/mobile/me` and Bearer `POST /api/user/link-wallet`.** Authorization does not depend on that re-issue; the same pre-link Bearer must pass `GET /api/records`.

18. **Hospital ER claim is out of v1.** Deep links do not open a claim sheet for `HOSPITAL_ADMIN`. Doctor scan/paste is the only native claim path.

19. **v1 analyze is UTF-8 text + jpeg/png only.** PDF/other: “Export text or a photo of the page.”

20. **Server + client hide unpublished hospital `bloodGroup` / `conditions`.**

21. **PR2 is split (2a backend, 2b iOS HTTP+auth UI, 2c fixture).** Hospital is its own PR. SwiftData/offline land in PR3. One critical path (see PR Plan).

---

## Risks

| Risk | Severity | Mitigation |
| --- | --- | --- |
| CryptoKit vs WebCrypto tag/IV mismatch | **High** | Frozen `lipid.*` triple in PR3; do not merge upload without that test |
| Authorizing from JWT `walletAddress` | **High** | Identity-only `getRequestUser`; PR2a same-Bearer-after-link test |
| Auth-gating public teaser / register | **High** | Appendix B; PR2a checklist |
| Forgetting `request: Request` on a `GET()` | Medium | Appendix B migration list |
| Tab overflow / lost Audit | Medium | More + Home “See all” |
| SSE `{ error }` swallowed | Medium | `ChatSSEEvent.error` required in PR6 |
| 20/30 MB envelope math | Medium | Cap original file at 20 MB |
| App Review medical claims | Medium | Disclaimer + public demo accounts |
| Shipping demo AES keys | Medium | Keys unlock bundled demo text only; public Try demo is explicit |
| Mongo JSON drift | Medium | Appendix A contract tests |
| Physical device vs localhost ATS | Medium | Document LAN IP / staging; `MEDICHAIN_ALLOW_LOCALHOST` |
| Hospital unpublished PHI | High | PR2a server blank + iOS `emergencyPublished` guard |

---

## References

- `README.md` — architecture, golden rule, hybrid mode
- `DEMO_ACCOUNTS.md` — accounts, Ayesha tour, tokens
- `prisma/schema.prisma`, `prisma/seed.js`
- `lib/auth.ts`, `lib/validations/auth.ts`, `lib/roles.ts`, `lib/routing.ts`
- `lib/crypto/aes-client.ts`, `lib/crypto/key-wrap-server.ts`
- `lib/access/check-access.ts`, `lib/provider/access.ts`, `lib/audit/log-event.ts`
- `lib/ai/mistral.ts`, `types/ai.ts`, `types/patient.ts`
- `app/api/**/route.ts`
- `hooks/use-secure-upload.ts`
- `components/patient/nav-config.ts`, `components/landing/*`, `components/ai/ai-disclaimer.tsx`, `components/emergency/emergency-setup-page.tsx`
- `app/globals.css`, `tailwind.config.ts`, `app/layout.tsx`
- `next-auth/jwt` `encode` / `decode` (NextAuth v4)
- Apple HIG: Tabs, Health & Fitness, Privacy

---

## Appendix A — Frozen JSON examples (live route shapes)

These are the wire envelopes `NextAPIClient` must decode. Field names are taken from the route handlers cited. Values are representative of the Ayesha / Hassan / City Hospital seed.

### `POST /api/auth/register` 201

```json
{
  "message": "Account created successfully",
  "user": {
    "id": "clxuser0001",
    "name": "Ayesha Khan",
    "email": "patient@demo.medichain",
    "role": "PATIENT",
    "walletAddress": null
  }
}
```

### `POST /api/auth/mobile/login` 200 / `GET /api/auth/mobile/me` 200

```json
{
  "token": "<next-auth/jwt compact>",
  "expiresAt": "2026-09-17T12:00:00.000Z",
  "user": {
    "id": "clxuser0001",
    "name": "Ayesha Khan",
    "email": "patient@demo.medichain",
    "role": "PATIENT",
    "walletAddress": "0x1111111111111111111111111111111111111111"
  }
}
```

### `POST /api/user/link-wallet` 200 (Bearer)

```json
{
  "message": "Wallet linked successfully",
  "user": { "id": "clxuser0001", "walletAddress": "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb0", "role": "PATIENT" },
  "token": "<re-issued compact>",
  "expiresAt": "2026-09-17T12:00:00.000Z"
}
```

Cookie clients receive the same `message` + `user` and may omit or ignore `token`.

### `GET /api/records` 200

```json
{
  "records": [
    {
      "id": "seed_rec_ayesha_lipid",
      "title": "Lipid panel — Mar 2026",
      "type": "lab",
      "facility": "City Diagnostics",
      "provider": "Lab Corp Network",
      "summary": "LDL and triglycerides elevated vs target; HDL adequate.",
      "mimeType": "text/plain",
      "fileName": "lipid-panel-2026-03-10.txt",
      "fileSize": 412,
      "ipfsCid": "bafydevaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
      "ipfsCidHash": "0xabc…",
      "onChainRecordId": "0xdef…",
      "patientWallet": "0x1111111111111111111111111111111111111111",
      "status": "confirmed",
      "txHash": "0x1111…",
      "chainId": 80002,
      "createdAt": "2026-08-14T10:00:00.000Z"
    }
  ]
}
```

Never includes `wrappedAesKey`.

### `GET /api/records/:id` 200

```json
{
  "record": { "id": "seed_rec_ayesha_lipid", "userId": "clxuser0001", "title": "Lipid panel — Mar 2026", "type": "lab", "facility": "City Diagnostics", "provider": "Lab Corp Network", "summary": "LDL and triglycerides elevated vs target; HDL adequate.", "mimeType": "text/plain", "fileName": "lipid-panel-2026-03-10.txt", "fileSize": 412, "ipfsCid": "bafydev…", "ipfsCidHash": "0xabc…", "onChainRecordId": "0xdef…", "patientWallet": "0x1111111111111111111111111111111111111111", "status": "confirmed", "txHash": "0x1111…", "chainId": 80002, "createdAt": "2026-08-14T10:00:00.000Z" },
  "access": "owner"
}
```

`access` is a **string reason**: `owner` | `granted` | `offline_grant`. It is **not** `{ allowed, reason }`.

### `POST /api/records` 201

```json
{ "record": { "id": "rec_…", "title": "…", "type": "lab", "facility": "Patient upload", "mimeType": "image/jpeg", "fileName": "lab.jpg", "fileSize": 120000, "ipfsCid": "bafy…", "ipfsCidHash": "0x…", "onChainRecordId": "0x…", "patientWallet": "0x1111…1111", "status": "pending_chain", "createdAt": "2026-08-18T12:00:00.000Z" } }
```

### `PATCH /api/records/:id` 200 (partial record)

```json
{ "record": { "id": "rec_…", "status": "confirmed", "txHash": null, "chainId": 80002, "ipfsCid": "bafy…", "onChainRecordId": "0x…", "ipfsCidHash": "0x…" } }
```

### `POST /api/records/:id/decrypt-key` 200

```json
{
  "aesKeyRawBase64": "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=",
  "ipfsCid": "bafydev…",
  "mimeType": "text/plain",
  "fileName": "lipid-panel-2026-03-10.txt",
  "iv": "AAAAAAAAAAAA",
  "access": "owner"
}
```

403: `{ "error": "Access Denied", "code": "ACCESS_DENIED", "message": "…", "reason": "denied"|"no_wallet" }`.

### `POST /api/ipfs/upload` — request then 200

**Request** (`multipart/form-data`, not JSON) — `app/api/ipfs/upload/route.ts`:

| Field | Required | Value |
| --- | --- | --- |
| `file` | **yes** | `Blob` / file part whose UTF-8 body is the AES-GCM envelope JSON. First byte **must** be `{`. Server 400s `"Missing encrypted file field"` if absent, `"Rejected: payload must be an encrypted JSON envelope. Encrypt client-side first."` if the head is not `{`, `"Encrypted payload too large (max 30MB)"` if `file.size > 30 * 1024 * 1024`. |
| `fileName` | no | String. Default `"record.enc.json"` when omitted or not a string. |

```
Content-Type: multipart/form-data
--boundary
Content-Disposition: form-data; name="file"; filename="lipid-panel-2026-03-10.txt.enc.json"
Content-Type: application/json

{"v":1,"alg":"AES-GCM","iv":"…","ciphertext":"…","mimeType":"text/plain","fileName":"lipid-panel-2026-03-10.txt"}
--boundary
Content-Disposition: form-data; name="fileName"

lipid-panel-2026-03-10.txt.enc.json
--boundary--
```

**Response 200:**

```json
{ "cid": "bafy…", "gatewayUrl": "/api/ipfs/bafy…", "provider": "local", "pinataConfigured": false }
```

### `GET /api/permissions` 200

```json
{
  "grants": [
    {
      "id": "clxgrant1",
      "providerWallet": "0x2222222222222222222222222222222222222221",
      "providerName": "Dr. Hassan Raza",
      "providerEmail": "doctor@demo.medichain",
      "recordId": "ALL_RECORDS",
      "recordTitle": "All records (vault-wide)",
      "scope": "vault",
      "active": true,
      "meta": "Granted vault-wide access to 0x22222222…",
      "txHash": null,
      "createdAt": "2026-08-10T10:00:00.000Z"
    }
  ],
  "doctors": [
    { "id": "clxdoc1", "name": "Dr. Hassan Raza", "email": "doctor@demo.medichain", "walletAddress": "0x2222222222222222222222222222222222222221" }
  ],
  "records": [
    { "id": "seed_rec_ayesha_lipid", "title": "Lipid panel — Mar 2026", "type": "lab", "onChainRecordId": "0xdef…" }
  ],
  "contractsConfigured": false
}
```

### `POST /api/permissions` 201

```json
{ "ok": true, "action": "grant", "providerWallet": "0x2222…2221", "recordId": "ALL_RECORDS", "hybrid": true, "message": "Permission saved offline (audit mirror). Deploy contracts for on-chain enforcement." }
```

### `GET /api/emergency/critical-info` 200

```json
{
  "info": {
    "id": "clxinfo1",
    "userId": "clxuser0001",
    "bloodGroup": "B+",
    "allergies": "Penicillin, Peanuts",
    "chronicConditions": "Type 2 diabetes, Mild hypertension",
    "currentMedications": "Metformin 500mg BID; Lisinopril 10mg daily",
    "emergencyContact": "Imran Khan · +92 300 1234567",
    "notes": "Prefers Urdu/English. Wearer of medical alert bracelet.",
    "published": true,
    "payloadHash": "0x…",
    "updatedAt": "2026-08-18T10:00:00.000Z",
    "createdAt": "2026-08-01T10:00:00.000Z"
  },
  "token": {
    "token": "demo-emergency-token-ayesha",
    "active": true,
    "patientWallet": "0x1111111111111111111111111111111111111111"
  },
  "hashes": {
    "bloodGroupHash": "0x…",
    "allergiesHash": "0x…",
    "chronicConditionsHash": "0x…",
    "medicationsHash": "0x…",
    "payloadHash": "0x…"
  }
}
```

`token` is **this object or `null`**, never a bare string.

### `GET /api/emergency/token/:token` 200 (public)

```json
{
  "token": "demo-emergency-token-ayesha",
  "patientWallet": "0x1111111111111111111111111111111111111111",
  "patientName": "Ayesha",
  "criticalPublished": true
}
```

### `POST /api/emergency/claim` 201

```json
{
  "claim": {
    "id": "clxclaim1",
    "patientWallet": "0x1111111111111111111111111111111111111111",
    "providerWallet": "0x2222222222222222222222222222222222222221",
    "providerUserId": "clxdoc1",
    "durationSeconds": 3600,
    "expiresAt": "2026-08-18T13:00:00.000Z",
    "txHash": null,
    "chainId": null,
    "createdAt": "2026-08-18T12:00:00.000Z"
  }
}
```

### `POST /api/emergency/token/:token` 200 (reveal)

```json
{
  "patientWallet": "0x1111111111111111111111111111111111111111",
  "critical": {
    "bloodGroup": "B+",
    "allergies": "Penicillin, Peanuts",
    "chronicConditions": "Type 2 diabetes, Mild hypertension",
    "currentMedications": "Metformin 500mg BID; Lisinopril 10mg daily",
    "emergencyContact": "Imran Khan · +92 300 1234567",
    "notes": "Prefers Urdu/English. Wearer of medical alert bracelet."
  },
  "claim": {
    "expiresAt": "2026-08-18T13:00:00.000Z",
    "txHash": null,
    "providerWallet": "0x2222222222222222222222222222222222222221"
  }
}
```

### `GET /api/audit` 200

```json
{
  "events": [
    {
      "id": "clxaud1",
      "source": "db",
      "eventType": "grant",
      "actorWallet": "0x1111111111111111111111111111111111111111",
      "provider": "0x2222222222222222222222222222222222222221",
      "recordId": "ALL_RECORDS",
      "txHash": null,
      "chainId": null,
      "timestamp": "2026-08-10T10:00:00.000Z",
      "explorerUrl": null,
      "meta": "Granted vault-wide access to 0x22222222…"
    }
  ]
}
```

Time field is **`timestamp`**. 400 if no wallet: `{ "error": "No wallet linked" }`.

### `GET /api/ai/insights` 200

```json
{
  "insights": [
    {
      "id": "seed_insight_ayesha_lipid",
      "recordId": "seed_rec_ayesha_lipid",
      "recordTitle": "Lipid panel — Mar 2026",
      "recordType": "lab",
      "summary": "Your recent lipid panel shows…",
      "flaggedCount": 3,
      "model": "mistral-small-latest",
      "createdAt": "2026-08-14T10:05:00.000Z"
    }
  ]
}
```

### `GET /api/ai/insights/:id` 200

```json
{
  "insight": {
    "id": "seed_insight_ayesha_lipid",
    "recordId": "seed_rec_ayesha_lipid",
    "recordTitle": "Lipid panel — Mar 2026",
    "recordType": "lab",
    "summary": "Your recent lipid panel shows…",
    "flaggedCount": 3,
    "model": "mistral-small-latest",
    "createdAt": "2026-08-14T10:05:00.000Z",
    "flaggedValues": [
      { "name": "LDL", "value": "142 mg/dL", "referenceRange": "< 100", "severity": "high", "explanation": "Often discussed with a clinician; not a diagnosis." }
    ],
    "questionsForDoctor": ["Should we repeat lipids in 12 weeks?"],
    "sourceExcerpt": "CITY DIAGNOSTICS — Lipid Panel…"
  }
}
```

### `POST /api/ai/analyze-report` 200

```json
{
  "analysis": {
    "summary": "…",
    "flaggedValues": [],
    "questionsForDoctor": [],
    "model": "mistral-small-latest",
    "analyzedAt": "2026-08-18T12:00:00.000Z"
  },
  "insightId": "clxinsnew",
  "aiConfigured": false,
  "mistralConfigured": false,
  "claudeConfigured": false
}
```

### `POST /api/ai/clinical-brief` 200

```json
{
  "brief": {
    "headline": "Visit prep — Ayesha Khan",
    "patientSnapshot": "…",
    "priorities": ["Review lipids", "Glycemic goals"],
    "redFlags": [],
    "suggestedQuestions": ["Any chest pain since discharge?"],
    "handoffNotes": "…",
    "model": "mock",
    "generatedAt": "2026-08-18T12:00:00.000Z"
  },
  "aiConfigured": false
}
```

### `POST /api/ai/facility-ops` 200

```json
{
  "brief": {
    "headline": "City General — ops brief",
    "capacity": "Average occupancy 69%.",
    "riskWatch": ["ER occupancy 86%"],
    "actionItems": ["Review active emergency claims"],
    "complianceNotes": "Admins do not decrypt files.",
    "model": "mock",
    "generatedAt": "2026-08-18T12:00:00.000Z"
  },
  "aiConfigured": false
}
```

### `GET /api/provider/workspace` 200

```json
{
  "doctor": {
    "id": "clxdoc1",
    "name": "Dr. Hassan Raza",
    "email": "doctor@demo.medichain",
    "walletAddress": "0x2222222222222222222222222222222222222221",
    "specialty": "Internal Medicine · Cardiology consult"
  },
  "patients": [
    {
      "id": "clxuser0001",
      "name": "Ayesha Khan",
      "email": "patient@demo.medichain",
      "walletAddress": "0x1111111111111111111111111111111111111111",
      "grants": [
        { "recordId": "ALL_RECORDS", "meta": "…", "createdAt": "2026-08-10T10:00:00.000Z", "active": true, "scope": "vault" },
        { "recordId": null, "meta": "Emergency access · 60 min window", "createdAt": "2026-08-18T11:10:00.000Z", "active": true, "scope": "emergency" }
      ],
      "records": [
        { "id": "seed_rec_ayesha_lipid", "title": "Lipid panel — Mar 2026", "type": "lab", "facility": "City Diagnostics", "summary": "…", "createdAt": "2026-08-14T10:00:00.000Z", "status": "confirmed" }
      ],
      "insights": [
        { "id": "seed_insight_ayesha_lipid", "recordTitle": "Lipid panel — Mar 2026", "summary": "…", "flaggedCount": 3, "model": "mistral-small-latest", "createdAt": "2026-08-14T10:05:00.000Z" }
      ],
      "criticalInfo": {
        "bloodGroup": "B+",
        "allergies": "Penicillin, Peanuts",
        "chronicConditions": "Type 2 diabetes, Mild hypertension",
        "currentMedications": "Metformin 500mg BID; Lisinopril 10mg daily",
        "emergencyContact": "Imran Khan · +92 300 1234567",
        "notes": "Prefers Urdu/English. Wearer of medical alert bracelet."
      },
      "emergencyClaim": { "id": "clxclaim1", "expiresAt": "2026-08-18T13:00:00.000Z", "durationSeconds": 3600, "active": true },
      "lastActivityAt": "2026-08-18T11:10:00.000Z"
    }
  ],
  "stats": {
    "sharedPatients": 2,
    "activeGrants": 3,
    "emergencyClaims": 1,
    "recordsAccessible": 8,
    "pendingReviews": 2
  },
  "recentActivity": [
    { "id": "clxact1", "title": "Emergency access claim", "meta": "0x1111…", "createdAt": "2026-08-18T11:10:00.000Z", "type": "emergency" }
  ]
}
```

`criticalInfo` is `null` when there is no active ER claim. `records` never include ER-only patients’ vault.

### `GET /api/hospital/workspace` 200 (post-PR2a PHI filter)

```json
{
  "facility": {
    "name": "City General Hospital",
    "code": "CGH-01",
    "region": "Metro Central",
    "adminName": "City Hospital Admin",
    "adminEmail": "hospital@demo.medichain",
    "network": "MediChain Partner Network",
    "beds": 82
  },
  "stats": {
    "patients": 3,
    "providers": 2,
    "records": 11,
    "activeGrants": 4,
    "emergencyClaims": 1,
    "aiInsights": 5,
    "avgOccupancy": 69
  },
  "providers": [
    {
      "id": "clxdoc1",
      "name": "Dr. Hassan Raza",
      "email": "doctor@demo.medichain",
      "walletAddress": "0x2222222222222222222222222222222222222221",
      "specialty": "Internal Medicine · Cardiology consult",
      "activeGrants": 2,
      "views": 3,
      "status": "active"
    }
  ],
  "departments": [
    { "name": "Emergency", "beds": 24, "occupancy": 0.86, "staff": 32 }
  ],
  "policies": [
    { "id": "p1", "title": "Scoped record access", "detail": "Providers only decrypt records listed in an active patient grant (or vault-wide grant).", "status": "enforced" }
  ],
  "recentPatients": [
    {
      "id": "clxuser0001",
      "name": "Ayesha Khan",
      "email": "patient@demo.medichain",
      "walletAddress": "0x1111111111111111111111111111111111111111",
      "records": 7,
      "insights": 3,
      "bloodGroup": "B+",
      "conditions": "Type 2 diabetes, Mild hypertension",
      "emergencyPublished": true,
      "createdAt": "2026-01-01T00:00:00.000Z"
    }
  ],
  "emergencyClaims": [
    {
      "id": "clxclaim1",
      "patientWallet": "0x1111111111111111111111111111111111111111",
      "providerName": "Dr. Hassan Raza",
      "expiresAt": "2026-08-18T13:00:00.000Z",
      "active": true,
      "durationSeconds": 3600,
      "createdAt": "2026-08-18T11:10:00.000Z"
    }
  ],
  "recentAudit": [
    {
      "id": "clxaud1",
      "eventType": "emergency",
      "meta": "duration=3600",
      "patientWallet": "0x1111111111111111111111111111111111111111",
      "actorWallet": "0x2222222222222222222222222222222222222221",
      "createdAt": "2026-08-18T11:10:00.000Z"
    }
  ]
}
```

Unpublished patients must show `bloodGroup: "—"`, `conditions: "—"`, `emergencyPublished: false`.

---

## Appendix B — Route auth classification (PR2a checklist)

| Method | Path | Auth | Today takes `Request`? | PR2a action |
| --- | --- | --- | --- | --- |
| POST | `/api/auth/register` | **public** | yes | Do **not** call `getRequestUser` |
| POST | `/api/auth/mobile/login` | **public** | yes (new) | New |
| GET | `/api/auth/mobile/me` | session-required | yes (new) | Bearer only (no cookie required, but cookie session also fine) |
| GET | `/api/emergency/token/:token` | **public** | yes | Do **not** auth-gate |
| POST | `/api/emergency/token/:token` | session-required | yes | Bearer or cookie; DB wallet must match body `providerWallet`; no body-only wallet |
| POST | `/api/emergency/claim` | session-required | yes | `getRequestUser`; non-`PATIENT`; wallet match |
| GET/PUT | `/api/emergency/critical-info` | session-required | GET **no** / PUT yes | GET gains `request` |
| GET/POST | `/api/records` | session-required | GET **no** / POST yes | GET gains `request` |
| GET/PATCH | `/api/records/:id` | session-required | yes | swap helper |
| POST | `/api/records/:id/decrypt-key` | session-required | yes | swap helper |
| POST | `/api/ipfs/upload` | session-required | yes | swap helper |
| GET | `/api/ipfs/:cid` | session-required (not access-checked) | yes | swap helper; still no `checkRecordAccess` |
| GET/POST | `/api/permissions` | session-required | GET **no** / POST yes | GET gains `request` |
| GET | `/api/audit` | session-required | yes | swap helper; still 400 if no wallet |
| GET | `/api/ai/insights` | session-required | **no** | gains `request` |
| GET | `/api/ai/insights/:id` | session-required | yes | swap helper |
| POST | `/api/ai/analyze-report` | session-required | yes | swap helper |
| POST | `/api/ai/chat` | session-required; **owner of insight** | yes | swap helper |
| POST | `/api/ai/clinical-brief` | session-required; `DOCTOR` | yes | swap helper |
| POST | `/api/ai/facility-ops` | session-required; `HOSPITAL_ADMIN` | **no** | `POST(request: Request)` |
| GET | `/api/provider/workspace` | session-required; `DOCTOR` | **no** | gains `request` |
| GET | `/api/hospital/workspace` | session-required; `HOSPITAL_ADMIN` | **no** | gains `request` |
| GET/POST | `/api/user/link-wallet` | session-required | GET **no** / POST yes | GET gains `request`; POST re-issues token if Bearer |

`app/api/auth/[...nextauth]/route.ts` is untouched.

---

## Appendix C — Swift DTOs (1:1 with Appendix A)

```swift
enum Role: String, Codable { case PATIENT, DOCTOR, HOSPITAL_ADMIN }
enum RecordType: String, Codable { case prescription, lab, imaging, discharge, other }
enum RecordStatus: String, Codable { case pending_chain, confirmed, failed }
enum AccessReason: String, Codable { case owner, granted, offline_grant, denied, no_wallet, no_contract }
enum GrantScope: String, Codable { case vault, record, emergency }
enum AuditSource: String, Codable { case db, chain }
enum FlaggedSeverity: String, Codable { case low, moderate, high, info }

struct UserProfile: Codable {
    var id: String
    var name: String
    var email: String
    var role: Role
    var walletAddress: String?
}

struct AuthSession: Codable {
    var token: String
    var expiresAt: Date
    var user: UserProfile
}

struct RegisterRequest: Encodable {
    var name, email, password, confirmPassword: String
    var role: Role
}
struct RegisterResponse: Decodable {
    var message: String
    var user: UserProfile
}

struct LinkWalletUser: Decodable { var id: String; var walletAddress: String?; var role: Role }
struct LinkWalletResponse: Decodable {
    var message: String
    var user: LinkWalletUser
    var token: String?
    var expiresAt: Date?
}

struct MedicalRecordDTO: Codable {
    var id, title: String
    var type: RecordType
    var facility: String?
    var provider: String?
    var summary: String?
    var mimeType, fileName: String
    var fileSize: Int
    var ipfsCid, ipfsCidHash, onChainRecordId, patientWallet: String
    var status: RecordStatus
    var txHash: String?
    var chainId: Int?
    var createdAt: Date
}

struct RecordDetailRecord: Codable {
    var id: String
    var userId: String                 // present on GET /api/records/:id only (not list)
    var title: String
    var type: RecordType
    var facility: String?
    var provider: String?
    var summary: String?
    var mimeType: String
    var fileName: String
    var fileSize: Int
    var ipfsCid: String
    var ipfsCidHash: String
    var onChainRecordId: String
    var patientWallet: String
    var status: RecordStatus
    var txHash: String?
    var chainId: Int?
    var createdAt: Date
}
struct RecordDetailResponse: Decodable {
    var record: RecordDetailRecord
    var access: AccessReason          // string on the wire
}

struct CreateRecordRequest: Encodable {
    var title: String                  // 1…200
    var type: RecordType               // prescription | lab | imaging | discharge | other
    var facility: String?              // max 200
    var provider: String?              // max 200
    var summary: String?               // max 2000
    var mimeType: String               // min 1
    var fileName: String               // min 1
    var fileSize: Int                  // positive
    var ipfsCid: String                // min 10
    var aesKeyRawBase64: String        // min 16; wrapped server-side, never stored plain
    var iv: String                     // min 8
    var patientWallet: String          // ^0x[a-fA-F0-9]{40}$
}
struct PatchRecordRequest: Encodable {
    var status: RecordStatus?
    var txHash: String?
    var chainId: Int?
}
struct PatchedRecordDTO: Decodable {
    var id, status: String
    var txHash: String?
    var chainId: Int?
    var ipfsCid, onChainRecordId, ipfsCidHash: String
}

struct DecryptKeyResponse: Decodable {
    var aesKeyRawBase64, ipfsCid, mimeType, fileName, iv: String
    var access: AccessReason
}

struct IPFSUploadResponse: Decodable {
    var cid, gatewayUrl, provider: String
    var pinataConfigured: Bool
}

struct PermissionGrantDTO: Decodable {
    var id, providerWallet: String
    var providerName, providerEmail: String?
    var recordId: String?
    var recordTitle: String?
    var scope: GrantScope
    var active: Bool
    var meta: String?
    var txHash: String?
    var createdAt: Date
}
struct PermissionDoctorDTO: Decodable {
    var id, name, email: String
    var walletAddress: String?
}
struct PermissionRecordDTO: Decodable {
    var id, title, type: String
    var onChainRecordId: String
}
struct PermissionsResponse: Decodable {
    var grants: [PermissionGrantDTO]
    var doctors: [PermissionDoctorDTO]
    var records: [PermissionRecordDTO]
    var contractsConfigured: Bool
}
struct PermissionActionRequest: Encodable {
    var action: String                 // grant | revoke
    var providerWallet: String
    var recordId: String
    var meta: String?
}
struct PermissionActionResponse: Decodable {
    var ok: Bool
    var action, providerWallet, recordId: String
    var hybrid: Bool
    var message: String
}

struct EmergencyTokenDTO: Codable {
    var token: String
    var active: Bool
    var patientWallet: String
}
struct CriticalInfoRecord: Codable {
    var id: String
    var userId: String
    var bloodGroup: String
    var allergies: String
    var chronicConditions: String
    var currentMedications: String
    var emergencyContact: String?
    var notes: String?
    var published: Bool
    var payloadHash: String?
    var updatedAt: Date
    var createdAt: Date
}
struct CriticalInfoHashes: Codable {
    var bloodGroupHash, allergiesHash, chronicConditionsHash, medicationsHash, payloadHash: String
}
struct CriticalInfoResponse: Decodable {
    var info: CriticalInfoRecord?
    var token: EmergencyTokenDTO?      // object, not String
    var hashes: CriticalInfoHashes?
}
struct CriticalInfoRequest: Encodable {
    var bloodGroup, allergies, chronicConditions, currentMedications: String
    var emergencyContact: String?
    var notes: String?
    var published: Bool                // always send
}

struct EmergencyTeaser: Decodable {
    var token, patientWallet, patientName: String
    var criticalPublished: Bool
}
struct EmergencyClaimRequest: Encodable {
    var token: String                  // min 8
    var providerWallet: String         // ^0x[a-fA-F0-9]{40}$; must match DB wallet
    var durationSeconds: Int           // 60…604800; picker 60 / 300 / 3600 / 86400 / 604800; default 3600
    var txHash: String?
    var chainId: Int?
}
struct EmergencyClaimDTO: Decodable {
    var id: String
    var patientWallet: String
    var providerWallet: String
    var providerUserId: String?
    var durationSeconds: Int
    var expiresAt: Date
    var txHash: String?
    var chainId: Int?
    var createdAt: Date
}
struct RevealClaim: Decodable {
    var expiresAt: Date
    var txHash: String?
    var providerWallet: String
}
struct EmergencyReveal: Decodable {
    var patientWallet: String
    var critical: CriticalSubset
    var claim: RevealClaim?
}

struct AuditFilter: Encodable {
    var eventType: String?             // all | upload | grant | revoke | emergency | view | critical_update
    var provider: String?              // lowercase substring
    var from: String?                  // YYYY-MM-DD
    var to: String?                    // YYYY-MM-DD (server appends T23:59:59)
    var q: String?                     // lowercase search across actor/provider/recordId/txHash/eventType/meta
}

struct AuditEventDTO: Decodable {
    var id: String
    var source: AuditSource
    var eventType: String
    var actorWallet: String
    var provider: String?
    var recordId: String?
    var txHash: String?
    var chainId: Int?
    var timestamp: Date                // NOT createdAt
    var explorerUrl: String?
    var meta: String?
}

struct AiInsightListItem: Decodable {
    var id: String
    var recordId: String
    var recordTitle: String
    var recordType: String
    var summary: String
    var flaggedCount: Int
    var model: String
    var createdAt: Date
}
struct AiInsightDetail: Decodable {
    var id: String
    var recordId: String
    var recordTitle: String
    var recordType: String
    var summary: String
    var flaggedCount: Int
    var model: String
    var createdAt: Date
    var flaggedValues: [FlaggedValue]
    var questionsForDoctor: [String]
    var sourceExcerpt: String?
}
struct FlaggedValue: Decodable {
    var name, value: String
    var referenceRange: String?
    var severity: FlaggedSeverity
    var explanation: String
}
struct ReportAnalysis: Decodable {
    var summary: String
    var flaggedValues: [FlaggedValue]
    var questionsForDoctor: [String]
    var model: String
    var analyzedAt: Date
}
struct AnalyzeReportRequest: Encodable {
    var text: String?                  // max 200_000; required unless imageBase64
    var title: String?                 // max 200
    var recordType: String?            // max 50
    var recordId: String?              // max 100; must be owned if set
    var imageBase64: String?           // max 8_000_000 chars; no data-URL prefix
    var imageMediaType: String?        // image/jpeg | image/png | image/gif | image/webp (v1 iOS sends jpeg/png only)
    var persist: Bool                  // server default true; iOS always sends true
}
struct AnalyzeReportResponse: Decodable {
    var analysis: ReportAnalysis
    var insightId: String?
    var aiConfigured: Bool
    var mistralConfigured: Bool?
    var claudeConfigured: Bool?
}
struct ClinicalBrief: Decodable {
    var headline, patientSnapshot: String
    var priorities, redFlags, suggestedQuestions: [String]
    var handoffNotes, model: String
    var generatedAt: Date
}
struct FacilityOpsBrief: Decodable {
    var headline, capacity: String
    var riskWatch, actionItems: [String]
    var complianceNotes, model: String
    var generatedAt: Date
}
struct ClinicalBriefResponse: Decodable { var brief: ClinicalBrief; var aiConfigured: Bool }
struct FacilityOpsResponse: Decodable { var brief: FacilityOpsBrief; var aiConfigured: Bool }

struct DoctorWorkspaceDTO: Decodable {
    var doctor: DoctorInfo
    var patients: [ProviderPatientDTO]
    var stats: DoctorStats
    var recentActivity: [WorkspaceActivity]
}
struct DoctorInfo: Decodable {
    var id: String
    var name: String?
    var email: String?
    var walletAddress: String?
    var specialty: String
}
struct DoctorStats: Decodable {
    var sharedPatients, activeGrants, emergencyClaims, recordsAccessible, pendingReviews: Int
}
struct ProviderPatientDTO: Decodable {
    var id, name, email: String
    var walletAddress: String?
    var grants: [ProviderGrantDTO]
    var records: [ProviderRecordDTO]
    var insights: [ProviderInsightDTO]
    var criticalInfo: CriticalSubset?
    var emergencyClaim: ProviderEmergencyClaim?
    var lastActivityAt: Date?
}
struct ProviderGrantDTO: Decodable {
    var recordId: String?
    var meta: String?
    var createdAt: Date
    var active: Bool
    var scope: GrantScope
}
struct ProviderRecordDTO: Decodable {
    var id, title, type: String
    var facility: String?
    var summary: String?
    var createdAt: Date
    var status: String
}
struct ProviderInsightDTO: Decodable {
    var id, recordTitle, summary, model: String
    var flaggedCount: Int
    var createdAt: Date
}
struct ProviderEmergencyClaim: Decodable {
    var id: String
    var expiresAt: Date
    var durationSeconds: Int
    var active: Bool
}
struct WorkspaceActivity: Decodable {
    var id, title, type: String
    var meta: String?
    var createdAt: Date
}

struct HospitalWorkspaceDTO: Decodable {
    var facility: HospitalFacility
    var stats: HospitalStats
    var providers: [HospitalProvider]
    var departments: [HospitalDepartment]
    var policies: [HospitalPolicy]
    var recentPatients: [HospitalPatient]
    var emergencyClaims: [HospitalEmergencyClaim]
    var recentAudit: [HospitalAuditRow]
}
struct HospitalFacility: Decodable {
    var name, code, region, network: String
    var adminName: String?
    var adminEmail: String?
    var beds: Int
}
struct HospitalStats: Decodable {
    var patients, providers, records, activeGrants, emergencyClaims, aiInsights, avgOccupancy: Int
}
struct HospitalProvider: Decodable {
    var id, name, email, specialty, status: String
    var walletAddress: String?
    var activeGrants, views: Int
}
struct HospitalDepartment: Decodable {
    var name: String
    var beds: Int
    var occupancy: Double
    var staff: Int
}
struct HospitalPolicy: Decodable { var id, title, detail, status: String }
struct HospitalPatient: Decodable {
    var id, name, email, bloodGroup, conditions: String
    var walletAddress: String?
    var records, insights: Int
    var emergencyPublished: Bool
    var createdAt: Date
}
struct HospitalEmergencyClaim: Decodable {
    var id, patientWallet, providerName: String
    var expiresAt, createdAt: Date
    var active: Bool
    var durationSeconds: Int
}
struct HospitalAuditRow: Decodable {
    var id, eventType, patientWallet, actorWallet: String
    var meta: String?
    var createdAt: Date
}

struct CriticalSubset: Codable {
    var bloodGroup, allergies, chronicConditions, currentMedications: String
    var emergencyContact: String?
    var notes: String?
}
```

---

## PR Plan

Each PR is independently reviewable. **One critical path:**

```
PR1 → PR2a → PR2b → PR2c → PR3 → PR4 → PR5 → PR6 → PR7 → PR9
                              ↘ PR8 (hospital) ↗
```

PR2c is a **hard dependency** of PR3–PR8. PR8 (hospital) may start after PR2b+PR2c and run parallel to PR3–PR7. PR5 adds `Features/Doctor/Scan` only; PR7 adds `Features/Doctor/Workspace` and must not rewrite Scan.

### PR1 — Xcode project, design system, navigation shell, domain models

- **Title:** `ios: bootstrap MediChainAI project, design tokens, and role shells`
- **Files:** `ios/MediChainAI/**` (project, tokens, `MC*` components, Preview gallery, `RootView` placeholder tabs, `Domain/*`, `AppConfig` + xcconfig keys named in §1, iPhone-only Info.plist **without** camera/photo TCC keys)
- **Depends on:** none
- **Description:** Runnable Simulator app. Welcome skeleton, light/dark, three role shells with empty screens. No network.

### PR2a — Backend: `getRequestUser`, mobile login/me, route migration, tests

- **Title:** `api: NextAuth-compatible mobile Bearer, identity-only getRequestUser`
- **Files:** `lib/auth-request.ts`, `lib/auth-mobile-token.ts`, `app/api/auth/mobile/login/route.ts`, `app/api/auth/mobile/me/route.ts`, every session-required handler in Appendix B (add `request: Request` where missing), `lib/provider/access.ts` (unpublished hospital PHI blank), tests including **register → login → link-wallet → GET /api/records with the same Bearer**
- **Depends on:** none (can land before or with PR1)
- **Description:** `encode`/`decode` from `next-auth/jwt` + `NEXTAUTH_SECRET`. JWT is identity-only. Re-issue token on `me` and Bearer `link-wallet`. Do **not** auth-gate register or `GET /api/emergency/token/:token`. `MOBILE_BEARER_AUTH` flag. No iOS code required to merge.

### PR2b — iOS protocol, Next/Mongo clients, Keychain, auth/wallet/welcome UI

- **Title:** `ios: MediChainAPI, Next/Mongo clients, Keychain session, welcome + auth + wallet`
- **Files:** `Data/API/{MediChainAPI,EnvelopeDecoding,HTTPClient,NextAPIClient,MongoAPIClient,APIError}`, `Data/DTOs/*` (Appendix C), `Data/Session/*`, `Features/Welcome/*`, `Features/Auth/*`, `Features/Wallet/*`
- **Depends on:** PR1, PR2a (to actually login against Next)
- **Description:** Protocol + unwrap convention + `X-MediChain-Client`. Next adapter implements all methods (fixture not required yet; methods can throw `notImplemented` only if unused by auth screens — prefer completing HTTP mappings here because they are mechanical). Register 3-step, login, Keychain, wallet paste/generate (lowercase hex), `linkWallet` token refresh. Full native marketing. DEBUG backend switch. Mongo stub throws `notConfigured`.

### PR2c — FixtureAPIClient + DEMO_ACCOUNTS graph

- **Title:** `ios: actor FixtureAPIClient with DEMO_ACCOUNTS access graph`
- **Files:** `Data/API/FixtureAPIClient.swift`, `Resources/Fixtures/demo-accounts.json`, `workspaces.json`, `keys.json`, fixture tests for grant/revoke/`onChainRecordId` match
- **Depends on:** PR2b
- **Description:** `actor FixtureAPIClient`. Port `checkRecordAccess` / `checkOfflineGrant` including on-chain id. Seven accounts, Ayesha records/insights/audit/ER, Hassan/Fatima grants, City/Riverside workspaces. `decryptKey` uses `keys.json`, never `RECORD_KEK`. Hard dependency of PR3–PR8.

### PR3 — Patient records, CryptoKit, upload/decrypt/viewer, SwiftData + offline

- **Title:** `ios: AES-GCM vault, upload/decrypt, metadata cache, offline banner`
- **Files:** `Data/Crypto/*`, `Features/Patient/Records/*`, `Features/Patient/Home/*`, `Data/Cache/MetadataStore.swift`, `OfflineBanner`, `Resources/Fixtures/envelopes/lipid.*`, `scripts/export-aes-fixture.ts` (optional), `CryptoTests`, Photo Library usage string
- **Depends on:** PR2c
- **Description:** Frozen triple test. Hybrid upload with `chainId`. 20 MB plaintext / 30 MB envelope caps. SecureViewer. Overview live cards + audit 400 handling. SwiftData models + TTLs from §12. `NWPathMonitor`.

### PR4 — Permissions and audit

- **Title:** `ios: grant/revoke permissions and filtered audit log`
- **Files:** `Features/Patient/Permissions/*`, `Features/Patient/Audit/*`, fixture Fatima/HbA1c lifecycle test
- **Depends on:** PR2c, PR3 (scoped grants need record IDs)
- **Description:** Permissions list + grant/revoke. Audit filters; `timestamp` field. Home activity “See all.”

### PR5 — Emergency card, QR, doctor scan/claim

- **Title:** `ios: emergency critical card, QR, doctor claim`
- **Files:** `Features/Patient/Emergency/*`, `Features/Doctor/Scan/*` only, Core Image QR, AVFoundation, Camera usage string, deep-link parser
- **Depends on:** PR2c (tokens); can proceed in parallel with PR4 after PR2c
- **Description:** Critical-info form with explicit `published`. QR uses `AppConfig.publicOrigin` + `token.token`. Duration picker 60 / 300 / 3600 / 86400 / 604800. Reveal requires Bearer. Assert ER-only access cannot `decryptKey`. **No hospital claim UI.**

### PR6 — AI insights, analyze, streaming chat

- **Title:** `ios: insights, analyze-report (text/jpeg/png), SSE chat`
- **Files:** `Features/Patient/Insights/*`, SSE parser (`text`/`done`/`error`), disclaimer usage
- **Depends on:** PR3
- **Description:** List/detail. Analyze UTF-8 text + jpeg/png; PDF banner. Chat patient-owned; `question` ≥ 3. Surface SSE errors.

### PR7 — Doctor workspace

- **Title:** `ios: doctor shared-patient workspace and clinical brief`
- **Files:** `Features/Doctor/Workspace/**` (overview, patients, dossier, activity). **Does not modify** `Features/Doctor/Scan`.
- **Depends on:** PR3, PR5, PR6
- **Description:** Full `DoctorWorkspaceDTO`. Hassan/Fatima stories. Clinical brief. Reuse SecureViewer. No chat.

### PR8 — Hospital workspace (own PR)

- **Title:** `ios: hospital ops workspace and facility-ops brief`
- **Files:** `Features/Hospital/**`
- **Depends on:** PR2b, PR2c (not on PR3 decrypt)
- **Description:** Capacity, staff (`views`/`status`), network patients with `emergencyPublished` guard, policies, AI ops. Zero `decryptKey` call sites. No claim UI.

### PR9 — Polish, accessibility, TestFlight

- **Title:** `ios: a11y, empty/error pass, TestFlight demo QA`
- **Files:** Welcome polish, Dynamic Type / Reduce Motion audit, Settings (appearance, DEBUG backend switch, fixture reset, sign out), `ios/MediChainAI/README.md`
- **Depends on:** PR7, PR8
- **Description:** SE + Pro Max walkthrough of `DEMO_ACCOUNTS.md`. Confirm hospital has no decrypt/claim. Confirm Try demo works without Node.

---

*End of design document.*
