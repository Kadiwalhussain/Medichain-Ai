/**
 * IPFS upload helpers — ciphertext only (never plaintext clinical content).
 * Uses Pinata when PINATA_JWT (or API key pair) is set; otherwise a local
 * content-addressed store under .data/ipfs for development.
 */

import { createHash } from "crypto";
import { promises as fs } from "fs";
import path from "path";

const LOCAL_IPFS_DIR = path.join(process.cwd(), ".data", "ipfs");

export type PinResult = {
  cid: string;
  gatewayUrl: string;
  provider: "pinata" | "local";
};

function gatewayBase() {
  return (
    process.env.NEXT_PUBLIC_IPFS_GATEWAY ||
    process.env.PINATA_GATEWAY ||
    "https://gateway.pinata.cloud/ipfs"
  ).replace(/\/$/, "");
}

export function ipfsGatewayUrl(cid: string): string {
  return `${gatewayBase()}/${cid}`;
}

/** True when Pinata JWT or key/secret pair is available. */
export function isPinataConfigured(): boolean {
  return Boolean(
    process.env.PINATA_JWT?.trim() ||
      (process.env.PINATA_API_KEY?.trim() &&
        process.env.PINATA_API_SECRET?.trim())
  );
}

function pinataAuthHeaders(): Record<string, string> {
  const jwt = process.env.PINATA_JWT?.trim();
  if (jwt) {
    return { Authorization: `Bearer ${jwt}` };
  }
  const key = process.env.PINATA_API_KEY?.trim();
  const secret = process.env.PINATA_API_SECRET?.trim();
  if (key && secret) {
    return {
      pinata_api_key: key,
      pinata_secret_api_key: secret,
    };
  }
  throw new Error("PINATA_JWT or PINATA_API_KEY/SECRET not configured");
}

async function pinLocal(bytes: Buffer, fileName: string): Promise<PinResult> {
  await fs.mkdir(LOCAL_IPFS_DIR, { recursive: true });
  // Pseudo-CID: bafy + sha256 hex (dev only — not a real multihash CID)
  const hash = createHash("sha256").update(bytes).digest("hex");
  const cid = `bafydev${hash.slice(0, 46)}`;
  const metaPath = path.join(LOCAL_IPFS_DIR, `${cid}.json`);
  const binPath = path.join(LOCAL_IPFS_DIR, `${cid}.bin`);
  await fs.writeFile(binPath, bytes);
  await fs.writeFile(
    metaPath,
    JSON.stringify({ cid, fileName, size: bytes.length, createdAt: new Date().toISOString() })
  );
  return {
    cid,
    gatewayUrl: `/api/ipfs/${cid}`,
    provider: "local",
  };
}

async function pinPinata(bytes: Buffer, fileName: string): Promise<PinResult> {
  const form = new FormData();
  // Node 18+ Blob accepts Uint8Array
  const blob = new Blob([new Uint8Array(bytes)], {
    type: "application/octet-stream",
  });
  form.append("file", blob, fileName);

  const metadata = JSON.stringify({
    name: fileName,
    keyvalues: { app: "medichain-ai", encrypted: "true" },
  });
  form.append("pinataMetadata", metadata);
  form.append(
    "pinataOptions",
    JSON.stringify({ cidVersion: 1 })
  );

  const res = await fetch("https://api.pinata.cloud/pinning/pinFileToIPFS", {
    method: "POST",
    headers: pinataAuthHeaders(),
    body: form,
  });

  if (!res.ok) {
    const text = await res.text();
    throw new Error(`Pinata upload failed: ${res.status} ${text}`);
  }

  const data = (await res.json()) as { IpfsHash: string };
  const cid = data.IpfsHash;
  return {
    cid,
    gatewayUrl: ipfsGatewayUrl(cid),
    provider: "pinata",
  };
}

/** Pin encrypted bytes to IPFS (Pinata) or local dev store. */
export async function pinEncryptedBlob(
  bytes: Buffer | Uint8Array,
  fileName = "record.enc.json"
): Promise<PinResult> {
  const buf = Buffer.isBuffer(bytes) ? bytes : Buffer.from(bytes);
  if (isPinataConfigured()) {
    try {
      return await pinPinata(buf, fileName);
    } catch (err) {
      console.error("[ipfs] Pinata failed, falling back to local:", err);
      return pinLocal(buf, fileName);
    }
  }
  return pinLocal(buf, fileName);
}

/** Fetch ciphertext bytes by CID (local store or gateway). */
export async function fetchEncryptedBlob(cid: string): Promise<Buffer> {
  // Prefer local if present
  const binPath = path.join(LOCAL_IPFS_DIR, `${cid}.bin`);
  try {
    return await fs.readFile(binPath);
  } catch {
    // remote gateway
  }

  const url = ipfsGatewayUrl(cid);
  const res = await fetch(url, { cache: "no-store" });
  if (!res.ok) {
    throw new Error(`Failed to fetch IPFS CID ${cid}: ${res.status}`);
  }
  const ab = await res.arrayBuffer();
  return Buffer.from(ab);
}

export function isLocalCid(cid: string): boolean {
  return cid.startsWith("bafydev");
}
