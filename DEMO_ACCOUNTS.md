# MediChain AI — Demo accounts & sample data

Seed (or reset) everything:

```bash
cd medichain-ai
npm run db:seed
npm run dev
```

**Password for every account:** `Demo1234`

---

## Accounts

### Patients (clients)

| Name | Email | What’s seeded |
| --- | --- | --- |
| **Ayesha Khan** | `patient@demo.medichain` | **Primary demo** — 7 encrypted records, 3 AI insights, full audit timeline, emergency card + QR |
| Bilal Ahmed | `patient2@demo.medichain` | 2 records, 1 AI insight, emergency card |
| Sara Malik | `client@demo.medichain` | 2 records, 1 AI insight, emergency card |

### Doctors

| Name | Email | Workspace data |
| --- | --- | --- |
| Dr. Hassan Raza | `doctor@demo.medichain` | **Primary doctor demo** — Ayesha vault-wide + Bilal CBC + **active ER claim** on Ayesha; AI visit prep |
| Dr. Fatima Noor | `doctor2@demo.medichain` | Sara thyroid grant; Ayesha HbA1c was revoked (shows access lifecycle) |

Login → **Shared patients**, open Ayesha → **AI visit prep** (Mistral clinical brief).

### Hospital admins

| Name | Email | Workspace data |
| --- | --- | --- |
| City Hospital Admin | `hospital@demo.medichain` | City General Hospital — departments, staff load, network patients, policies, **AI ops brief** |
| Riverside Clinic Admin | `hospital2@demo.medichain` | Riverside Clinic variant (smaller dept set) |

Login → Overview capacity bars → **Providers** / **Network patients** / **Access policies** → **AI ops**.

All users have a **pre-linked wallet** so the dashboard opens without MetaMask.

---

## What was created for Ayesha (main walkthrough)

### My Records (encrypted on local “IPFS”)

You can open each one → **Decrypt & view** (real AES-GCM decrypt in the browser):

| Record | Type | Facility |
| --- | --- | --- |
| Lipid panel — Mar 2026 | lab | City Diagnostics |
| Comprehensive metabolic panel | lab | City Diagnostics |
| HbA1c — Feb 2026 | lab | Metro Labs |
| Metformin 500mg — refill | prescription | Harbor Family Clinic |
| Lisinopril 10mg | prescription | Harbor Family Clinic |
| Chest X-ray (PA/LAT) | imaging | Riverside Imaging |
| Observation discharge summary | discharge | Riverside General |

### AI Insights (pre-computed)

- Lipid panel analysis (LDL / triglycerides flagged)
- HbA1c analysis
- CMP / glucose analysis  

Open **AI Insights** in the sidebar, pick an insight, try the **follow-up chat**.

### Audit Log story (read top → bottom = reverse time)

1. Published emergency critical info  
2. Uploads (discharge, X-ray, HbA1c, Rx, lipids, CMP)  
3. **Grant** → Dr Fatima (HbA1c)  
4. **View** → Fatima  
5. **Grant** → Dr Hassan (all records)  
6. **View** → Hassan on lipids  
7. **Revoke** → Fatima  
8. **Emergency** → Hassan claimed ER access  

Filter by `grant`, `upload`, `emergency` to see the product story.

### Emergency

- Dashboard → **Emergency Access** (form pre-filled)  
- Public ER page:  
  **http://localhost:3000/emergency/demo-emergency-token-ayesha**  
- Seed includes an **active emergency claim** for Dr Hassan (so after connect/claim logic, critical info can be shown)

Other tokens:

- `demo-emergency-token-bilal`  
- `demo-emergency-token-sara`  

---

## How the product works (map seed → features)

| Feature | What you’ll see in the demo |
| --- | --- |
| **Auth** | Login with email/password; JWT session; role-based dashboard |
| **Wallet** | Already linked on seed users; RainbowKit still available for real wallets |
| **Records** | Metadata in Postgres; **ciphertext** in `.data/ipfs/`; AES key wrapped with `RECORD_KEK` |
| **Decrypt** | Owner calls `/api/records/:id/decrypt-key` → fetches CID → decrypts client-side |
| **AI** | Saved insights on AI Insights page; can also run new analysis on a record |
| **Audit** | Off-chain event log mirroring “upload / grant / revoke / view / emergency” |
| **Emergency** | Critical subset only (blood group, allergies, meds…) + QR token URL |

```
[You upload / seed]
      │
      ├─► Browser encrypts file (AES-GCM)     ← real path in app
      │         │
      │         ▼
      │   IPFS / local pin (ciphertext only)
      │         │
      │         ▼
      │   Postgres: CID + wrapped key + metadata
      │         │
      │         ▼
      │   Optional: on-chain PatientRecords.addRecord(CID hash)
      │
      ├─► AccessControl grant/revoke (on-chain when contracts deployed)
      ├─► AuditLog + Postgres audit mirror
      ├─► Mistral AI summarize (or demo-seed insights)
      └─► Emergency critical card + QR + time-boxed claim
```

---

## Suggested 10-minute tour

1. `npm run db:seed && npm run dev`  
2. Login **`patient@demo.medichain` / `Demo1234`**  
3. **Overview** — summary cards / chart (mock health trends)  
4. **My Records** — open lipid panel → Decrypt & view  
5. **AI Insights** — open lipid insight → ask “What does high LDL mean?”  
6. **Audit Log** — filter `grant` and `emergency`  
7. **Emergency Access** — preview QR  
8. Sign out → **`doctor@demo.medichain` / `Demo1234`** → doctor shell  
9. Open emergency URL as a second browser if testing ER flow  

---

## Reset demo data

```bash
npm run db:seed
```

Re-runs safely: refreshes passwords/wallets and **replaces** demo records, insights, and audits for demo emails.
