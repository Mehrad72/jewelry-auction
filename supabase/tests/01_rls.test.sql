-- Access rules: what anonymous visitors, buyers and admins can see and change.
begin;
create extension if not exists pgtap with schema extensions;

select plan(25);

-- ---------- fixtures (as postgres, bypasses RLS) ----------
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-0000000000a1', 'admin@test.local', '{"full_name":"Test Admin"}'),
  ('00000000-0000-0000-0000-0000000000b1', 'buyer@test.local', '{"full_name":"Test Buyer"}');
update public.profiles set role = 'admin' where id = '00000000-0000-0000-0000-0000000000a1';

insert into public.stores (id, name, area) overriding system value values
  (9001, 'Test Store', 'North York'),
  (9002, 'Other Store', 'Markham');
insert into public.store_private (store_id, street_address, city, postal_code, phone) values
  (9001, '1 Secret St', 'Toronto', 'M1M 1M1', '416-000-0000');

insert into public.lots (id, reference, title, store_id, pickup_starts_at, pickup_ends_at, status)
overriding system value values
  (9001, 'T-PUB', 'Published lot', 9001, now() + interval '2 days', now() + interval '3 days', 'published'),
  (9002, 'T-DRAFT', 'Draft lot', 9001, now() + interval '2 days', now() + interval '3 days', 'draft');

insert into public.items (id, store_id, title, item_type) overriding system value values
  (9001, 9001, 'Published item', 'Ring'),
  (9002, 9001, 'Draft item', 'Ring'),
  (9003, 9002, 'Other store item', 'Ring');
insert into public.item_photos (item_id, storage_path, position) values
  (9001, 'items/9001/0.png', 0),
  (9002, 'items/9002/0.png', 0);

insert into public.listings (id, item_id, lot_id, starts_at, ends_at, starting_bid)
overriding system value values
  (9001, 9001, 9001, now() - interval '1 hour', now() + interval '1 hour', 100),
  (9002, 9002, 9002, now() - interval '1 hour', now() + interval '1 hour', 100);
insert into public.listing_private (listing_id, reserve_cad) values (9001, 500);

-- ---------- database rules ----------
select is(
  (select full_name from public.profiles where id = '00000000-0000-0000-0000-0000000000b1'),
  'Test Buyer', 'sign-up creates a profile with the full name');
select is(
  (select role::text from public.profiles where id = '00000000-0000-0000-0000-0000000000b1'),
  'buyer', 'new profiles default to buyer');
select throws_ok(
  $$insert into public.listings (item_id, lot_id, starts_at, ends_at, starting_bid)
    values (9003, 9001, now(), now() + interval '1 hour', 100)$$,
  '23514', null, 'an item cannot be listed in another store''s lot');
select is(
  (select original_ends_at from public.listings where id = 9001),
  (select ends_at from public.listings where id = 9001),
  'original_ends_at defaults to ends_at');
select is(
  (select public from storage.buckets where id = 'item-photos'), true,
  'item-photos bucket exists and is public');

-- ---------- anonymous visitor ----------
set local role anon;
select is((select count(*) from public.store_private), 0::bigint, 'anon cannot read street addresses');
select is((select count(*) from public.listing_private), 0::bigint, 'anon cannot read reserves');
select is((select count(*) from public.profiles), 0::bigint, 'anon cannot read profiles');
select is((select count(*) from public.stores where id in (9001, 9002)), 2::bigint, 'anon can read stores');
select is((select count(*) from public.lots where id = 9001), 1::bigint, 'anon can read a published lot');
select is((select count(*) from public.lots where status = 'draft'), 0::bigint, 'anon cannot see draft lots');
select is((select count(*) from public.items where id = 9001), 1::bigint, 'anon can read items in published lots');
select is((select count(*) from public.items where id = 9002), 0::bigint, 'anon cannot read items only in draft lots');
select is((select count(*) from public.item_photos where item_id = 9002), 0::bigint, 'anon cannot read photos of draft items');
select is((select count(*) from public.listings where id = 9002), 0::bigint, 'anon cannot read listings in draft lots');
select throws_ok(
  $$insert into public.lots (reference, title, store_id, pickup_starts_at, pickup_ends_at)
    values ('X', 'X', 9001, now(), now() + interval '1 day')$$,
  '42501', null, 'anon cannot create lots');
reset role;

-- ---------- logged-in buyer ----------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-0000000000b1","role":"authenticated"}', true);
select is((select count(*) from public.store_private), 0::bigint, 'buyer cannot read street addresses');
select is((select count(*) from public.listing_private), 0::bigint, 'buyer cannot read reserves');
select results_eq('select id from public.profiles',
  $$values ('00000000-0000-0000-0000-0000000000b1'::uuid)$$, 'buyer sees only their own profile');
-- These updates must silently affect no rows; checked below as postgres.
update public.listings set current_bid = 999 where id = 9001;
update public.profiles set role = 'admin' where id = '00000000-0000-0000-0000-0000000000b1';
reset role;
select is(
  (select role::text from public.profiles where id = '00000000-0000-0000-0000-0000000000b1'),
  'buyer', 'buyer cannot make themselves an admin');

-- ---------- admin ----------
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-0000000000a1","role":"authenticated"}', true);
select is((select count(*) from public.store_private where store_id = 9001), 1::bigint, 'admin can read street addresses');
select is((select count(*) from public.listing_private where listing_id = 9001), 1::bigint, 'admin can read reserves');
select is((select count(*) from public.lots where id = 9002), 1::bigint, 'admin can see draft lots');
select lives_ok(
  $$insert into public.stores (name, area) values ('Admin Store', 'Vaughan')$$, 'admin can create stores');
reset role;

select is(
  (select current_bid from public.listings where id = 9001), null::numeric,
  'buyer cannot change a listing');

select * from finish();
rollback;
