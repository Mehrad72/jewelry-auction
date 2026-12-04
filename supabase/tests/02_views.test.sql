-- Listing views: which items and lots count as active, lot previews, past lots, server clock.
-- now() is fixed inside this transaction, so time comparisons are exact.
begin;
create extension if not exists pgtap with schema extensions;

select plan(14);

-- ---------- fixtures ----------
insert into public.stores (id, name, area) overriding system value values
  (8001, 'View Store', 'North York');

insert into public.lots (id, reference, title, store_id, pickup_starts_at, pickup_ends_at, status)
overriding system value values
  (8001, 'V-P', 'Lot P', 8001, now() + interval '2 days', now() + interval '3 days', 'published'),
  (8002, 'V-D', 'Lot D (draft)', 8001, now() + interval '2 days', now() + interval '3 days', 'draft'),
  (8003, 'V-X', 'Lot X (finished)', 8001, now() + interval '2 days', now() + interval '3 days', 'published');

insert into public.items (id, store_id, title, item_type) overriding system value values
  (8001, 8001, 'P1', 'Ring'), (8002, 8001, 'P2', 'Ring'), (8003, 8001, 'P3', 'Chain'),
  (8004, 8001, 'P4 ended', 'Ring'), (8005, 8001, 'P5 cancelled', 'Ring'), (8006, 8001, 'P6 upcoming', 'Ring'),
  (8007, 8001, 'D1 draft', 'Ring'), (8008, 8001, 'X1 ended', 'Ring'), (8009, 8001, 'X2 ended', 'Ring');

insert into public.item_photos (item_id, storage_path, position) values
  (8001, 'p1-0.png', 0), (8001, 'p1-1.png', 1), (8002, 'p2-0.png', 0), (8003, 'p3-0.png', 0),
  (8004, 'p4-0.png', 0), (8005, 'p5-0.png', 0), (8006, 'p6-0.png', 0), (8007, 'd1-0.png', 0);

insert into public.listings (id, item_id, lot_id, starts_at, ends_at, status, starting_bid)
overriding system value values
  (8001, 8001, 8001, now() - interval '1 hour', now() + interval '10 min', 'live', 100),
  (8002, 8002, 8001, now() - interval '1 hour', now() + interval '10 min', 'live', 100),
  (8003, 8003, 8001, now() - interval '1 hour', now() + interval '20 min', 'live', 100),
  (8004, 8004, 8001, now() - interval '1 hour', now() - interval '1 min', 'live', 100),
  (8005, 8005, 8001, now() - interval '1 hour', now() + interval '5 min', 'cancelled', 100),
  (8006, 8006, 8001, now() + interval '1 hour', now() + interval '2 hours', 'scheduled', 100),
  (8007, 8007, 8002, now() - interval '1 hour', now() + interval '10 min', 'live', 100),
  (8008, 8008, 8003, now() - interval '2 days', now() - interval '1 day', 'live', 100),
  (8009, 8009, 8003, now() - interval '2 days', now() - interval '1 day', 'closed', 100);

-- ---------- active_listings ----------
select set_eq(
  'select listing_id from public.active_listings where lot_id = 8001',
  array[8001, 8002, 8003]::bigint[],
  'only live-window, non-cancelled listings of lot P are active');
select is((select count(*) from public.active_listings where lot_id = 8002), 0::bigint,
  'listings in draft lots are never active');
select is((select primary_photo_path from public.active_listings where listing_id = 8001), 'p1-0.png',
  'primary photo is position 0');
select is((select store_area from public.active_listings where listing_id = 8001), 'North York',
  'active listings carry the store area');

-- ---------- active_lots ----------
select is((select first_ends_at from public.active_lots where lot_id = 8001), now() + interval '10 min',
  'first_ends_at is the earliest active end time');
select is((select active_item_count from public.active_lots where lot_id = 8001), 3::bigint,
  'active_item_count counts only active listings');
select ok((select jsonb_array_length(preview_items) <= 4 from public.active_lots where lot_id = 8001),
  'at most 4 previews');
select is(
  (select array_agg((p ->> 'item_id')::bigint order by (p ->> 'item_id')::bigint)
   from public.active_lots, jsonb_array_elements(preview_items) p where lot_id = 8001),
  array[8001, 8002, 8003]::bigint[],
  'previews are the lot''s own active items, each once');
select is(
  (select preview_items -> 0 ->> 'photo_path' from public.active_lots where lot_id = 8001), 'p1-0.png',
  'previews use each item''s primary photo, soonest ending first');
select is((select count(*) from public.active_lots where lot_id in (8002, 8003)), 0::bigint,
  'draft and finished lots are not active');

-- ---------- past_lots ----------
select is((select count(*) from public.past_lots where lot_id = 8003), 1::bigint,
  'a published lot whose listings have all ended is past');
select is((select count(*) from public.past_lots where lot_id = 8001), 0::bigint,
  'a lot with active or upcoming listings is not past');

-- ---------- server_now ----------
select ok(public.server_now() = now(), 'server_now returns the database clock');

-- ---------- anon sees the same through RLS ----------
set local role anon;
select is((select count(*) from public.active_listings where lot_id = 8001), 3::bigint,
  'anon reads active listings through the views');
reset role;

select * from finish();
rollback;
