/** Public URL of a photo in the item-photos storage bucket. */
export function photoUrl(path: string): string {
  return `${process.env.NEXT_PUBLIC_SUPABASE_URL}/storage/v1/object/public/item-photos/${path}`;
}
