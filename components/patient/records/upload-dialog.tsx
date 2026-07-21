"use client";

import * as React from "react";
import {
  CheckCircle2,
  FileText,
  Loader2,
  UploadCloud,
  AlertTriangle,
  X,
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
  { key: "encrypting", label: "Encrypt" },
  { key: "uploading", label: "Upload" },
  { key: "saving", label: "Save" },
  { key: "confirming", label: "Confirm" },
  { key: "done", label: "Done" },
];

function stepIndex(step: UploadStep): number {
  if (step === "idle" || step === "error") return -1;
  return STEPS.findIndex((s) => s.key === step);
}

function prettyFileName(name: string, max = 42) {
  if (name.length <= max) return name;
  const ext = name.includes(".") ? name.slice(name.lastIndexOf(".")) : "";
  const base = name.slice(0, name.length - ext.length);
  const keep = max - ext.length - 3;
  if (keep < 8) return name.slice(0, max - 1) + "…";
  return base.slice(0, keep) + "…" + ext;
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
    // Always set a clean human title from the file name
    const clean = f.name
      .replace(/\.[^.]+$/, "")
      .replace(/[_-]+/g, " ")
      .replace(/\s+/g, " ")
      .trim();
    setTitle(clean.slice(0, 120) || "Medical record");

    const n = f.name.toLowerCase();
    if (n.includes("lab") || n.includes("blood") || f.type === "application/pdf")
      setType(n.includes("lab") || n.includes("blood") ? "lab" : "other");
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
      <DialogContent
        className={cn(
          "flex max-h-[min(92vh,720px)] w-[calc(100%-1.5rem)] max-w-lg flex-col gap-0 overflow-hidden p-0 sm:w-full",
          "sm:rounded-2xl"
        )}
      >
        {/* Header */}
        <div className="shrink-0 border-b border-border/50 px-5 pb-4 pt-5 sm:px-6">
          <DialogHeader className="space-y-2 pr-8 text-left">
            <DialogTitle className="text-left text-lg sm:text-xl">
              Upload secure record
            </DialogTitle>
            <DialogDescription className="text-left text-xs leading-relaxed sm:text-sm">
              Files are encrypted in your browser (AES-GCM) before IPFS. Only
              the CID hash is written on-chain via PatientRecords.
            </DialogDescription>
          </DialogHeader>
        </div>

        {/* Scrollable body */}
        <div className="min-h-0 flex-1 space-y-4 overflow-y-auto px-5 py-4 sm:px-6">
          {/* Progress stepper */}
          {step !== "idle" && (
            <div className="space-y-3 rounded-2xl border border-border/60 bg-muted/30 p-3 sm:p-4">
              <div className="flex items-start justify-between gap-1">
                {STEPS.map((s, i) => {
                  const done =
                    step === "done" || (activeIdx >= 0 && i < activeIdx);
                  const current =
                    s.key === step ||
                    (step === "done" && i === STEPS.length - 1);
                  return (
                    <div
                      key={s.key}
                      className="flex min-w-0 flex-1 flex-col items-center gap-1.5"
                    >
                      <div
                        className={cn(
                          "flex h-8 w-8 shrink-0 items-center justify-center rounded-full text-xs font-bold",
                          done || current
                            ? "bg-gradient-medical text-white"
                            : "bg-muted text-muted-foreground",
                          current &&
                            step !== "done" &&
                            "ring-2 ring-primary/40 ring-offset-2 ring-offset-background"
                        )}
                      >
                        {done && !current ? (
                          <CheckCircle2 className="h-4 w-4" />
                        ) : current &&
                          step !== "done" &&
                          step !== "error" ? (
                          <Loader2 className="h-4 w-4 animate-spin" />
                        ) : (
                          i + 1
                        )}
                      </div>
                      <span className="w-full truncate text-center text-[10px] font-medium leading-tight text-muted-foreground">
                        {s.label}
                      </span>
                    </div>
                  );
                })}
              </div>
              {progressDetail && (
                <p className="text-center text-xs leading-relaxed text-muted-foreground">
                  {progressDetail}
                </p>
              )}
              {txHash && (
                <p className="break-all text-center font-mono text-[10px] text-primary">
                  {txHash}
                </p>
              )}
              {step === "error" && (
                <p className="flex items-start gap-2 text-left text-xs text-destructive">
                  <AlertTriangle className="mt-0.5 h-3.5 w-3.5 shrink-0" />
                  <span className="min-w-0 break-words">{error}</span>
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
                  "flex w-full cursor-pointer flex-col items-center justify-center rounded-2xl border-2 border-dashed px-4 py-7 text-center transition-colors sm:py-8",
                  busy && "pointer-events-none opacity-60",
                  dragOver
                    ? "border-primary bg-primary/5"
                    : "border-border/80 bg-muted/30 hover:border-primary/40 hover:bg-muted/50"
                )}
              >
                <span className="flex h-12 w-12 items-center justify-center rounded-2xl bg-gradient-medical text-white shadow-glow-primary">
                  <UploadCloud className="h-6 w-6" />
                </span>
                <p className="mt-3 text-sm font-semibold text-foreground">
                  Drag & drop a file here
                </p>
                <p className="mt-1 max-w-[16rem] text-xs leading-relaxed text-muted-foreground">
                  PDF, images, or documents · encrypted before upload · max 25
                  MB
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
                <div className="flex w-full items-center gap-3 rounded-xl border border-border/60 bg-card p-3">
                  <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-primary/10 text-primary">
                    <FileText className="h-5 w-5" />
                  </span>
                  <div className="min-w-0 flex-1 text-left">
                    <p
                      className="truncate text-sm font-medium text-foreground"
                      title={file.name}
                    >
                      {prettyFileName(file.name)}
                    </p>
                    <p className="mt-0.5 text-xs text-muted-foreground">
                      {formatFileSize(file.size)}
                      {file.type ? ` · ${file.type.split("/").pop()}` : ""}
                    </p>
                  </div>
                  {!busy && (
                    <Button
                      type="button"
                      variant="ghost"
                      size="icon"
                      className="h-8 w-8 shrink-0"
                      aria-label="Remove file"
                      onClick={(e) => {
                        e.stopPropagation();
                        setFile(null);
                        if (inputRef.current) inputRef.current.value = "";
                      }}
                    >
                      <X className="h-4 w-4" />
                    </Button>
                  )}
                </div>
              )}

              <div className="grid w-full gap-3 sm:grid-cols-2">
                <div className="space-y-1.5 sm:col-span-2">
                  <Label htmlFor="rec-title">Title</Label>
                  <Input
                    id="rec-title"
                    value={title}
                    disabled={busy}
                    onChange={(e) => setTitle(e.target.value)}
                    placeholder="e.g. Lipid panel — Mar 2026"
                    className="w-full"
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
                    className="w-full"
                  />
                </div>
              </div>

              {!isContractsConfigured(targetChain.id) && (
                <p className="rounded-xl bg-amber-500/10 px-3 py-2.5 text-left text-[11px] leading-relaxed text-amber-900 dark:text-amber-100">
                  <span className="font-semibold">Offline chain mode:</span>{" "}
                  PatientRecords contract address not set — upload will still
                  encrypt and pin to IPFS, then confirm offline until contracts
                  are deployed.
                </p>
              )}

              {(localError || error) && step === "idle" && (
                <p className="text-left text-xs text-destructive">
                  {localError || error}
                </p>
              )}
            </>
          )}

          {step === "done" && (
            <div className="rounded-2xl border border-accent/30 bg-accent/5 px-4 py-6 text-center">
              <CheckCircle2 className="mx-auto h-10 w-10 text-accent" />
              <p className="mt-2 font-semibold">Record secured</p>
              <p className="mx-auto mt-1 max-w-xs text-xs leading-relaxed text-muted-foreground">
                Encrypted on IPFS · metadata saved · chain write complete (or
                offline confirm in dev)
              </p>
            </div>
          )}
        </div>

        {/* Footer pinned */}
        <div className="shrink-0 border-t border-border/50 bg-card px-5 py-4 sm:px-6">
          <DialogFooter className="gap-2 sm:gap-2">
            {step === "done" ? (
              <Button
                type="button"
                className="w-full sm:w-auto"
                onClick={() => handleOpenChange(false)}
              >
                Close
              </Button>
            ) : (
              <>
                <Button
                  type="button"
                  variant="outline"
                  className="w-full sm:w-auto"
                  disabled={busy}
                  onClick={() => handleOpenChange(false)}
                >
                  Cancel
                </Button>
                <Button
                  type="button"
                  className="w-full sm:w-auto"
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
        </div>
      </DialogContent>
    </Dialog>
  );
}
