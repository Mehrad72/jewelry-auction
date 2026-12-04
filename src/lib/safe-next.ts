// A path on this site: starts with "/", second char is not "/" or "\" (protocol-relative),
// and contains no control characters.
const SAME_SITE_PATH = /^\/(?![/\\])[^\u0000-\u001f\u007f]*$/;

/** Returns `next` only if it is a path on this site; otherwise `fallback`. Prevents open redirects. */
export function safeNext(next: string | null | undefined, fallback = "/"): string {
  return next && SAME_SITE_PATH.test(next) ? next : fallback;
}
