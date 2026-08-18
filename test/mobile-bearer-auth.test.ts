/**
 * Identity-only mobile Bearer: register → login → link-wallet → GET /api/records
 * with the same Authorization header. Wallet/role come from Prisma, not JWT claims.
 */
import "./setup-env";
import assert from "node:assert/strict";
import { afterEach, before, describe, test } from "node:test";
import { decode } from "next-auth/jwt";

import { prisma } from "../lib/prisma";
import { issueMobileToken } from "../lib/auth-mobile-token";
import {
  getRequestUser,
  isMobileBearerEnabled,
} from "../lib/auth-request";
import { POST as registerPost } from "../app/api/auth/register/route";
import { POST as mobileLoginPost } from "../app/api/auth/mobile/login/route";
import { GET as mobileMeGet } from "../app/api/auth/mobile/me/route";
import { POST as linkWalletPost } from "../app/api/user/link-wallet/route";
import { GET as recordsGet } from "../app/api/records/route";
import {
  GET as emergencyTokenGet,
  POST as emergencyTokenPost,
} from "../app/api/emergency/token/[token]/route";
import { POST as emergencyClaimPost } from "../app/api/emergency/claim/route";

type Role = "PATIENT" | "DOCTOR" | "HOSPITAL_ADMIN";

type UserRow = {
  id: string;
  name: string;
  email: string;
  passwordHash: string;
  role: Role;
  walletAddress: string | null;
};

type Store = {
  users: UserRow[];
  records: { userId: string }[];
  emergencyTokens: {
    token: string;
    active: boolean;
    userId: string;
    patientWallet: string;
    user: { name: string; id: string };
  }[];
  criticalInfo: { userId: string; published: boolean }[];
};

const store: Store = {
  users: [],
  records: [],
  emergencyTokens: [],
  criticalInfo: [],
};

function pick<T extends object>(row: T, select?: Record<string, boolean>) {
  if (!select) return { ...row };
  const out: Record<string, unknown> = {};
  for (const [key, on] of Object.entries(select)) {
    if (on) out[key] = (row as Record<string, unknown>)[key];
  }
  return out;
}

function installPrismaMock() {
  const userDelegate = prisma.user as unknown as {
    findUnique: (args: {
      where: { id?: string; email?: string };
      select?: Record<string, boolean>;
    }) => Promise<unknown>;
    findFirst: (args: {
      where: {
        walletAddress?: { equals: string; mode?: string };
        NOT?: { id: string };
      };
    }) => Promise<unknown>;
    create: (args: {
      data: Omit<UserRow, "id" | "walletAddress"> & { walletAddress?: string | null };
      select?: Record<string, boolean>;
    }) => Promise<unknown>;
    update: (args: {
      where: { id: string };
      data: Partial<UserRow>;
      select?: Record<string, boolean>;
    }) => Promise<unknown>;
  };

  userDelegate.findUnique = async ({ where, select }) => {
    const row = where.email
      ? store.users.find((u) => u.email === where.email)
      : store.users.find((u) => u.id === where.id);
    return row ? pick(row, select) : null;
  };

  userDelegate.findFirst = async ({ where }) => {
    const wanted = where.walletAddress?.equals?.toLowerCase();
    const row = store.users.find((u) => {
      if (wanted && u.walletAddress?.toLowerCase() !== wanted) return false;
      if (where.NOT?.id && u.id === where.NOT.id) return false;
      return true;
    });
    return row ?? null;
  };

  userDelegate.create = async ({ data, select }) => {
    const row: UserRow = {
      id: `user_${store.users.length + 1}`,
      name: data.name,
      email: data.email,
      passwordHash: data.passwordHash,
      role: data.role,
      walletAddress: data.walletAddress ?? null,
    };
    store.users.push(row);
    return pick(row, select);
  };

  userDelegate.update = async ({ where, data, select }) => {
    const row = store.users.find((u) => u.id === where.id);
    if (!row) throw new Error("User not found");
    Object.assign(row, data);
    return pick(row, select);
  };

  const recordDelegate = prisma.medicalRecord as unknown as {
    findMany: (args: { where: { userId: string } }) => Promise<unknown[]>;
  };
  recordDelegate.findMany = async ({ where }) =>
    store.records.filter((r) => r.userId === where.userId);

  const tokenDelegate = prisma.emergencyAccessToken as unknown as {
    findUnique: (args: { where: { token?: string; userId?: string } }) => Promise<unknown>;
  };
  tokenDelegate.findUnique = async ({ where }) => {
    if (where.token) {
      return store.emergencyTokens.find((t) => t.token === where.token) ?? null;
    }
    if (where.userId) {
      return store.emergencyTokens.find((t) => t.userId === where.userId) ?? null;
    }
    return null;
  };

  const infoDelegate = prisma.emergencyCriticalInfo as unknown as {
    findUnique: (args: { where: { userId: string } }) => Promise<unknown>;
  };
  infoDelegate.findUnique = async ({ where }) =>
    store.criticalInfo.find((i) => i.userId === where.userId) ?? null;
}

function jsonRequest(
  url: string,
  init: {
    method?: string;
    body?: unknown;
    token?: string;
    headers?: Record<string, string>;
  } = {}
) {
  const headers = new Headers(init.headers);
  if (init.body !== undefined) {
    headers.set("content-type", "application/json");
  }
  if (init.token) {
    headers.set("authorization", `Bearer ${init.token}`);
  }
  return new Request(url, {
    method: init.method ?? (init.body !== undefined ? "POST" : "GET"),
    headers,
    body: init.body !== undefined ? JSON.stringify(init.body) : undefined,
  });
}

describe("mobile Bearer identity-only auth", () => {
  before(() => {
    installPrismaMock();
  });

  afterEach(() => {
    store.users.length = 0;
    store.records.length = 0;
    store.emergencyTokens.length = 0;
    store.criticalInfo.length = 0;
    delete process.env.MOBILE_BEARER_AUTH;
  });

  test("issueMobileToken is next-auth/jwt + NEXTAUTH_SECRET", async () => {
    const issued = await issueMobileToken({
      id: "user_1",
      email: "a@example.com",
      name: "A",
      role: "PATIENT",
      walletAddress: null,
    });
    const payload = await decode({
      token: issued.token,
      secret: process.env.NEXTAUTH_SECRET,
    });
    assert.equal(payload?.id, "user_1");
    assert.equal(payload?.sub, "user_1");
    assert.equal(payload?.email, "a@example.com");
    assert.ok(issued.expiresAt);
  });

  test("getRequestUser loads Prisma user and ignores JWT role/wallet", async () => {
    store.users.push({
      id: "user_db",
      name: "DB Name",
      email: "db@example.com",
      passwordHash: "x",
      role: "PATIENT",
      walletAddress: "0x2222222222222222222222222222222222222222",
    });
    const issued = await issueMobileToken({
      id: "user_db",
      email: "stale@example.com",
      name: "Stale",
      role: "HOSPITAL_ADMIN",
      walletAddress: "0x1111111111111111111111111111111111111111",
    });
    const user = await getRequestUser(
      jsonRequest("http://localhost/api/records", { token: issued.token })
    );
    assert.ok(user);
    assert.equal(user.role, "PATIENT");
    assert.equal(user.walletAddress, "0x2222222222222222222222222222222222222222");
    assert.equal(user.email, "db@example.com");
    assert.equal(user.name, "DB Name");
  });

  test("MOBILE_BEARER_AUTH=0 ignores Authorization", async () => {
    process.env.MOBILE_BEARER_AUTH = "0";
    assert.equal(isMobileBearerEnabled(), false);
    store.users.push({
      id: "user_flag",
      name: "Flag",
      email: "flag@example.com",
      passwordHash: "x",
      role: "PATIENT",
      walletAddress: null,
    });
    const issued = await issueMobileToken({
      id: "user_flag",
      email: "flag@example.com",
      name: "Flag",
      role: "PATIENT",
      walletAddress: null,
    });
    const user = await getRequestUser(
      jsonRequest("http://localhost/api/records", { token: issued.token })
    );
    assert.equal(user, null);
  });

  test("register → login → link-wallet → GET /api/records with the same Bearer", async () => {
    const registerRes = await registerPost(
      jsonRequest("http://localhost/api/auth/register", {
        body: {
          name: "Test Patient",
          email: "mobile-test@example.com",
          password: "Demo1234",
          confirmPassword: "Demo1234",
          role: "PATIENT",
        },
      })
    );
    assert.equal(registerRes.status, 201);
    const registered = await registerRes.json();
    assert.equal(registered.user.email, "mobile-test@example.com");
    assert.equal(registered.user.walletAddress, null);

    const loginRes = await mobileLoginPost(
      jsonRequest("http://localhost/api/auth/mobile/login", {
        headers: { "x-medichain-client": "ios/1.0.0" },
        body: { email: "mobile-test@example.com", password: "Demo1234" },
      })
    );
    assert.equal(loginRes.status, 200);
    const session = await loginRes.json();
    assert.equal(typeof session.token, "string");
    assert.ok(session.token.length > 20);
    assert.equal(session.user.id, registered.user.id);
    assert.equal(session.user.walletAddress, null);
    const originalBearer = session.token as string;

    const jwt = await decode({
      token: originalBearer,
      secret: process.env.NEXTAUTH_SECRET,
    });
    assert.equal(jwt?.walletAddress ?? null, null);

    const linkRes = await linkWalletPost(
      jsonRequest("http://localhost/api/user/link-wallet", {
        token: originalBearer,
        body: { walletAddress: "0x1111111111111111111111111111111111111111" },
      })
    );
    assert.equal(linkRes.status, 200);
    const linked = await linkRes.json();
    assert.equal(linked.user.id, registered.user.id);
    assert.match(linked.user.walletAddress, /^0x[a-fA-F0-9]{40}$/);
    assert.equal(typeof linked.token, "string");
    assert.ok(linked.expiresAt);

    const recordsRes = await recordsGet(
      jsonRequest("http://localhost/api/records", { token: originalBearer })
    );
    assert.equal(recordsRes.status, 200);
    const listed = await recordsRes.json();
    assert.ok(Array.isArray(listed.records));
    assert.equal(listed.records.length, 0);

    const meRes = await mobileMeGet(
      jsonRequest("http://localhost/api/auth/mobile/me", { token: originalBearer })
    );
    assert.equal(meRes.status, 200);
    const me = await meRes.json();
    assert.equal(me.user.walletAddress, linked.user.walletAddress);
    assert.equal(typeof me.token, "string");
    assert.notEqual(me.token, originalBearer);
  });

  test("GET /api/emergency/token/:token stays public", async () => {
    store.emergencyTokens.push({
      token: "demo-emergency-token-ayesha",
      active: true,
      userId: "user_er",
      patientWallet: "0x1111111111111111111111111111111111111111",
      user: { name: "Ayesha Khan", id: "user_er" },
    });
    store.criticalInfo.push({ userId: "user_er", published: true });

    const res = await emergencyTokenGet(
      jsonRequest("http://localhost/api/emergency/token/demo-emergency-token-ayesha"),
      { params: { token: "demo-emergency-token-ayesha" } }
    );
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.equal(body.token, "demo-emergency-token-ayesha");
    assert.equal(body.patientName, "Ayesha");
    assert.equal(body.criticalPublished, true);
    assert.equal(body.bloodGroup, undefined);
  });

  test("POST reveal/claim require session and reject wallet mismatch", async () => {
    store.users.push({
      id: "user_doc",
      name: "Dr. Hassan",
      email: "doctor@example.com",
      passwordHash: "x",
      role: "DOCTOR",
      walletAddress: "0x2222222222222222222222222222222222222221",
    });
    store.emergencyTokens.push({
      token: "demo-emergency-token-ayesha",
      active: true,
      userId: "user_er",
      patientWallet: "0x1111111111111111111111111111111111111111",
      user: { name: "Ayesha Khan", id: "user_er" },
    });

    const revealParams = { params: { token: "demo-emergency-token-ayesha" } };
    const otherWallet = "0x3333333333333333333333333333333333333333";
    const claimBody = {
      token: "demo-emergency-token-ayesha",
      providerWallet: otherWallet,
      durationSeconds: 3600,
    };

    const revealUnauth = await emergencyTokenPost(
      jsonRequest(
        "http://localhost/api/emergency/token/demo-emergency-token-ayesha",
        { body: { providerWallet: otherWallet } }
      ),
      revealParams
    );
    assert.equal(revealUnauth.status, 401);

    const claimUnauth = await emergencyClaimPost(
      jsonRequest("http://localhost/api/emergency/claim", { body: claimBody })
    );
    assert.equal(claimUnauth.status, 401);

    const issued = await issueMobileToken({
      id: "user_doc",
      email: "doctor@example.com",
      name: "Dr. Hassan",
      role: "DOCTOR",
      walletAddress: "0x2222222222222222222222222222222222222221",
    });

    const revealMismatch = await emergencyTokenPost(
      jsonRequest(
        "http://localhost/api/emergency/token/demo-emergency-token-ayesha",
        { token: issued.token, body: { providerWallet: otherWallet } }
      ),
      revealParams
    );
    assert.equal(revealMismatch.status, 403);
    const revealJson = await revealMismatch.json();
    assert.equal(revealJson.error, "Wallet mismatch");

    const claimMismatch = await emergencyClaimPost(
      jsonRequest("http://localhost/api/emergency/claim", {
        token: issued.token,
        body: claimBody,
      })
    );
    assert.equal(claimMismatch.status, 403);
    const claimJson = await claimMismatch.json();
    assert.equal(claimJson.error, "Wallet mismatch");
  });
});
