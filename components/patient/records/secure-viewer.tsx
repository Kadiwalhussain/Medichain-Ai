"use client";

import * as React from "react";
import {
  AlertTriangle,
  Download,
  Eye,
  FileText,
  Loader2,
  Lock,
  ShieldOff,
} from "lucide-react";

import { AddressMono } from "@/components/shared/address-mono";
import { Button } from "@/components/ui/button";
import {
  decryptPayload,
  parseEncryptedPayload,
} from "@/lib/crypto/aes-client";
import { explorerTxUrl } from "@/lib/contracts/addresses";
import type { MedicalRecord } from "@/types/patient";
import { cn } from "@/lib/utils";

type ViewState =
  | { status: "idle" }
  | { status: "loading" }
  | { status: "denied"; message: string }
  | { status: "error"; message: string }
  | { status: "ready"; blobUrl: string; mimeType: string; fileName: string };

export function SecureViewer({ record }: { record: MedicalRecord }) {
  const [state, setState] = React.useState<ViewState>({ status: "idle" });
  const blobUrlRef = React.useRef<string | null>(null);

  React.useEffect(() => {
    return () => {
      if (blobUrlRef.current) {
        URL.revokeObjectURL(blobUrlRef.current);
        blobUrlRef.current = null;
      }
    };
  }, [record.id]);

  async function openSecure() {
    if (blobUrlRef.current) {
      URL.revokeObjectURL(blobUrlRef.current);
      blobUrlRef.current = null;
    }
    setState({ status: "loading" });

    try {
      // 1) Authorize + fetch AES key (server checks owner / on-chain hasAccess)
      const keyRes = await fetch(`/api/records/${record.id}/decrypt-key`, {
        method: "POST",
      });
      const keyData = await keyRes.json();

      if (keyRes.status === 403 || keyData.code === "ACCESS_DENIED") {
        setState({
          status: "denied",
          message:
            keyData.message ||
            "Access Denied — you do not have on-chain permission to view this record.",
        });
        return;
      }
      if (!keyRes.ok) {
        throw new Error(keyData.error || "Authorization failed");
      }

      // 2) Fetch ciphertext from IPFS (via gateway proxy)
      const cid = keyData.ipfsCid || record.ipfsCid;
      if (!cid) throw new Error("Missing IPFS CID");

      const blobRes = await fetch(`/api/ipfs/${cid}`);
      if (!blobRes.ok) {
        throw new Error("Failed to fetch encrypted blob from IPFS");
      }
      const encText = await blobRes.text();
      const payload = await parseEncryptedPayload(encText);

      // 3) Decrypt client-side
      const plainBlob = await decryptPayload(payload, keyData.aesKeyRawBase64);
      const url = URL.createObjectURL(plainBlob);
      blobUrlRef.current = url;

      setState({
        status: "ready",
        blobUrl: url,
        mimeType: payload.mimeType || record.mimeType || "application/octet-stream",
        fileName: payload.fileName || record.fileName || "document",
      });
    } catch (e) {
      setState({
        status: "error",
        message: e instanceof Error ? e.message : "Decrypt failed",
      });
    }
  }

  if (!record.ipfsCid) {
    return (
      <div className="flex min-h-[200px] flex-col items-center justify-center rounded-2xl border border-dashed border-border/80 bg-muted/20 p-6 text-center">
        <FileText className="h-8 w-8 text-muted-foreground" />
        <p className="mt-3 text-sm text-muted-foreground">
          No IPFS CID for this record (legacy mock entry).
        </p>
      </div>
    );
  }

  return (
    <div className="mt-6 space-y-3">
      <div className="flex flex-col gap-2 text-xs text-muted-foreground sm:flex-row sm:flex-wrap sm:items-center">
        <span className="inline-flex items-center gap-2">
          <span>CID</span>
          <AddressMono value={record.ipfsCid} kind="cid" />
        </span>
        {record.txHash && (
          <a
            href={explorerTxUrl(record.txHash, record.chainId ?? undefined)}
            target="_blank"
            rel="noreferrer"
            className="inline-flex items-center gap-2 text-primary underline-offset-2 hover:underline"
          >
            On-chain tx
            <AddressMono
              value={record.txHash}
              kind="tx"
              showCopy={false}
              className="text-primary"
            />
          </a>
        )}
        <a
          href={`/api/ipfs/${record.ipfsCid}`}
          target="_blank"
          rel="noreferrer"
          className="text-primary underline-offset-2 hover:underline"
        >
          Encrypted blob
        </a>
      </div>

      {state.status === "idle" && (
        <div className="flex min-h-[200px] flex-col items-center justify-center rounded-2xl border border-dashed border-border/80 bg-muted/20 p-6 text-center">
          <div className="flex h-14 w-14 items-center justify-center rounded-2xl bg-primary/10 text-primary">
            <Lock className="h-7 w-7" />
          </div>
          <p className="mt-4 text-sm font-semibold">Encrypted document</p>
          <p className="mt-1 max-w-xs text-xs text-muted-foreground">
            Access is checked against on-chain AccessControl (or patient
            ownership). Decryption runs only in your browser.
          </p>
          <Button className="mt-4" size="sm" onClick={openSecure}>
            <Eye className="h-4 w-4" />
            Decrypt & view
          </Button>
        </div>
      )}

      {state.status === "loading" && (
        <div className="flex min-h-[200px] flex-col items-center justify-center rounded-2xl border border-border/60 bg-card/50 p-6">
          <Loader2 className="h-8 w-8 animate-spin text-primary" />
          <p className="mt-3 text-sm text-muted-foreground">
            Checking access → fetching ciphertext → decrypting…
          </p>
        </div>
      )}

      {state.status === "denied" && (
        <div className="flex min-h-[200px] flex-col items-center justify-center rounded-2xl border border-destructive/30 bg-destructive/5 p-6 text-center">
          <ShieldOff className="h-10 w-10 text-destructive" />
          <p className="mt-3 text-base font-semibold text-destructive">
            Access Denied
          </p>
          <p className="mt-2 max-w-sm text-xs text-muted-foreground">
            {state.message}
          </p>
          <p className="mt-3 max-w-sm text-[11px] text-muted-foreground">
            Ciphertext was not decrypted. Request a grant from the patient, then
            try again.
          </p>
        </div>
      )}

      {state.status === "error" && (
        <div className="flex min-h-[160px] flex-col items-center justify-center rounded-2xl border border-border/60 bg-muted/30 p-6 text-center">
          <AlertTriangle className="h-8 w-8 text-amber-500" />
          <p className="mt-2 text-sm font-medium">{state.message}</p>
          <Button variant="outline" size="sm" className="mt-3" onClick={openSecure}>
            Retry
          </Button>
        </div>
      )}

      {state.status === "ready" && (
        <div className="space-y-3">
          <div className="flex items-center justify-between gap-2">
            <p className="text-xs font-medium text-accent">Decrypted securely</p>
            <Button variant="outline" size="sm" asChild>
              <a href={state.blobUrl} download={state.fileName}>
                <Download className="h-4 w-4" />
                Download
              </a>
            </Button>
          </div>
          <div
            className={cn(
              "overflow-hidden rounded-2xl border border-border/60 bg-background",
              "min-h-[240px]"
            )}
          >
            {state.mimeType.startsWith("image/") ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img
                src={state.blobUrl}
                alt={state.fileName}
                className="mx-auto max-h-[420px] w-auto object-contain p-2"
              />
            ) : state.mimeType === "application/pdf" ? (
              <iframe
                title={state.fileName}
                src={state.blobUrl}
                className="h-[420px] w-full"
              />
            ) : state.mimeType.startsWith("text/") ? (
              <TextPreview url={state.blobUrl} />
            ) : (
              <div className="flex flex-col items-center justify-center gap-3 p-10 text-center">
                <FileText className="h-10 w-10 text-muted-foreground" />
                <p className="text-sm text-muted-foreground">
                  Preview not available for {state.mimeType}. Download the
                  decrypted file instead.
                </p>
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
}

function TextPreview({ url }: { url: string }) {
  const [text, setText] = React.useState("Loading…");
  React.useEffect(() => {
    fetch(url)
      .then((r) => r.text())
      .then(setText)
      .catch(() => setText("Failed to load text"));
  }, [url]);
  return (
    <pre className="max-h-[420px] overflow-auto whitespace-pre-wrap p-4 text-xs">
      {text}
    </pre>
  );
}
