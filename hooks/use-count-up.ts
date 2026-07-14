"use client";

import { useEffect, useState } from "react";
import { animate, useInView } from "framer-motion";
import type { RefObject } from "react";

/**
 * Animates a number from 0 to `target` when `ref` enters the viewport.
 * Returns a display string (rounded integer by default).
 */
export function useCountUp(
  ref: RefObject<Element | null>,
  target: number,
  options?: { duration?: number; decimals?: number }
) {
  const { duration = 1.6, decimals = 0 } = options ?? {};
  const isInView = useInView(ref, { once: true, amount: 0.4 });
  const [display, setDisplay] = useState("0");

  useEffect(() => {
    if (!isInView) return;

    const controls = animate(0, target, {
      duration,
      ease: [0.22, 1, 0.36, 1],
      onUpdate: (v) => {
        setDisplay(
          decimals > 0
            ? v.toFixed(decimals)
            : Math.round(v).toLocaleString("en-US")
        );
      },
    });

    return () => controls.stop();
  }, [isInView, target, duration, decimals]);

  return display;
}
