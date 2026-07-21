"use client";

import * as React from "react";
import { useReducedMotion } from "framer-motion";

type MeshNode = {
  x: number;
  y: number;
  vx: number;
  vy: number;
  r: number;
  pulse: number;
};

/**
 * Full-viewport animated blockchain mesh — nodes, links, packets, hex grid.
 * Canvas for 60fps without DOM thrash. Pauses when reduced-motion / hidden.
 */
export function BlockchainBg({ className }: { className?: string }) {
  const canvasRef = React.useRef<HTMLCanvasElement>(null);
  const reduce = useReducedMotion();

  React.useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas || reduce) return;

    const ctx = canvas.getContext("2d");
    if (!ctx) return;

    let raf = 0;
    let nodes: MeshNode[] = [];
    let w = 0;
    let h = 0;
    let t = 0;
    let running = true;

    const resize = () => {
      const dpr = Math.min(window.devicePixelRatio || 1, 2);
      w = window.innerWidth;
      h = window.innerHeight;
      canvas.width = w * dpr;
      canvas.height = h * dpr;
      canvas.style.width = w + "px";
      canvas.style.height = h + "px";
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

      const count = Math.min(48, Math.floor((w * h) / 28000));
      nodes = [];
      for (let i = 0; i < count; i++) {
        nodes.push({
          x: Math.random() * w,
          y: Math.random() * h,
          vx: (Math.random() - 0.5) * 0.35,
          vy: (Math.random() - 0.5) * 0.35,
          r: 1.5 + Math.random() * 2.2,
          pulse: Math.random() * Math.PI * 2,
        });
      }
    };

    const drawHexGrid = () => {
      const size = 36;
      ctx.strokeStyle = "rgba(59, 130, 246, 0.04)";
      ctx.lineWidth = 1;
      const hStep = size * Math.sqrt(3);
      for (let y = -size; y < h + size; y += hStep * 0.75) {
        const row = Math.floor(y / (hStep * 0.75));
        const offset = row % 2 === 0 ? 0 : size * 0.75;
        for (let x = -size; x < w + size; x += size * 1.5) {
          const cx = x + offset;
          const cy = y;
          ctx.beginPath();
          for (let i = 0; i < 6; i++) {
            const a = (Math.PI / 3) * i - Math.PI / 6;
            const px = cx + size * 0.45 * Math.cos(a);
            const py = cy + size * 0.45 * Math.sin(a);
            if (i === 0) ctx.moveTo(px, py);
            else ctx.lineTo(px, py);
          }
          ctx.closePath();
          ctx.stroke();
        }
      }
    };

    const step = () => {
      if (!running) return;
      t += 0.016;
      ctx.clearRect(0, 0, w, h);
      drawHexGrid();

      const g1 = ctx.createRadialGradient(
        w * 0.2,
        h * 0.25,
        0,
        w * 0.2,
        h * 0.25,
        w * 0.45
      );
      g1.addColorStop(0, "rgba(11, 95, 255, 0.12)");
      g1.addColorStop(1, "transparent");
      ctx.fillStyle = g1;
      ctx.fillRect(0, 0, w, h);

      const g2 = ctx.createRadialGradient(
        w * 0.8,
        h * 0.7,
        0,
        w * 0.8,
        h * 0.7,
        w * 0.4
      );
      g2.addColorStop(0, "rgba(0, 194, 168, 0.1)");
      g2.addColorStop(1, "transparent");
      ctx.fillStyle = g2;
      ctx.fillRect(0, 0, w, h);

      for (let n = 0; n < nodes.length; n++) {
        const node = nodes[n];
        if (!node) continue;
        node.x += node.vx;
        node.y += node.vy;
        node.pulse += 0.03;
        if (node.x < 0 || node.x > w) node.vx *= -1;
        if (node.y < 0 || node.y > h) node.vy *= -1;
      }

      const maxDist = Math.min(160, w * 0.14);
      for (let i = 0; i < nodes.length; i++) {
        for (let j = i + 1; j < nodes.length; j++) {
          const a = nodes[i];
          const b = nodes[j];
          if (!a || !b) continue;
          const dx = a.x - b.x;
          const dy = a.y - b.y;
          const d = Math.hypot(dx, dy);
          if (d < maxDist) {
            const alpha = (1 - d / maxDist) * 0.35;
            ctx.strokeStyle = "rgba(56, 189, 248, " + alpha + ")";
            ctx.lineWidth = 1;
            ctx.beginPath();
            ctx.moveTo(a.x, a.y);
            ctx.lineTo(b.x, b.y);
            ctx.stroke();

            if (d < maxDist * 0.55 && (i + j) % 5 === 0) {
              const p = (Math.sin(t * 1.2 + i * 0.7) + 1) / 2;
              const px = a.x + (b.x - a.x) * p;
              const py = a.y + (b.y - a.y) * p;
              ctx.fillStyle = "rgba(45, 212, 191, 0.9)";
              ctx.beginPath();
              ctx.arc(px, py, 1.8, 0, Math.PI * 2);
              ctx.fill();
            }
          }
        }
      }

      for (let n = 0; n < nodes.length; n++) {
        const node = nodes[n];
        if (!node) continue;
        const glow = 0.45 + 0.35 * Math.sin(node.pulse);
        ctx.fillStyle =
          "rgba(96, 165, 250, " + (0.5 + glow * 0.3) + ")";
        ctx.beginPath();
        ctx.arc(node.x, node.y, node.r, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = "rgba(45, 212, 191, " + 0.25 * glow + ")";
        ctx.lineWidth = 1.5;
        ctx.beginPath();
        ctx.arc(node.x, node.y, node.r + 3 + glow * 2, 0, Math.PI * 2);
        ctx.stroke();
      }

      ctx.font = "10px ui-monospace, SFMono-Regular, Menlo, monospace";
      for (let i = 0; i < 8; i++) {
        const x = ((t * 12 + i * 137) % (w + 80)) - 40;
        const y = 40 + ((i * 97) % (h - 80));
        const seed = 439041101 ^ (i * 99991 + Math.floor(t * 3));
        const hex = (seed >>> 0).toString(16).slice(0, 8);
        ctx.fillStyle =
          "rgba(148, 163, 184, " + (0.08 + (i % 3) * 0.03) + ")";
        ctx.fillText("0x" + hex, x, y);
      }

      raf = requestAnimationFrame(step);
    };

    const onVis = () => {
      if (document.hidden) {
        running = false;
        cancelAnimationFrame(raf);
      } else {
        running = true;
        raf = requestAnimationFrame(step);
      }
    };

    resize();
    window.addEventListener("resize", resize);
    document.addEventListener("visibilitychange", onVis);
    raf = requestAnimationFrame(step);

    return () => {
      running = false;
      cancelAnimationFrame(raf);
      window.removeEventListener("resize", resize);
      document.removeEventListener("visibilitychange", onVis);
    };
  }, [reduce]);

  const rootClass =
    className ||
    "pointer-events-none fixed inset-0 -z-10 overflow-hidden";

  return (
    <div aria-hidden className={rootClass}>
      <div className="absolute inset-0 bg-[#030712]" />
      <div className="absolute inset-0 bg-[radial-gradient(ellipse_at_top,_rgba(11,95,255,0.15),_transparent_55%)]" />
      <div className="absolute inset-0 bg-[radial-gradient(ellipse_at_bottom_right,_rgba(0,194,168,0.1),_transparent_50%)]" />
      {reduce ? (
        <div
          className="absolute inset-0 opacity-30"
          style={{
            backgroundImage:
              "linear-gradient(rgba(59,130,246,0.08) 1px, transparent 1px), linear-gradient(90deg, rgba(59,130,246,0.08) 1px, transparent 1px)",
            backgroundSize: "48px 48px",
          }}
        />
      ) : (
        <canvas ref={canvasRef} className="absolute inset-0 h-full w-full" />
      )}
      <div className="chain-scanlines absolute inset-0 opacity-[0.04]" />
      <div className="pointer-events-none absolute inset-0 bg-gradient-to-b from-transparent via-transparent to-[#030712]" />
    </div>
  );
}
