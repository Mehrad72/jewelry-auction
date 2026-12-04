export type ListingView = "item" | "lot";

export interface ActiveListing {
  listingId: number;
  itemId: number;
  lotId: number;
  lotReference: string;
  title: string;
  itemType: string;
  startingBid: number;
  currentBid: number | null;
  bidCount: number;
  endsAt: string;
  storeArea: string;
  primaryPhotoPath: string | null;
}

export interface ActiveLot {
  lotId: number;
  reference: string;
  title: string;
  storeArea: string;
  firstEndsAt: string;
  activeItemCount: number;
  previews: { itemId: number; photoPath: string | null }[];
}

export interface PastLot {
  lotId: number;
  reference: string;
  title: string;
  storeArea: string;
  lastEndedAt: string;
}

export interface ItemSpecs {
  title: string;
  itemType: string;
  metal: string | null;
  karat: number | null;
  purity: string | null;
  weightG: number | null;
  lengthMm: number | null;
  size: string | null;
  condition: string | null;
  otherDetails: string | null;
}

export interface LotSummary {
  lotId: number;
  reference: string;
  title: string;
  storeArea: string;
  pickupStartsAt: string;
  pickupEndsAt: string;
  pickupNotes: string | null;
  fulfillment: "pickup_only";
}

export interface ListingDetail {
  listingId: number;
  itemId: number;
  startsAt: string;
  endsAt: string;
  startingBid: number;
  currentBid: number | null;
  bidCount: number;
  isActive: boolean;
  item: ItemSpecs;
  photoPaths: string[];
  lot: LotSummary;
}

export interface LotListing {
  listingId: number;
  itemId: number;
  title: string;
  endsAt: string;
  startingBid: number;
  currentBid: number | null;
  primaryPhotoPath: string | null;
  isActive: boolean;
}

export interface LotDetail extends LotSummary {
  firstEndsAt: string | null;
  listings: LotListing[];
}
