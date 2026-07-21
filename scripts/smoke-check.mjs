/**
 * Full MediChain smoke check — run: node scripts/smoke-check.mjs
 */
const BASE = process.env.BASE_URL || "http://localhost:3000";

async function login(email) {
  const jar = new Map();
  const store = (h) => {
    for (const c of h.getSetCookie?.() || []) {
      const p = c.split(";")[0];
      const i = p.indexOf("=");
      if (i > 0) jar.set(p.slice(0, i), p.slice(i + 1));
    }
  };
  const cookie = () => [...jar].map(([k, v]) => `${k}=${v}`).join("; ");
  let r = await fetch(`${BASE}/api/auth/csrf`);
  store(r.headers);
  const { csrfToken } = await r.json();
  r = await fetch(`${BASE}/api/auth/callback/credentials`, {
    method: "POST",
    headers: {
      "Content-Type": "application/x-www-form-urlencoded",
      Cookie: cookie(),
    },
    body: new URLSearchParams({
      csrfToken,
      email,
      password: "Demo1234",
      json: "true",
      callbackUrl: `${BASE}/dashboard`,
    }),
    redirect: "manual",
  });
  store(r.headers);
  return cookie;
}

async function check(name, fn) {
  try {
    const out = await fn();
    const s =
      typeof out === "object" ? JSON.stringify(out).slice(0, 220) : String(out);
    console.log(`OK   ${name.padEnd(22)} ${s}`);
    return true;
  } catch (e) {
    console.log(`FAIL ${name.padEnd(22)} ${e.message}`);
    return false;
  }
}

let failed = 0;

async function main() {
  console.log(`\nMediChain smoke @ ${BASE}\n`);

  if (!(await check("home", async () => (await fetch(`${BASE}/`)).status)))
    failed++;
  if (
    !(await check(
      "login-page",
      async () => (await fetch(`${BASE}/login`)).status
    ))
  )
    failed++;

  let cookie = await login("patient@demo.medichain");

  if (
    !(await check("session-patient", async () => {
      const s = await (
        await fetch(`${BASE}/api/auth/session`, {
          headers: { Cookie: cookie() },
        })
      ).json();
      return {
        email: s?.user?.email,
        role: s?.user?.role,
        wallet: !!s?.user?.walletAddress,
      };
    }))
  )
    failed++;

  if (
    !(await check("records", async () => {
      const j = await (
        await fetch(`${BASE}/api/records`, { headers: { Cookie: cookie() } })
      ).json();
      return { n: j.records?.length, err: j.error };
    }))
  )
    failed++;

  if (
    !(await check("insights", async () => {
      const j = await (
        await fetch(`${BASE}/api/ai/insights`, {
          headers: { Cookie: cookie() },
        })
      ).json();
      return { n: j.insights?.length, err: j.error };
    }))
  )
    failed++;

  if (
    !(await check("analyze-mistral", async () => {
      const r = await fetch(`${BASE}/api/ai/analyze-report`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Cookie: cookie(),
        },
        body: JSON.stringify({
          text: "Glucose 110 mg/dL LDL 140",
          title: "smoke lab",
          recordType: "lab",
          persist: false,
        }),
      });
      const j = await r.json();
      return {
        status: r.status,
        model: j.analysis?.model,
        ai: j.aiConfigured,
        err: j.error,
      };
    }))
  )
    failed++;

  if (
    !(await check("ipfs-pinata", async () => {
      const form = new FormData();
      form.append(
        "file",
        new Blob(
          [
            JSON.stringify({
              v: 1,
              ciphertext: "YQ==",
              iv: "Yg==",
              mimeType: "text/plain",
            }),
          ],
          { type: "application/json" }
        ),
        "t.enc.json"
      );
      form.append("fileName", "t.enc.json");
      const r = await fetch(`${BASE}/api/ipfs/upload`, {
        method: "POST",
        headers: { Cookie: cookie() },
        body: form,
      });
      const j = await r.json();
      return {
        status: r.status,
        provider: j.provider,
        pinata: j.pinataConfigured,
        cid: j.cid?.slice(0, 22),
        err: j.error,
      };
    }))
  )
    failed++;

  if (
    !(await check(
      "dashboard-patient",
      async () =>
        (
          await fetch(`${BASE}/dashboard`, {
            headers: { Cookie: cookie() },
            redirect: "manual",
          })
        ).status
    ))
  )
    failed++;

  cookie = await login("doctor@demo.medichain");
  if (
    !(await check("doctor-workspace", async () => {
      const r = await fetch(`${BASE}/api/provider/workspace`, {
        headers: { Cookie: cookie() },
      });
      const j = await r.json();
      return {
        status: r.status,
        patients: j.patients?.length,
        stats: j.stats,
        err: j.error,
      };
    }))
  )
    failed++;

  if (
    !(await check(
      "doctor-page",
      async () =>
        (
          await fetch(`${BASE}/dashboard/doctor`, {
            headers: { Cookie: cookie() },
            redirect: "manual",
          })
        ).status
    ))
  )
    failed++;

  cookie = await login("hospital@demo.medichain");
  if (
    !(await check("hospital-workspace", async () => {
      const r = await fetch(`${BASE}/api/hospital/workspace`, {
        headers: { Cookie: cookie() },
      });
      const j = await r.json();
      return { status: r.status, facility: j.facility?.name, err: j.error };
    }))
  )
    failed++;

  if (
    !(await check(
      "hospital-page",
      async () =>
        (
          await fetch(`${BASE}/dashboard/hospital`, {
            headers: { Cookie: cookie() },
            redirect: "manual",
          })
        ).status
    ))
  )
    failed++;

  if (
    !(await check("emergency-token", async () => {
      const r = await fetch(
        `${BASE}/emergency/demo-emergency-token-ayesha`
      );
      if (r.status >= 500) throw new Error(`HTTP ${r.status}`);
      return r.status;
    }))
  )
    failed++;

  if (
    !(await check("emergency-api", async () => {
      const r = await fetch(
        `${BASE}/api/emergency/token/demo-emergency-token-ayesha`
      );
      const j = await r.json();
      if (!r.ok) throw new Error(j.error || `HTTP ${r.status}`);
      return {
        status: r.status,
        patient: j.patientName,
        published: j.criticalPublished,
      };
    }))
  )
    failed++;

  console.log(
    failed === 0
      ? "\n✅ All checks passed\n"
      : `\n❌ ${failed} check(s) failed\n`
  );
  process.exit(failed === 0 ? 0 : 1);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
