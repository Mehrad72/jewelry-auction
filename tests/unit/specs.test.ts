import { describe, expect, it } from "vitest";
import { specRows } from "@/lib/specs";
import type { ItemSpecs } from "@/lib/types";

const base: ItemSpecs = {
  title: "Ring",
  itemType: "Ring",
  metal: null,
  karat: null,
  purity: null,
  weightG: null,
  lengthMm: null,
  size: null,
  condition: null,
  otherDetails: null,
};
const value = (item: Partial<ItemSpecs>, label: string) =>
  specRows({ ...base, ...item }).find((r) => r.label === label)?.value;

describe("specRows", () => {
  it("uses the spec's labels in order", () => {
    const rows = specRows({
      ...base,
      metal: "Yellow gold",
      karat: 14,
      weightG: 5.2,
      lengthMm: 450,
      size: "7",
      condition: "Excellent",
      otherDetails: "Box clasp",
    });
    expect(rows.map((r) => r.label)).toEqual([
      "Item type",
      "Material / purity",
      "Weight",
      "Length / size",
      "Condition",
      "Other details",
    ]);
  });
  it("combines metal and karat", () => {
    expect(value({ metal: "Yellow gold", karat: 14 }, "Material / purity")).toBe("Yellow gold, 14K");
  });
  it("uses purity text when there is no karat", () => {
    expect(value({ metal: "Silver", purity: "925 sterling" }, "Material / purity")).toBe(
      "Silver, 925 sterling",
    );
  });
  it("formats weight in grams", () => {
    expect(value({ weightG: 5.2 }, "Weight")).toBe("5.2 g");
  });
  it("formats length and size", () => {
    expect(value({ lengthMm: 450 }, "Length / size")).toBe("450 mm");
    expect(value({ size: "7" }, "Length / size")).toBe("Size 7");
    expect(value({ lengthMm: 450, size: "7" }, "Length / size")).toBe("450 mm · Size 7");
  });
  it("omits fields that were not provided", () => {
    expect(specRows(base)).toEqual([{ label: "Item type", value: "Ring" }]);
  });
});
