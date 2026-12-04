-- Crave Spidey: run in Supabase > SQL Editor.
-- FIRST create your owner user: Authentication > Users > Add user
-- (email bhanukella78@gmail.com, a NEW strong password, tick "Auto Confirm User").

create table if not exists public.orders (
  order_code text primary key,
  data jsonb not null,
  created_at bigint not null default (extract(epoch from now()) * 1000)::bigint
);
create table if not exists public.app_meta (
  key text primary key,
  value jsonb not null,
  updated_at bigint not null default (extract(epoch from now()) * 1000)::bigint
);
create table if not exists public.owners (
  user_id uuid primary key references auth.users(id) on delete cascade
);

insert into public.owners (user_id)
select id from auth.users where lower(email) = 'bhanukella78@gmail.com'
on conflict do nothing;

alter table public.orders enable row level security;
alter table public.app_meta enable row level security;
alter table public.owners enable row level security;

create or replace function public.is_owner() returns boolean
language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.owners where user_id = auth.uid()) $$;

-- Remove every old policy (including the old "anyone can read/write" ones)
do $$
declare p record;
begin
  for p in select policyname, tablename from pg_policies
           where schemaname = 'public' and tablename in ('orders', 'app_meta', 'owners')
  loop
    execute format('drop policy %I on public.%I', p.policyname, p.tablename);
  end loop;
end $$;

-- The old password hash must not stay in a public table
delete from public.app_meta where key = 'admin_cred';

-- Students can only place new orders
create policy "place order" on public.orders for insert to anon, authenticated
with check (
  data->>'orderCode' = order_code
  and data->>'status' = 'New / Awaiting Call'
  and data->>'mobile' ~ '^[6-9][0-9]{9}$'
  and pg_column_size(data) < 20000
);
-- Only the owner can see, update and delete orders
create policy "owner reads orders" on public.orders for select to authenticated using (public.is_owner());
create policy "owner updates orders" on public.orders for update to authenticated using (public.is_owner()) with check (public.is_owner());
create policy "owner deletes orders" on public.orders for delete to authenticated using (public.is_owner());

-- Everyone reads menus and owner profile, only the owner edits them
create policy "read meta" on public.app_meta for select to anon, authenticated using (key in ('restaurants', 'owner_profile'));
create policy "owner writes meta" on public.app_meta for all to authenticated using (public.is_owner()) with check (public.is_owner());

-- Order tracking by mobile number (no name, address or GPS returned)
create or replace function public.track_orders(p_mobile text) returns setof jsonb
language sql stable security definer set search_path = ''
as $$
  select o.data - 'studentName' - 'hostelRoom' - 'gpsLocation'
  from public.orders o
  where p_mobile ~ '^[6-9][0-9]{9}$' and o.data->>'mobile' = p_mobile
  order by o.created_at desc
  limit 20
$$;
revoke all on function public.track_orders(text) from public;
grant execute on function public.track_orders(text) to anon, authenticated;

grant usage on schema public to anon, authenticated;
grant insert on public.orders to anon, authenticated;
grant select, update, delete on public.orders to authenticated;
grant select on public.app_meta to anon, authenticated;
grant insert, update, delete on public.app_meta to authenticated;

-- Live updates
do $$
declare t text;
begin
  foreach t in array array['orders', 'app_meta'] loop
    if not exists (select 1 from pg_publication_tables
                   where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;
