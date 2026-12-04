import { describe, expect, it } from "vitest";
import { formatCAD, formatCountdown, formatToronto, msRemaining } from "@/lib/format";

describe("formatCAD", () => {
  it("formats whole dollars with thousands separators", () => {
    expect(formatCAD(1250)).toBe("$1,250");
    expect(formatCAD(150)).toBe("$150");
  });
});

describe("formatToronto", () => {
  it("shows winter times in EST", () => {
    expect(formatToronto("2026-12-05T00:30:00Z")).toBe("Dec 4, 2026, 7:30 PM EST");
  });
  it("shows summer times in EDT", () => {
    expect(formatToronto("2026-07-01T16:00:00Z")).toBe("Jul 1, 2026, 12:00 PM EDT");
  });
});

describe("formatCountdown", () => {
  it("shows Ended at or below zero", () => {
    expect(formatCountdown(0)).toBe("Ended");
    expect(formatCountdown(-5)).toBe("Ended");
  });
  it("shows MM:SS under an hour", () => {
    expect(formatCountdown(249_000)).toBe("04:09");
  });
  it("shows hours and minutes under a day", () => {
    expect(formatCountdown(3_900_000)).toBe("1h 05m");
  });
  it("shows days and hours beyond a day", () => {
    expect(formatCountdown(187_200_000)).toBe("2d 04h");
  });
});

describe("msRemaining", () => {
  it("uses the server clock even when the device clock is 10 minutes fast", () => {
    const serverMs = Date.parse("2026-12-04T12:00:00Z");
    const clientNowAtRender = serverMs + 600_000;
    const clientNow = clientNowAtRender + 60_000;
    expect(
      msRemaining("2026-12-04T12:10:00Z", "2026-12-04T12:00:00Z", clientNowAtRender, clientNow),
    ).toBe(540_000);
  });
});
