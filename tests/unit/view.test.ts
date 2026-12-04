import { describe, expect, it } from "vitest";
import { parseView, VIEW_COOKIE } from "@/lib/view";

describe("parseView", () => {
  it("defaults to item", () => expect(parseView(undefined, undefined)).toBe("item"));
  it("uses the URL param", () => expect(parseView("lot", undefined)).toBe("lot"));
  it("falls back to the cookie", () => expect(parseView(undefined, "lot")).toBe("lot"));
  it("prefers the URL over the cookie", () => expect(parseView("item", "lot")).toBe("item"));
  it("ignores bad values", () => expect(parseView("bogus", "bogus")).toBe("item"));
  it("names the cookie listing_view", () => expect(VIEW_COOKIE).toBe("listing_view"));
});
