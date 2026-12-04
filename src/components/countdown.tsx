"use client";

import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { formatCountdown, msRemaining } from "@/lib/format";

interface CountdownProps {
  /** Auction end time (ISO, UTC). */
  endsAt: string;
  /** The database clock when the page was rendered (ISO, UTC). */
  serverNow: string;
  /** Optional prefix, e.g. "Ends in". */
  label?: string;
}

/**
 * Live countdown measured on the server's clock. When it reaches zero it shows
 * "Ended" and refreshes the page once, so ended items drop out of active lists.
 */
export function Countdown({ endsAt, serverNow, label }: CountdownProps) {
  const router = useRouter();
  const [renderedAt] = useState(() => Date.now());
  const [now, setNow] = useState(renderedAt);
  const startedLive = useRef(msRemaining(endsAt, serverNow, renderedAt, renderedAt) > 0);
  const refreshed = useRef(false);

  const ms = msRemaining(endsAt, serverNow, renderedAt, now);

  useEffect(() => {
    if (ms <= 0) return;
    const id = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(id);
  }, [ms <= 0]); // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => {
    // Refresh only when this countdown actually ran out on screen, never in a loop.
    if (ms <= 0 && startedLive.current && !refreshed.current) {
      refreshed.current = true;
      router.refresh();
    }
  }, [ms, router]);

  const text = formatCountdown(ms);
  return (
    <span data-testid="countdown" suppressHydrationWarning>
      {label ? `${label} ${text}` : text}
    </span>
  );
}
