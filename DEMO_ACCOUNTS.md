# MediChain AI — Demo accounts & sample data

Seed (or reset) everything:

```bash
npm run db:seed
npm run dev
```

**Password for every account:** `Demo1234`

The seed includes **22 patients**, **10 doctors**, and **4 hospital networks** with Indian Hindu, Muslim, Sikh, and Christian names — plus encrypted records, AI insights, grants, emergency cards, and audit history.

---

## Primary walkthrough accounts

| Role | Name | Email | Notes |
| --- | --- | --- | --- |
| **Patient** | Ayesha Khan | `patient@demo.medichain` | Full vault, AI insights, ER QR `demo-emergency-token-ayesha` |
| Patient | Bilal Ahmed | `patient2@demo.medichain` | Athlete / asthma story |
| Patient | Sara Malik | `client@demo.medichain` | Migraine / thyroid |
| **Doctor** | Dr. Hassan Raza | `doctor@demo.medichain` | Vault-wide on Ayesha + active ER claim |
| Doctor | Dr. Fatima Noor | `doctor2@demo.medichain` | Endocrinology; revoke story on Ayesha HbA1c |
| **Hospital** | Apollo Spectra Mumbai | `hospital@demo.medichain` | Large network ops dashboard |

---

## More patients (login with same password)

| Name | Email | City / profile |
| --- | --- | --- |
| Priya Sharma | `priya.sharma@demo.medichain` | Jaipur · hypothyroidism |
| Rahul Verma | `rahul.verma@demo.medichain` | Kanpur · lipids |
| Fatima Begum | `fatima.begum@demo.medichain` | Kolkata · anemia |
| Arjun Patel | `arjun.patel@demo.medichain` | Ahmedabad · gout |
| Ananya Iyer | `ananya.iyer@demo.medichain` | Chennai · PCOS |
| Mohammed Irfan | `mohammed.irfan@demo.medichain` | Bengaluru · CKD |
| Gurpreet Singh | `gurpreet.singh@demo.medichain` | Chandigarh · ortho |
| Lakshmi Narayan | `lakshmi.narayan@demo.medichain` | Thiruvananthapuram · CAD |
| Zoya Qureshi | `zoya.qureshi@demo.medichain` | Mumbai · anxiety |
| Vikram Reddy | `vikram.reddy@demo.medichain` | Hyderabad · Type 1 DM |
| Kavitha Nair | `kavitha.nair@demo.medichain` | Kochi · asthma |
| Imran Siddiqui | `imran.siddiqui@demo.medichain` | Aligarh · NAFLD |
| Sneha Deshmukh | `sneha.deshmukh@demo.medichain` | Pune · antenatal 28w |
| Joseph Thomas | `joseph.thomas@demo.medichain` | Kochi · hypertension |
| Deepika Banerjee | `deepika.banerjee@demo.medichain` | Kolkata · RA |
| Harshad Mehta | `harshad.mehta@demo.medichain` | Surat · OSA / CPAP |
| Nusrat Jahan | `nusrat.jahan@demo.medichain` | Patna · prediabetes |
| Aditya Kapoor | `aditya.kapoor@demo.medichain` | Noida · GERD |
| Meenakshi Krishnan | `meenakshi.krishnan@demo.medichain` | Coimbatore · cataract f/u |

---

## More doctors

| Name | Email | Specialty |
| --- | --- | --- |
| Dr. Anika Patel | `anika.patel@demo.medichain` | Family Medicine |
| Dr. Rajesh Khanna | `rajesh.khanna@demo.medichain` | Cardiology |
| Dr. Sana Qadri | `sana.qadri@demo.medichain` | Obstetrics & Gynaecology |
| Dr. Harpreet Gill | `harpreet.gill@demo.medichain` | Orthopaedics |
| Dr. Divya Menon | `divya.menon@demo.medichain` | Pulmonology |
| Dr. Kabir Ansari | `kabir.ansari@demo.medichain` | Nephrology |
| Dr. Shreya Chatterjee | `shreya.chatterjee@demo.medichain` | Rheumatology |
| Dr. Mathew Abraham | `mathew.abraham@demo.medichain` | Ophthalmology |

---

## Hospital networks

| Admin | Email | Facility |
| --- | --- | --- |
| Apollo Spectra Mumbai | `hospital@demo.medichain` | Apollo Spectra Hospital, Mumbai |
| Fortis Gurugram | `hospital2@demo.medichain` | Fortis Memorial Research Institute |
| Manipal Bengaluru | `hospital3@demo.medichain` | Manipal Hospital, Bengaluru |
| CMC Vellore | `hospital4@demo.medichain` | Christian Medical College, Vellore |

---

## Suggested demos

1. **Patient vault** — login as Ayesha → My Records → Decrypt lipid panel → AI Insights  
2. **Permissions** — grant/revoke a doctor from the Permissions page  
3. **Doctor network** — login as Hassan → shared patients (Ayesha + Bilal + more via grants)  
4. **Antenatal** — `sneha.deshmukh@` + doctor `sana.qadri@`  
5. **Hospital ops** — `hospital@` → capacity, providers, network patients, AI ops  
6. **Emergency** — `/emergency/demo-emergency-token-ayesha` (provider must be logged in)

All seeded users have a **pre-linked wallet** so dashboards open without MetaMask for UI demos.
