"use client";

import { useEffect, useState } from "react";

/** Brief skeleton delay so data-driven UI shows loading states. */
export function useSimulatedLoading(ms = 650) {
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const t = window.setTimeout(() => setLoading(false), ms);
    return () => window.clearTimeout(t);
  }, [ms]);

  return loading;
}
