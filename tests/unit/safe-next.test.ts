import { describe, expect, it } from "vitest";
import { safeNext } from "@/lib/safe-next";

describe("safeNext", () => {
  it.each(["/items/12", "/lots/3?view=lot"])("keeps same-site path %s", (p) => {
    expect(safeNext(p)).toBe(p);
  });

  it.each([
    null,
    undefined,
    "",
    "https://evil.com",
    "//evil.com",
    "/\\evil.com",
    "javascript:alert(1)",
    "items/12",
    "/items/1\n2",
  ])("falls back to / for %j", (p) => {
    expect(safeNext(p)).toBe("/");
  });

  it("uses a custom fallback", () => {
    expect(safeNext("//evil.com", "/auctions")).toBe("/auctions");
  });
});
