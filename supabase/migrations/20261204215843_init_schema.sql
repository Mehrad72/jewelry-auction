-- Week 1 schema: people, stores, lots, items, photos, listings.
-- Private data (street address, reserve) lives in admin-only tables.

-- ---------- types ----------
create type public.user_role as enum ('buyer', 'admin');
create type public.lot_status as enum ('draft', 'published', 'cancelled');
create type public.listing_status as enum ('scheduled', 'live', 'closed', 'cancelled');
create type public.fulfillment_type as enum ('pickup_only');

-- ---------- tables ----------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text,
  phone text,
  role public.user_role not null default 'buyer',
  banned_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.stores (
  id bigint generated always as identity primary key,
  name text not null,
  area text not null,
  created_at timestamptz not null default now()
);

create table public.store_private (
  store_id bigint primary key references public.stores (id) on delete cascade,
  street_address text not null,
  city text not null,
  postal_code text,
  phone text
);

create table public.lots (
  id bigint generated always as identity primary key,
  reference text not null unique,
  title text not null,
  store_id bigint not null references public.stores (id),
  pickup_starts_at timestamptz not null,
  pickup_ends_at timestamptz not null,
  pickup_notes text,
  fulfillment public.fulfillment_type not null default 'pickup_only',
  status public.lot_status not null default 'draft',
  created_at timestamptz not null default now(),
  constraint lots_pickup_window check (pickup_ends_at > pickup_starts_at)
);
create index lots_store_id_idx on public.lots (store_id);

create table public.items (
  id bigint generated always as identity primary key,
  store_id bigint not null references public.stores (id),
  title text not null,
  item_type text not null,
  metal text,
  karat smallint check (karat between 1 and 24),
  purity text,
  weight_g numeric(8, 2) check (weight_g > 0),
  length_mm numeric(8, 1) check (length_mm > 0),
  size text,
  condition text,
  other_details text,
  created_at timestamptz not null default now()
);
create index items_store_id_idx on public.items (store_id);

create table public.item_photos (
  id bigint generated always as identity primary key,
  item_id bigint not null references public.items (id) on delete cascade,
  storage_path text not null,
  position smallint not null check (position >= 0),
  unique (item_id, position)
);

create table public.listings (
  id bigint generated always as identity primary key,
  item_id bigint not null references public.items (id),
  lot_id bigint not null references public.lots (id),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  original_ends_at timestamptz not null,
  status public.listing_status not null default 'scheduled',
  starting_bid numeric(10, 2) not null check (starting_bid > 0),
  current_bid numeric(10, 2) check (current_bid > 0),
  bid_count int not null default 0 check (bid_count >= 0),
  created_at timestamptz not null default now(),
  constraint listings_time_window check (ends_at > starts_at)
);
create index listings_lot_id_idx on public.listings (lot_id);
create index listings_item_id_idx on public.listings (item_id);
create index listings_ends_at_idx on public.listings (ends_at, item_id);

create table public.listing_private (
  listing_id bigint primary key references public.listings (id) on delete cascade,
  reserve_cad numeric(10, 2) not null check (reserve_cad > 0)
);

-- ---------- functions & triggers ----------
create function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = (select auth.uid()) and role = 'admin'
  );
$$;

create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, new.raw_user_meta_data ->> 'full_name');
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create function public.listings_before_write()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if (select store_id from public.items where id = new.item_id)
     is distinct from (select store_id from public.lots where id = new.lot_id) then
    raise exception 'Item % does not belong to the store of lot %', new.item_id, new.lot_id
      using errcode = 'check_violation';
  end if;
  if tg_op = 'INSERT' then
    new.original_ends_at := coalesce(new.original_ends_at, new.ends_at);
  end if;
  return new;
end;
$$;

create trigger listings_before_write
  before insert or update on public.listings
  for each row execute function public.listings_before_write();

-- ---------- row-level security ----------
alter table public.profiles enable row level security;
alter table public.stores enable row level security;
alter table public.store_private enable row level security;
alter table public.lots enable row level security;
alter table public.items enable row level security;
alter table public.item_photos enable row level security;
alter table public.listings enable row level security;
alter table public.listing_private enable row level security;

-- Public reads
create policy "stores are public" on public.stores
  for select using (true);

create policy "published lots are public" on public.lots
  for select using (status = 'published');

create policy "listings in published lots are public" on public.listings
  for select using (
    exists (select 1 from public.lots l where l.id = lot_id and l.status = 'published')
  );

create policy "items in published lots are public" on public.items
  for select using (
    exists (
      select 1 from public.listings li
      join public.lots l on l.id = li.lot_id
      where li.item_id = items.id and l.status = 'published'
    )
  );

create policy "photos of public items are public" on public.item_photos
  for select using (
    exists (
      select 1 from public.listings li
      join public.lots l on l.id = li.lot_id
      where li.item_id = item_photos.item_id and l.status = 'published'
    )
  );

create policy "users read their own profile" on public.profiles
  for select to authenticated using (id = (select auth.uid()));

-- Admins: everything
create policy "admins manage profiles" on public.profiles
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admins manage stores" on public.stores
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admins manage store_private" on public.store_private
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admins manage lots" on public.lots
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admins manage items" on public.items
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admins manage item_photos" on public.item_photos
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admins manage listings" on public.listings
  for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admins manage listing_private" on public.listing_private
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- ---------- storage ----------
insert into storage.buckets (id, name, public)
values ('item-photos', 'item-photos', true)
on conflict (id) do nothing;

create policy "admins upload item photos" on storage.objects
  for insert to authenticated with check (bucket_id = 'item-photos' and public.is_admin());
create policy "admins update item photos" on storage.objects
  for update to authenticated using (bucket_id = 'item-photos' and public.is_admin());
create policy "admins delete item photos" on storage.objects
  for delete to authenticated using (bucket_id = 'item-photos' and public.is_admin());
