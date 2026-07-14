/**
 * Server-side wrapping of per-file AES keys.
 *
 * PROTOTYPE ONLY:
 * AES file keys are encrypted with a server Key Encryption Key (KEK) derived
 * from RECORD_KEK / NEXTAUTH_SECRET and stored in Prisma tied to the user.
 *
 * For production, replace with a proper key-management/KMS or threshold
 * encryption scheme (e.g. patient-held keys, Shamir, or wallet-bound encryption).
 * Never store plaintext AES keys or clinical content in the database.
 */

import { createCipheriv, createDecipheriv, createHash, randomBytes } from "crypto";

function getKek(): Buffer {
  const secret =
    process.env.RECORD_KEK ||
    process.env.NEXTAUTH_SECRET ||
    "medichain-dev-record-kek-change-me";
  return createHash("sha256").update(secret).digest();
}

/**
 * Wrap (encrypt) a raw AES key (base64) for storage in Prisma.
 * Format: base64(iv[12] || ciphertext)
 */
export function wrapAesKey(keyRawBase64: string): string {
  const kek = getKek();
  const iv = randomBytes(12);
  const cipher = createCipheriv("aes-256-gcm", kek, iv);
  const plain = Buffer.from(keyRawBase64, "utf8");
  const enc = Buffer.concat([cipher.update(plain), cipher.final()]);
  const tag = cipher.getAuthTag();
  return Buffer.concat([iv, tag, enc]).toString("base64");
}

/** Unwrap a stored AES key package back to raw key base64. */
export function unwrapAesKey(wrappedBase64: string): string {
  const kek = getKek();
  const buf = Buffer.from(wrappedBase64, "base64");
  const iv = buf.subarray(0, 12);
  const tag = buf.subarray(12, 28);
  const enc = buf.subarray(28);
  const decipher = createDecipheriv("aes-256-gcm", kek, iv);
  decipher.setAuthTag(tag);
  const plain = Buffer.concat([decipher.update(enc), decipher.final()]);
  return plain.toString("utf8");
}
