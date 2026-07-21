"use client";

import * as React from "react";
import {
  useAccount,
  useWriteContract,
  useWaitForTransactionReceipt,
  useChainId,
  useSwitchChain,
} from "wagmi";
import { toast } from "sonner";

import { useNotificationsStore } from "@/store/notifications";

import { encryptFile, payloadToBlob } from "@/lib/crypto/aes-client";
import { patientRecordsAbi } from "@/lib/contracts/abis";
import {
  explorerTxUrl,
  getContractAddresses,
  isContractsConfigured,
} from "@/lib/contracts/addresses";
import { targetChain } from "@/lib/web3-config";
import type { MedicalRecord, RecordType, UploadStep } from "@/types/patient";

export type SecureUploadInput = {
  file: File;
  title: string;
  type: RecordType;
  facility?: string;
};

export function useSecureUpload(onComplete?: (record: MedicalRecord) => void) {
  const { address, isConnected } = useAccount();
  const chainId = useChainId();
  const { switchChainAsync } = useSwitchChain();
  const [step, setStep] = React.useState<UploadStep>("idle");
  const [error, setError] = React.useState<string | null>(null);
  const [txHash, setTxHash] = React.useState<`0x${string}` | undefined>();
  const [pendingMetaId, setPendingMetaId] = React.useState<string | null>(null);
  const [progressDetail, setProgressDetail] = React.useState<string>("");

  const { writeContractAsync } = useWriteContract();
  const { isLoading: txPending, isSuccess: txSuccess, data: receipt } =
    useWaitForTransactionReceipt({ hash: txHash });

  // Finalize after on-chain confirmation
  React.useEffect(() => {
    if (!txSuccess || !pendingMetaId || !txHash) return;

    (async () => {
      try {
        const res = await fetch(`/api/records/${pendingMetaId}`, {
          method: "PATCH",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            status: "confirmed",
            txHash,
            chainId,
          }),
        });
        const data = await res.json();
        if (!res.ok) throw new Error(data.error || "Failed to finalize record");

        setStep("done");
        setProgressDetail("Confirmed on-chain");
        toast.success("Record secured", {
          description: `Tx ${txHash.slice(0, 10)}… · ${explorerTxUrl(txHash, chainId)}`,
        });
        useNotificationsStore.getState().add({
          title: "Record secured",
          body: "Your encrypted file was saved and confirmed on-chain.",
          href: "/dashboard/records",
          kind: "success",
        });

        const listRes = await fetch("/api/records");
        const listData = await listRes.json();
        const found = listData.records?.find(
          (r: { id: string }) => r.id === pendingMetaId
        );
        if (found && onComplete) {
          onComplete(mapApiRecord(found));
        }
      } catch (e) {
        const msg = e instanceof Error ? e.message : "Finalize failed";
        setError(msg);
        setStep("error");
      }
    })();
  }, [txSuccess, pendingMetaId, txHash, chainId, onComplete]);

  async function upload(input: SecureUploadInput) {
    setError(null);
    setTxHash(undefined);
    setPendingMetaId(null);

    try {
      if (!isConnected || !address) {
        throw new Error("Connect your patient wallet before uploading.");
      }

      if (chainId !== targetChain.id) {
        setProgressDetail(`Switch to ${targetChain.name}…`);
        try {
          await switchChainAsync({ chainId: targetChain.id });
        } catch {
          throw new Error(
            `Wrong network. Switch to ${targetChain.name} (chain ${targetChain.id}).`
          );
        }
      }

      // 1) Encrypt in browser
      setStep("encrypting");
      setProgressDetail("Encrypting with AES-GCM…");
      toast.message("Encrypting file", {
        description: "AES-GCM · key never leaves your session unwrapped",
      });

      const { payload, keyRawBase64 } = await encryptFile(input.file);
      const encBlob = payloadToBlob(payload);

      // 2) Upload ciphertext to IPFS
      setStep("uploading");
      setProgressDetail("Uploading encrypted blob to IPFS…");
      toast.message("Uploading to IPFS", {
        description: "Ciphertext only — no plaintext leaves the browser",
      });

      const form = new FormData();
      form.append("file", encBlob, `${input.file.name}.enc.json`);
      form.append("fileName", `${input.file.name}.enc.json`);

      const pinRes = await fetch("/api/ipfs/upload", {
        method: "POST",
        body: form,
      });
      const pinData = await pinRes.json();
      if (!pinRes.ok) throw new Error(pinData.error || "IPFS pin failed");

      toast.success(
        pinData.provider === "pinata"
          ? "Pinned to Pinata IPFS"
          : "Stored on local IPFS fallback",
        {
          description:
            pinData.provider === "pinata"
              ? `CID ${String(pinData.cid).slice(0, 18)}…`
              : "Add PINATA_JWT for cloud pins",
        }
      );

      // 3) Save metadata + wrapped key (server wraps AES key)
      setStep("saving");
      setProgressDetail("Saving metadata & wrapping key…");

      const metaRes = await fetch("/api/records", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          title: input.title,
          type: input.type,
          facility: input.facility || "Patient upload",
          mimeType: payload.mimeType,
          fileName: payload.fileName,
          fileSize: input.file.size,
          ipfsCid: pinData.cid,
          aesKeyRawBase64: keyRawBase64,
          iv: payload.iv,
          patientWallet: address,
        }),
      });
      const metaData = await metaRes.json();
      if (!metaRes.ok) throw new Error(metaData.error || "Metadata save failed");

      const record = metaData.record as {
        id: string;
        onChainRecordId: string;
        ipfsCidHash: string;
        ipfsCid: string;
      };
      setPendingMetaId(record.id);

      // 4) On-chain write
      setStep("confirming");
      const addresses = getContractAddresses(targetChain.id);

      if (!isContractsConfigured(targetChain.id)) {
        // Dev path when contracts not deployed: mark confirmed without chain
        setProgressDetail(
          "Contracts not configured — marking confirmed offline (dev)"
        );
        toast.warning("No contract address", {
          description:
            "Set NEXT_PUBLIC_PATIENT_RECORDS_ADDRESS after deploy. Record stored on IPFS + DB only.",
        });
        await fetch(`/api/records/${record.id}`, {
          method: "PATCH",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            status: "confirmed",
            chainId: targetChain.id,
          }),
        });
        setStep("done");
        if (onComplete) {
          onComplete(
            mapApiRecord({
              ...metaData.record,
              status: "confirmed",
              ipfsCid: pinData.cid,
            })
          );
        }
        toast.success("Encrypted record stored (off-chain confirm)");
        useNotificationsStore.getState().add({
          title: "Record uploaded",
          body: "Encrypted and pinned. Chain confirm ran offline (no contract address).",
          href: "/dashboard/records",
          kind: "success",
        });
        return;
      }

      setProgressDetail("Confirm in wallet…");
      toast.message("Confirm in wallet", {
        description: "PatientRecords.addRecord — CID hash only",
      });

      const hash = await writeContractAsync({
        address: addresses.patientRecords,
        abi: patientRecordsAbi,
        functionName: "addRecord",
        args: [
          address,
          record.onChainRecordId as `0x${string}`,
          record.ipfsCidHash as `0x${string}`,
        ],
        chainId: targetChain.id,
      });

      setTxHash(hash);
      setProgressDetail("Transaction pending…");
      toast.message("Transaction pending", {
        description: hash.slice(0, 12) + "…",
      });
    } catch (e) {
      const msg = e instanceof Error ? e.message : "Upload failed";
      setError(msg);
      setStep("error");
      toast.error("Upload failed", { description: msg });
    }
  }

  function reset() {
    setStep("idle");
    setError(null);
    setTxHash(undefined);
    setPendingMetaId(null);
    setProgressDetail("");
  }

  return {
    upload,
    reset,
    step,
    error,
    txHash,
    txPending,
    txSuccess,
    receipt,
    progressDetail,
    chainId,
  };
}

export function mapApiRecord(r: {
  id: string;
  title: string;
  type: string;
  facility?: string | null;
  provider?: string | null;
  summary?: string | null;
  mimeType?: string;
  fileName?: string;
  fileSize?: number;
  ipfsCid?: string;
  ipfsCidHash?: string;
  onChainRecordId?: string;
  patientWallet?: string;
  status?: string;
  txHash?: string | null;
  chainId?: number | null;
  createdAt?: string;
}): MedicalRecord {
  return {
    id: r.id,
    title: r.title,
    type: r.type as MedicalRecord["type"],
    date: r.createdAt
      ? r.createdAt.slice(0, 10)
      : new Date().toISOString().slice(0, 10),
    facility: r.facility || "Patient vault",
    provider: r.provider || undefined,
    summary: r.summary || undefined,
    status:
      r.status === "confirmed"
        ? "ready"
        : r.status === "pending_chain"
          ? "pending_chain"
          : r.status === "failed"
            ? "failed"
            : (r.status as MedicalRecord["status"]) || "ready",
    fileName: r.fileName,
    fileSize: r.fileSize,
    mimeType: r.mimeType,
    ipfsCid: r.ipfsCid,
    ipfsCidHash: r.ipfsCidHash,
    onChainRecordId: r.onChainRecordId,
    patientWallet: r.patientWallet,
    txHash: r.txHash,
    chainId: r.chainId,
    gatewayUrl: r.ipfsCid ? `/api/ipfs/${r.ipfsCid}` : undefined,
  };
}
