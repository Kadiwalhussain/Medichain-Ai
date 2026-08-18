# Frozen AES-GCM envelope (WebCrypto / CryptoKit compatible)

`lipid.enc.json` + `lipid.key.txt` + `lipid.plain.txt` is the golden triple for Ayesha’s lipid panel.

Layout matches `lib/crypto/aes-client.ts` and `prisma/seed.js` `encryptTextPayload`:

- AES-256-GCM
- 12-byte IV, standard Base64
- `ciphertext` = Base64(`ciphertext || 16-byte GCM tag`)
- `v: 1`, `alg: "AES-GCM"`

`decryptKey` in the fixture adapter reads `../keys.json` (`recordId → aesKeyRawBase64`). It never calls `RECORD_KEK` / `unwrapAesKey`.

PR3 `CryptoTests` should decrypt `lipid.enc.json` with `lipid.key.txt` and assert `lipid.plain.txt`.
