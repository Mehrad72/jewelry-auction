const cad = new Intl.NumberFormat("en-CA", {
  style: "currency",
  currency: "CAD",
  minimumFractionDigits: 0,
  maximumFractionDigits: 0,
});

/** Whole Canadian dollars, e.g. 1250 → "$1,250". */
export function formatCAD(amount: number): string {
  return cad.format(amount);
}

const toronto = new Intl.DateTimeFormat("en-US", {
  timeZone: "America/Toronto",
  month: "short",
  day: "numeric",
  year: "numeric",
  hour: "numeric",
  minute: "2-digit",
  timeZoneName: "short",
});

const ODD_SPACES = new RegExp(`[${String.fromCharCode(0x202f, 0x00a0)}]`, "g");

/** A UTC instant shown in Toronto time, e.g. "Dec 4, 2026, 7:30 PM EST". */
export function formatToronto(iso: string): string {
  // ICU may emit narrow no-break or no-break spaces (U+202F, U+00A0); normalise to plain spaces.
  return toronto.format(new Date(iso)).replace(ODD_SPACES, " ");
}

const pad = (n: number) => String(n).padStart(2, "0");

/** Time left as "MM:SS" (< 1h), "1h 05m" (< 1 day), "2d 04h", or "Ended". */
export function formatCountdown(ms: number): string {
  if (ms <= 0) return "Ended";
  const total = Math.floor(ms / 1000);
  const days = Math.floor(total / 86_400);
  const hours = Math.floor((total % 86_400) / 3_600);
  const minutes = Math.floor((total % 3_600) / 60);
  const seconds = total % 60;
  if (total < 3_600) return `${pad(minutes)}:${pad(seconds)}`;
  if (total < 86_400) return `${hours}h ${pad(minutes)}m`;
  return `${days}d ${pad(hours)}h`;
}

/**
 * Milliseconds until endsAt, measured on the server's clock.
 * The device clock is used only to measure time elapsed since the page rendered.
 */
export function msRemaining(
  endsAtIso: string,
  serverNowIso: string,
  clientNowAtRender: number,
  clientNow: number,
): number {
  const serverNow = Date.parse(serverNowIso) + (clientNow - clientNowAtRender);
  return Date.parse(endsAtIso) - serverNow;
}
