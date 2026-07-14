import { keccak256, stringToHex } from "viem";

export function hashField(value: string): `0x${string}` {
  return keccak256(stringToHex(value.trim().toLowerCase()));
}

export function payloadHash(data: {
  bloodGroup: string;
  allergies: string;
  chronicConditions: string;
  currentMedications: string;
}): `0x${string}` {
  return keccak256(
    stringToHex(
      [
        data.bloodGroup,
        data.allergies,
        data.chronicConditions,
        data.currentMedications,
      ]
        .map((s) => s.trim().toLowerCase())
        .join("|")
    )
  );
}
