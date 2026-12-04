import type { ListingView } from "@/lib/types";

export const VIEW_COOKIE = "listing_view";

const isView = (v: string | undefined): v is ListingView => v === "item" || v === "lot";

/** URL param wins, then the saved cookie, then the default "item". */
export function parseView(param: string | undefined, cookie: string | undefined): ListingView {
  if (isView(param)) return param;
  if (isView(cookie)) return cookie;
  return "item";
}
