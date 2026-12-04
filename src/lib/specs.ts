import type { ItemSpecs } from "@/lib/types";

const join = (parts: (string | null)[], sep: string) => {
  const kept = parts.filter((p): p is string => !!p);
  return kept.length ? kept.join(sep) : null;
};

/** Spec table rows for the item page. Fields that were not provided are omitted. */
export function specRows(item: ItemSpecs): { label: string; value: string }[] {
  const rows: { label: string; value: string | null }[] = [
    { label: "Item type", value: item.itemType },
    {
      label: "Material / purity",
      value: join([item.metal, item.karat != null ? `${item.karat}K` : item.purity], ", "),
    },
    { label: "Weight", value: item.weightG != null ? `${item.weightG} g` : null },
    {
      label: "Length / size",
      value: join(
        [item.lengthMm != null ? `${item.lengthMm} mm` : null, item.size ? `Size ${item.size}` : null],
        " · ",
      ),
    },
    { label: "Condition", value: item.condition },
    { label: "Other details", value: item.otherDetails },
  ];
  return rows.filter((r): r is { label: string; value: string } => !!r.value);
}
