# MediChain AI — iOS

Native iPhone SwiftUI client (`iOS 17+`) for the MediChain AI vault. Files are AES-256-GCM encrypted on device; ciphertext is pinned to IPFS; metadata and permissions live in the backend (or the bundled fixture graph).

## Open in Xcode

From the monorepo root:

```bash
cd ios/MediChainAI
xcodegen generate
open MediChainAI.xcodeproj
```

XcodeGen is required so `project.yml` (sources, xcconfig, schemes) stays the source of truth. Do not hand-edit `project.pbxproj`.

Select the **MediChainAI** scheme and a Simulator destination:

```
iPhone 16, OS=18.5
```

CLI equivalent (also used by CI / PR verification):

```bash
cd ios/MediChainAI
xcodegen generate
xcodebuild -scheme MediChainAI -destination 'platform=iOS Simulator,name=iPhone 16,OS=18.5' test
```

Physical-device dogfood cannot use Simulator `localhost`. Point `MEDICHAIN_API_BASE_URL` at the Mac LAN IP (`http://192.168.x.x:3000`) or a staging HTTPS origin. LAN HTTP is allowed only in **Debug** because `Info-Debug.plist` sets `NSAllowsLocalNetworking`.

## Try demo (no Node)

**Try demo** on Welcome is public. It switches the adapter to **fixture** and signs in a bundled account. Reviewers do not need `npm run dev`.

Password for every demo account: **`Demo1234`**

| Role | Email | What you see |
| --- | --- | --- |
| Patient | `patient@demo.medichain` | Ayesha Khan — 7 encrypted records, insights, audit, emergency QR |
| Doctor | `doctor@demo.medichain` | Dr. Hassan Raza — Ayesha vault + Bilal CBC + active ER claim |
| Hospital admin | `hospital@demo.medichain` | City General — capacity, providers, network, policies, AI ops |

Hospital admin **cannot decrypt records** and **has no emergency claim UI**. Deep links for `HOSPITAL_ADMIN` show the public teaser only.

Sign in with those emails also works on the Sign in screen when the backend is **fixture**.

## Fixture vs Next vs Mongo

| Backend | When | Network |
| --- | --- | --- |
| `fixture` | DEBUG default and **Try demo** | Bundled JSON + frozen AES triple. Works offline of Node. |
| `next` | Release default / “Use my account” | `URLSession` to `MEDICHAIN_API_BASE_URL` with Bearer JWT + `X-MediChain-Client` |
| `mongo` | Stub | Throws `notConfigured` until a Mongo origin is wired |

DEBUG Settings and the Welcome/auth screens expose a backend picker. **Reset fixture graph** restores the Ayesha / Hassan / City Hospital seed (in-session uploads and grants are discarded). Sign out wipes Keychain, decrypt scratch, and SwiftData rows for that user.

## `MEDICHAIN_*` xcconfig keys

Defined in `MediChainAI/App/Config/Debug.xcconfig` and `Release.xcconfig`, copied into Info.plist, mapped by `AppConfig`.

| Key | Debug | Release | Purpose |
| --- | --- | --- | --- |
| `MEDICHAIN_API_BASE_URL` | `http://127.0.0.1:3000` | `https://medichain.ai` | Next/Mongo origin |
| `MEDICHAIN_PUBLIC_ORIGIN` | `http://127.0.0.1:3000` | `https://medichain.ai` | Emergency QR `{origin}/emergency/{token}` |
| `MEDICHAIN_ALLOW_LOCALHOST` | `YES` | `NO` | Client-side HTTP gate (see below) |
| `MEDICHAIN_API_BACKEND` | `fixture` | `next` | Default adapter |

ATS is **plist**, not the xcconfig key: Debug `Info-Debug.plist` sets `NSAllowsLocalNetworking` plus exception domains for `localhost` / `127.0.0.1`. Release `Info.plist` has no ATS exceptions (HTTPS only). `MEDICHAIN_ALLOW_LOCALHOST` is the **client** switch: `HTTPClient` rejects `http://` unless the flag is `YES`. Flipping the key to `NO` in Debug blocks cleartext even though the Debug ATS exceptions remain.

Release forbids cleartext. Fixture QR display origin is `https://demo.medichain.local`. Hybrid `chainId` is Polygon Amoy `80002`.

## Accessibility & states

- Dynamic Type through **extra-extra-extra-large** (capped at `.xxxLarge`).
- Reduce Motion skips mesh orbit, landing count-up, chain ticker, hero ACTIVE pulse, and route snappy animation.
- VoiceOver labels on decrypt, emergency QR, AI disclaimer, Try demo, sign out.
- Empty / error / loading pass with `MCSkeleton`, empty illustrations, and codes `MC-401`, `MC-403-ACCESS`, `MC-IPFS` (plus `MC-SSE` on chat).

Prototype honesty (Settings footer + Welcome): files are encrypted on the iPhone before upload. The service stores ciphertext and a wrapped key. Only you and people you grant can unlock.

## Layout

```
ios/MediChainAI/
├── project.yml
├── MediChainAI.xcodeproj      # generated
├── MediChainAI/               # app target
└── MediChainAITests/
```
