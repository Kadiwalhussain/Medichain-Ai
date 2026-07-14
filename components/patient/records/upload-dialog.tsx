"use client";

import * as React from "react";
import {
  CheckCircle2,
  FileUp,
  Loader2,
  UploadCloud,
  AlertTriangle,
} from "lucide-react";
import { useAccount } from "wagmi";

import { Button } from "@/components/ui/button";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { formatFileSize } from "@/lib/mock/patient-data";
import { useSecureUpload } from "@/hooks/use-secure-upload";
import { usePatientRecordsStore } from "@/store/patient-records";
import { isContractsConfigured } from "@/lib/contracts/addresses";
import { targetChain } from "@/lib/web3-config";
import type { RecordType, UploadStep } from "@/types/patient";
import { cn } from "@/lib/utils";

const STEPS: { key: UploadStep; label: string }[] = [
  { key: "encrypting", label: "Encrypting" },
  { key: "uploading", label: "Uploading" },
  { key: "saving", label: "Saving" },
  { key: "confirming", label: "Confirming on-chain" },
  { key: "done", label: "Done" },
];

function stepIndex(step: UploadStep): number {
  if (step === "idle" || step === "error") return -1;
  return STEPS.findIndex((s) => s.key === step);
}

export function UploadDialog() {
  const { uploadOpen, setUploadOpen, upsertRecord, setSelectedId } =
    usePatientRecordsStore();
  const { isConnected, address } = useAccount();
  const inputRef = React.useRef<HTMLInputElement>(null);
  const [dragOver, setDragOver] = React.useState(false);
  const [file, setFile] = React.useState<File | null>(null);
  const [title, setTitle] = React.useState("");
  const [type, setType] = React.useState<RecordType>("other");
  const [facility, setFacility] = React.useState("Patient upload");
  const [localError, setLocalError] = React.useState<string | null>(null);

  const { upload, reset, step, error, progressDetail, txHash } =
    useSecureUpload((record) => {
      upsertRecord(record);
      setSelectedId(record.id);
    });

  const busy =
    step === "encrypting" ||
    step === "uploading" ||
    step === "saving" ||
    step === "confirming";

  function resetForm() {
    setFile(null);
    setTitle("");
    setType("other");
    setFacility("Patient upload");
    setLocalError(null);
    setDragOver(false);
    reset();
    if (inputRef.current) inputRef.current.value = "";
  }

  function handleOpenChange(open: boolean) {
    if (busy) return;
    setUploadOpen(open);
    if (!open) resetForm();
  }

  function acceptFile(f: File | undefined | null) {
    if (!f) return;
    if (f.size > 25 * 1024 * 1024) {
      setLocalError("File must be under 25 MB.");
      return;
    }
    setLocalError(null);
    setFile(f);
    if (!title) {
      setTitle(f.name.replace(/\.[^.]+$/, ""));
    }
    const n = f.name.toLowerCase();
    if (n.includes("lab") || n.includes("blood")) setType("lab");
    else if (n.includes("rx") || n.includes("prescri")) setType("prescription");
    else if (n.includes("xray") || n.includes("mri") || n.includes("scan"))
      setType("imaging");
    else if (n.includes("discharge")) setType("discharge");
    else if (f.type.startsWith("image/")) setType("imaging");
    else setType("other");
  }

  async function onSubmit() {
    if (!file) {
      setLocalError("Choose a file to continue.");
      return;
    }
    if (!title.trim()) {
      setLocalError("Enter a title.");
      return;
    }
    if (!isConnected || !address) {
      setLocalError("Connect your wallet to sign the on-chain CID write.");
      return;
    }
    await upload({
      file,
      title: title.trim(),
      type,
      facility: facility.trim() || "Patient upload",
    });
  }

  const activeIdx = stepIndex(step);

  return (
    <Dialog open={uploadOpen} onOpenChange={handleOpenChange}>
      <DialogContent className="max-h-[90vh] overflow-y-auto sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>Upload secure record</DialogTitle>
          <DialogDescription>
            Files are encrypted in your browser (AES-GCM) before IPFS. Only the
            CID hash is written on-chain via PatientRecords.
          </DialogDescription>
        </DialogHeader>

        {/* Progress stepper */}
        {step !== "idle" && (
          <div className="space-y-3 rounded-2xl border border-border/60 bg-muted/30 p-4">
            <div className="flex items-center justify-between gap-1">
              {STEPS.map((s, i) => {
                const done =
                  step === "done" || (activeIdx >= 0 && i < activeIdx);
                const current = s.key === step || (step === "done" && i === STEPS.length - 1);
                return (
                  <div
                    key={s.key}
                    className="flex flex-1 flex-col items-center gap-1"
                  >
                    <div
                      className={cn(
                        "flex h-8 w-8 items-center justify-center rounded-full text-xs font-bold",
                        done || current
                          ? "bg-gradient-medical text-white"
                          : "bg-muted text-muted-foreground",
                        current && step !== "done" && "ring-2 ring-primary/40"
                      )}
                    >
                      {done && !current ? (
                        <CheckCircle2 className="h-4 w-4" />
                      ) : current && step !== "done" && step !== "error" ? (
                        <Loader2 className="h-4 w-4 animate-spin" />
                      ) : (
                        i + 1
                      )}
                    </div>
                    <span className="hidden text-[10px] font-medium text-muted-foreground sm:block">
                      {s.label}
                    </span>
                  </div>
                );
              })}
            </div>
            {progressDetail && (
              <p className="text-center text-xs text-muted-foreground">
                {progressDetail}
              </p>
            )}
            {txHash && (
              <p className="break-all text-center font-mono text-[10px] text-primary">
                {txHash}
              </p>
            )}
            {step === "error" && (
              <p className="flex items-start gap-2 text-xs text-destructive">
                <AlertTriangle className="mt-0.5 h-3.5 w-3.5 shrink-0" />
                {error}
              </p>
            )}
          </div>
        )}

        {step !== "done" && (
          <>
            <div
              role="button"
              tabIndex={0}
              onKeyDown={(e) => {
                if (e.key === "Enter" || e.key === " ") {
                  e.preventDefault();
                  if (!busy) inputRef.current?.click();
                }
              }}
              onClick={() => !busy && inputRef.current?.click()}
              onDragOver={(e) => {
                e.preventDefault();
                if (!busy) setDragOver(true);
              }}
              onDragLeave={() => setDragOver(false)}
              onDrop={(e) => {
                e.preventDefault();
                setDragOver(false);
                if (!busy) acceptFile(e.dataTransfer.files?.[0]);
              }}
              className={cn(
                "flex cursor-pointer flex-col items-center justify-center rounded-2xl border-2 border-dashed px-4 py-8 text-center transition-colors",
                busy && "pointer-events-none opacity-60",
                dragOver
                  ? "border-primary bg-primary/5"
                  : "border-border/80 bg-muted/30 hover:border-primary/40"
              )}
            >
              <span className="flex h-12 w-12 items-center justify-center rounded-2xl bg-gradient-medical text-white shadow-glow-primary">
                <UploadCloud className="h-6 w-6" />
              </span>
              <p className="mt-3 text-sm font-semibold">
                Drag & drop a file here
              </p>
              <p className="mt-1 text-xs text-muted-foreground">
                Encrypted before upload · max 25 MB
              </p>
              <input
                ref={inputRef}
                type="file"
                className="hidden"
                disabled={busy}
                accept=".pdf,image/*,.doc,.docx,.txt"
                onChange={(e) => acceptFile(e.target.files?.[0])}
              />
            </div>

            {file && (
              <div className="flex items-start gap-3 rounded-soft border border-border/60 bg-card p-3">
                <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-soft bg-primary/10 text-primary">
                  <FileUp className="h-5 w-5" />
                </span>
                <div className="min-w-0 flex-1">
                  <p className="truncate text-sm font-medium">{file.name}</p>
                  <p className="text-xs text-muted-foreground">
                    {formatFileSize(file.size)}
                    {file.type ? ` · ${file.type}` : ""}
                  </p>
                </div>
              </div>
            )}

            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-1.5 sm:col-span-2">
                <Label htmlFor="rec-title">Title</Label>
                <Input
                  id="rec-title"
                  value={title}
                  disabled={busy}
                  onChange={(e) => setTitle(e.target.value)}
                  placeholder="e.g. Lipid panel — Mar 2026"
                />
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="rec-type">Type</Label>
                <select
                  id="rec-type"
                  value={type}
                  disabled={busy}
                  onChange={(e) => setType(e.target.value as RecordType)}
                  className="flex h-10 w-full rounded-soft border border-input bg-background px-3 text-sm"
                >
                  <option value="lab">Lab report</option>
                  <option value="prescription">Prescription</option>
                  <option value="imaging">Imaging</option>
                  <option value="discharge">Discharge</option>
                  <option value="other">Other</option>
                </select>
              </div>
              <div className="space-y-1.5">
                <Label htmlFor="rec-facility">Facility</Label>
                <Input
                  id="rec-facility"
                  value={facility}
                  disabled={busy}
                  onChange={(e) => setFacility(e.target.value)}
                />
              </div>
            </div>

            {!isContractsConfigured(targetChain.id) && (
              <p className="rounded-soft bg-amber-500/10 px-3 py-2 text-[11px] text-amber-800 dark:text-amber-200">
                PatientRecords contract address not set — upload will encrypt +
                pin, then confirm offline until you deploy and set env vars.
              </p>
            )}

            {(localError || error) && step === "idle" && (
              <p className="text-xs text-destructive">{localError || error}</p>
            )}
          </>
        )}

        {step === "done" && (
          <div className="rounded-2xl border border-accent/30 bg-accent/5 p-4 text-center">
            <CheckCircle2 className="mx-auto h-10 w-10 text-accent" />
            <p className="mt-2 font-semibold">Record secured</p>
            <p className="mt-1 text-xs text-muted-foreground">
              Encrypted on IPFS · metadata saved · chain write complete (or
              offline confirm in dev)
            </p>
          </div>
        )}

        <DialogFooter className="gap-2 sm:gap-0">
          {step === "done" ? (
            <Button type="button" onClick={() => handleOpenChange(false)}>
              Close
            </Button>
          ) : (
            <>
              <Button
                type="button"
                variant="outline"
                disabled={busy}
                onClick={() => handleOpenChange(false)}
              >
                Cancel
              </Button>
              <Button
                type="button"
                onClick={onSubmit}
                disabled={!file || busy}
              >
                {busy ? (
                  <>
                    <Loader2 className="h-4 w-4 animate-spin" />
                    Working…
                  </>
                ) : (
                  "Encrypt & upload"
                )}
              </Button>
            </>
          )}
        </DialogFooter>
      </DialogContent>
    </Dialog>
  );
}
