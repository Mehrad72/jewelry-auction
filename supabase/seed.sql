-- Sample data for local development. Times are relative to now(), so after
-- `pnpm db:reset` the auctions are live. Stores and addresses are fictional.
-- Users and photos are added by scripts/seed.ts (needs the Auth and Storage APIs).

create function pg_temp.add_listing(
  p_store bigint, p_lot bigint, p_title text, p_type text,
  p_metal text, p_karat smallint, p_purity text, p_weight numeric, p_length numeric,
  p_size text, p_condition text, p_details text,
  p_starts timestamptz, p_ends timestamptz, p_status public.listing_status,
  p_starting numeric, p_current numeric, p_bids int, p_reserve numeric
) returns bigint language plpgsql as $$
declare
  v_item bigint;
  v_listing bigint;
begin
  insert into public.items (store_id, title, item_type, metal, karat, purity, weight_g, length_mm, size, condition, other_details)
  values (p_store, p_title, p_type, p_metal, p_karat, p_purity, p_weight, p_length, p_size, p_condition, p_details)
  returning id into v_item;

  insert into public.listings (item_id, lot_id, starts_at, ends_at, status, starting_bid, current_bid, bid_count)
  values (v_item, p_lot, p_starts, p_ends, p_status, p_starting, p_current, p_bids)
  returning id into v_listing;

  insert into public.listing_private (listing_id, reserve_cad) values (v_listing, p_reserve);
  return v_listing;
end;
$$;

-- 10:00–18:00 Toronto time, two days after the given instant.
create function pg_temp.pickup_start(p_after timestamptz) returns timestamptz language sql as $$
  select (date_trunc('day', (p_after + interval '2 days') at time zone 'America/Toronto') + interval '10 hours')
         at time zone 'America/Toronto';
$$;

do $$
declare
  t0 timestamptz := date_trunc('minute', now());
  s_ny bigint; s_mi bigint; s_mk bigint;
  lot_a bigint; lot_b bigint; lot_c bigint; lot_d bigint; lot_e bigint;
  live constant public.listing_status := 'live';
begin
  insert into public.stores (name, area) values ('Demo Jewellers North York', 'North York') returning id into s_ny;
  insert into public.stores (name, area) values ('Demo Jewellers Mississauga', 'Mississauga') returning id into s_mi;
  insert into public.stores (name, area) values ('Demo Jewellers Markham', 'Markham') returning id into s_mk;

  insert into public.store_private (store_id, street_address, city, postal_code, phone) values
    (s_ny, '100 Example Avenue, Unit 1', 'Toronto', 'M2N 0A1', '416-555-0101'),
    (s_mi, '200 Sample Street', 'Mississauga', 'L5B 0A2', '905-555-0102'),
    (s_mk, '300 Placeholder Road', 'Markham', 'L3R 0A3', '905-555-0103');

  -- Lot A: North York, ends in ~30 minutes. Two items share an end time (tie-breaker).
  insert into public.lots (reference, title, store_id, pickup_starts_at, pickup_ends_at, status)
  values ('LOT-1001', 'North York December Estate Jewellery', s_ny,
          pg_temp.pickup_start(t0 + interval '33 minutes'),
          pg_temp.pickup_start(t0 + interval '33 minutes') + interval '8 hours', 'published')
  returning id into lot_a;
  perform pg_temp.add_listing(s_ny, lot_a, '14K Yellow Gold Curb Chain', 'Chain', 'Yellow gold', 14::smallint, null, 18.4, 500, null, 'Excellent', null,
    t0 - interval '1 day', t0 + interval '30 minutes', live, 900, 1150, 6, 1300);
  perform pg_temp.add_listing(s_ny, lot_a, '18K White Gold Solitaire Ring', 'Ring', 'White gold', 18::smallint, null, 3.1, null, '6.5', 'Very good', '0.30 ct diamond, not certified',
    t0 - interval '1 day', t0 + interval '31 minutes', live, 700, null, 0, 950);
  perform pg_temp.add_listing(s_ny, lot_a, '10K Yellow Gold Hoop Earrings', 'Earrings', 'Yellow gold', 10::smallint, null, 2.6, null, null, 'Good', null,
    t0 - interval '1 day', t0 + interval '31 minutes', live, 150, 210, 3, 230);
  perform pg_temp.add_listing(s_ny, lot_a, '22K Gold Bangle', 'Bangle', 'Yellow gold', 22::smallint, null, 24.0, null, '2-5/8', 'Excellent', null,
    t0 - interval '1 day', t0 + interval '32 minutes', live, 3200, 3650, 9, 3900);
  perform pg_temp.add_listing(s_ny, lot_a, 'No Photo Test Pendant', 'Pendant', 'Yellow gold', 14::smallint, null, null, null, null, 'Good', null,
    t0 - interval '1 day', t0 + interval '33 minutes', live, 250, null, 0, 320);

  -- Lot B: Mississauga, ends in ~2 hours. Includes one ended and one cancelled listing.
  insert into public.lots (reference, title, store_id, pickup_starts_at, pickup_ends_at, status)
  values ('LOT-1002', 'Mississauga Gold Chains and Bracelets', s_mi,
          pg_temp.pickup_start(t0 + interval '125 minutes'),
          pg_temp.pickup_start(t0 + interval '125 minutes') + interval '8 hours', 'published')
  returning id into lot_b;
  perform pg_temp.add_listing(s_mi, lot_b, '14K Rose Gold Rope Chain', 'Chain', 'Rose gold', 14::smallint, null, 9.8, 450, null, 'Very good', null,
    t0 - interval '1 day', t0 + interval '120 minutes', live, 600, 780, 4, 820);
  perform pg_temp.add_listing(s_mi, lot_b, '18K Yellow Gold Signet Ring', 'Ring', 'Yellow gold', 18::smallint, null, 7.2, null, '10', 'Good', 'Engraving removable',
    t0 - interval '1 day', t0 + interval '121 minutes', live, 900, null, 0, 1250);
  perform pg_temp.add_listing(s_mi, lot_b, '14K White Gold Tennis Bracelet', 'Bracelet', 'White gold', 14::smallint, null, 11.5, 180, null, 'Excellent', 'Lab-grown diamonds',
    t0 - interval '1 day', t0 + interval '122 minutes', live, 1800, 2100, 5, 2400);
  perform pg_temp.add_listing(s_mi, lot_b, '10K Gold Charm Pendant', 'Pendant', 'Yellow gold', 10::smallint, null, 1.9, null, null, null, null,
    t0 - interval '1 day', t0 + interval '123 minutes', live, 150, null, 0, 180);
  perform pg_temp.add_listing(s_mi, lot_b, 'Sterling Silver Cuff', 'Bangle', 'Silver', null, '925 sterling', 32.0, null, null, 'Good', null,
    t0 - interval '1 day', t0 + interval '124 minutes', live, 150, 175, 2, 200);
  perform pg_temp.add_listing(s_mi, lot_b, '18K Two-Tone Watch Chain', 'Chain', 'Two-tone gold', 18::smallint, null, 15.3, 380, null, 'Very good', null,
    t0 - interval '1 day', t0 + interval '125 minutes', live, 1400, null, 0, 1900);
  perform pg_temp.add_listing(s_mi, lot_b, 'Ended Test Bangle', 'Bangle', 'Yellow gold', 14::smallint, null, 12.0, null, null, 'Good', null,
    t0 - interval '1 day', t0 - interval '5 minutes', live, 500, 640, 3, 700);
  perform pg_temp.add_listing(s_mi, lot_b, 'Cancelled Test Ring', 'Ring', 'Yellow gold', 14::smallint, null, 4.0, null, '7', 'Good', null,
    t0 - interval '1 day', t0 + interval '130 minutes', 'cancelled', 400, null, 0, 500);

  -- Lot C: Markham, ends tomorrow. Only 2 active items, plus one that starts in an hour.
  insert into public.lots (reference, title, store_id, pickup_starts_at, pickup_ends_at, status)
  values ('LOT-1003', 'Markham Fine Gold Pieces', s_mk,
          pg_temp.pickup_start(t0 + interval '1 day 2 hours'),
          pg_temp.pickup_start(t0 + interval '1 day 2 hours') + interval '8 hours', 'published')
  returning id into lot_c;
  perform pg_temp.add_listing(s_mk, lot_c, '14K Gold Huggie Earrings', 'Earrings', 'Yellow gold', 14::smallint, null, 3.4, null, null, 'Excellent', null,
    t0 - interval '1 day', t0 + interval '1 day', live, 300, 340, 2, 420);
  perform pg_temp.add_listing(s_mk, lot_c, '18K Gold Cuban Link Bracelet', 'Bracelet', 'Yellow gold', 18::smallint, null, 38.5, 200, null, 'Excellent', null,
    t0 - interval '1 day', t0 + interval '1 day 1 minute', live, 4500, 4600, 1, 4950);
  perform pg_temp.add_listing(s_mk, lot_c, 'Upcoming Test Brooch', 'Brooch', 'Yellow gold', 14::smallint, null, 6.0, null, null, 'Good', null,
    t0 + interval '1 hour', t0 + interval '1 day 2 hours', 'scheduled', 350, null, 0, 450);

  -- Lot D: North York, finished yesterday (shows under Past auctions).
  insert into public.lots (reference, title, store_id, pickup_starts_at, pickup_ends_at, status)
  values ('LOT-0999', 'North York November Clearance', s_ny,
          pg_temp.pickup_start(t0 - interval '1 day'),
          pg_temp.pickup_start(t0 - interval '1 day') + interval '8 hours', 'published')
  returning id into lot_d;
  perform pg_temp.add_listing(s_ny, lot_d, '14K Gold Cross Pendant', 'Pendant', 'Yellow gold', 14::smallint, null, 2.2, null, null, 'Good', null,
    t0 - interval '3 days', t0 - interval '1 day', 'closed', 200, 260, 4, 250);
  perform pg_temp.add_listing(s_ny, lot_d, '10K Gold Stud Earrings', 'Earrings', 'Yellow gold', 10::smallint, null, 1.1, null, null, 'Very good', null,
    t0 - interval '3 days', t0 - interval '1 day', 'closed', 150, 165, 2, 160);
  perform pg_temp.add_listing(s_ny, lot_d, '18K Gold Wedding Band', 'Ring', 'Yellow gold', 18::smallint, null, 4.8, null, '9', 'Good', null,
    t0 - interval '3 days', t0 - interval '1 day', 'closed', 550, 690, 5, 650);

  -- Lot E: draft. Must never appear publicly.
  insert into public.lots (reference, title, store_id, pickup_starts_at, pickup_ends_at, status)
  values ('LOT-1004', 'Draft Lot (not published)', s_mi,
          pg_temp.pickup_start(t0 + interval '2 days'),
          pg_temp.pickup_start(t0 + interval '2 days') + interval '8 hours', 'draft')
  returning id into lot_e;
  perform pg_temp.add_listing(s_mi, lot_e, 'Draft Lot Chain', 'Chain', 'Yellow gold', 14::smallint, null, 8.0, 450, null, 'Good', null,
    t0 - interval '1 day', t0 + interval '2 hours', live, 500, null, 0, 650);
end;
$$;
