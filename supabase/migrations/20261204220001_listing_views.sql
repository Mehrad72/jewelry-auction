-- Read models for the public pages. security_invoker = true makes every view
-- respect the row-level security of the tables underneath.
-- "Active" = published lot, listing scheduled/live, and starts_at <= now() < ends_at (database clock).

create view public.active_listings with (security_invoker = true) as
select
  li.id as listing_id,
  li.item_id,
  li.lot_id,
  l.reference as lot_reference,
  i.title,
  i.item_type,
  li.starting_bid,
  li.current_bid,
  li.bid_count,
  li.ends_at,
  s.area as store_area,
  (
    select p.storage_path from public.item_photos p
    where p.item_id = li.item_id
    order by p.position
    limit 1
  ) as primary_photo_path
from public.listings li
join public.lots l on l.id = li.lot_id
join public.items i on i.id = li.item_id
join public.stores s on s.id = l.store_id
where l.status = 'published'
  and li.status in ('scheduled', 'live')
  and li.starts_at <= now()
  and now() < li.ends_at;

create view public.active_lots with (security_invoker = true) as
select
  l.id as lot_id,
  l.reference,
  l.title,
  s.area as store_area,
  min(a.ends_at) as first_ends_at,
  count(*) as active_item_count,
  (
    -- Up to 4 different items from this lot, soonest ending first.
    select coalesce(
      jsonb_agg(
        jsonb_build_object('item_id', x.item_id, 'photo_path', x.primary_photo_path)
        order by x.ends_at, x.item_id
      ),
      '[]'::jsonb
    )
    from (
      select d.item_id, d.primary_photo_path, d.ends_at
      from (
        select distinct on (a2.item_id) a2.item_id, a2.primary_photo_path, a2.ends_at
        from public.active_listings a2
        where a2.lot_id = l.id
        order by a2.item_id, a2.ends_at
      ) d
      order by d.ends_at, d.item_id
      limit 4
    ) x
  ) as preview_items
from public.lots l
join public.stores s on s.id = l.store_id
join public.active_listings a on a.lot_id = l.id
group by l.id, s.area;

create view public.past_lots with (security_invoker = true) as
select
  l.id as lot_id,
  l.reference,
  l.title,
  s.area as store_area,
  max(li.ends_at) as last_ended_at
from public.lots l
join public.stores s on s.id = l.store_id
join public.listings li on li.lot_id = l.id and li.status <> 'cancelled'
where l.status = 'published'
group by l.id, s.area
having bool_and(li.ends_at <= now());

grant select on public.active_listings, public.active_lots, public.past_lots to anon, authenticated;

-- The database clock, so countdowns in the browser match the server.
create function public.server_now()
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select now();
$$;

grant execute on function public.server_now() to anon, authenticated;
