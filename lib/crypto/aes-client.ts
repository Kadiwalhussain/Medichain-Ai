/**
 * Client-side AES-GCM encryption (Web Crypto API).
 * Plaintext never leaves the browser unencrypted.
 */

export type EncryptedPayload = {
  v: 1;
  alg: "AES-GCM";
  /** Base64 IV (12 bytes) */
  iv: string;
  /** Base64 ciphertext */
  ciphertext: string;
  mimeType: string;
  fileName: string;
};

function bufToBase64(buf: ArrayBuffer | Uint8Array): string {
  const bytes = buf instanceof Uint8Array ? buf : new Uint8Array(buf);
  let binary = "";
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]!);
  }
  return btoa(binary);
}

function base64ToBuf(b64: string): Uint8Array<ArrayBuffer> {
  const binary = atob(b64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes as Uint8Array<ArrayBuffer>;
}

/** Generate a fresh AES-256-GCM key for one file. */
export async function generateFileKey(): Promise<CryptoKey> {
  return crypto.subtle.generateKey(
    { name: "AES-GCM", length: 256 },
    true,
    ["encrypt", "decrypt"]
  );
}

/** Export raw AES key as base64 (for wrapping / transport to authorized clients). */
export async function exportKeyRawBase64(key: CryptoKey): Promise<string> {
  const raw = await crypto.subtle.exportKey("raw", key);
  return bufToBase64(raw);
}

export async function importKeyRawBase64(b64: string): Promise<CryptoKey> {
  const raw = base64ToBuf(b64);
  return crypto.subtle.importKey("raw", raw, { name: "AES-GCM" }, true, [
    "encrypt",
    "decrypt",
  ]);
}

/**
 * Encrypt a File/Blob in-browser with AES-GCM.
 * Returns envelope (JSON-serializable) + the CryptoKey used.
 */
export async function encryptFile(
  file: File
): Promise<{ payload: EncryptedPayload; key: CryptoKey; keyRawBase64: string }> {
  const key = await generateFileKey();
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const plain = await file.arrayBuffer();

  const cipherBuf = await crypto.subtle.encrypt(
    { name: "AES-GCM", iv: iv as BufferSource },
    key,
    plain
  );

  const payload: EncryptedPayload = {
    v: 1,
    alg: "AES-GCM",
    iv: bufToBase64(iv),
    ciphertext: bufToBase64(cipherBuf),
    mimeType: file.type || "application/octet-stream",
    fileName: file.name,
  };

  return {
    payload,
    key,
    keyRawBase64: await exportKeyRawBase64(key),
  };
}

/** Decrypt an encrypted envelope using the raw AES key (base64). */
export async function decryptPayload(
  payload: EncryptedPayload,
  keyRawBase64: string
): Promise<Blob> {
  const key = await importKeyRawBase64(keyRawBase64);
  const iv = base64ToBuf(payload.iv);
  const cipher = base64ToBuf(payload.ciphertext);

  const plain = await crypto.subtle.decrypt(
    { name: "AES-GCM", iv: iv as BufferSource },
    key,
    cipher as BufferSource
  );

  return new Blob([new Uint8Array(plain)], {
    type: payload.mimeType || "application/octet-stream",
  });
}

export function payloadToBlob(payload: EncryptedPayload): Blob {
  return new Blob([JSON.stringify(payload)], {
    type: "application/json",
  });
}

export async function parseEncryptedPayload(
  data: ArrayBuffer | string
): Promise<EncryptedPayload> {
  const text =
    typeof data === "string" ? data : new TextDecoder().decode(data);
  const parsed = JSON.parse(text) as EncryptedPayload;
  if (parsed.v !== 1 || parsed.alg !== "AES-GCM" || !parsed.ciphertext) {
    throw new Error("Invalid encrypted payload");
  }
  return parsed;
}
