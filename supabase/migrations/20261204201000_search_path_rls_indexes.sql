-- Search path, row level security, city, and the indexes the match
-- queries use. Does not change the 13-table shape from the spec.
-- Apply after 20261204180000_homizi_schema.sql. Do not put secrets here.

-- ---------------------------------------------------------------------------
-- set_updated_at: pin search_path so the advisor stops flagging it.
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = pg_catalog.now();
  return new;
end;
$$;

revoke all on function public.set_updated_at() from public, anon;
grant execute on function public.set_updated_at() to authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Same-city matching needs a city on every home and on flatmate profiles.
-- Existing rows (and inserts that omit the column) stay Ahmedabad.
-- ---------------------------------------------------------------------------
alter table public.owner_listings
  add column if not exists city text not null default 'Ahmedabad';
alter table public.broker_listings
  add column if not exists city text not null default 'Ahmedabad';
alter table public.pg_listings
  add column if not exists city text not null default 'Ahmedabad';
alter table public.tenant_flatmate_profiles
  add column if not exists city text not null default 'Ahmedabad';

alter table public.owner_listings
  drop constraint if exists owner_listings_city_ok;
alter table public.owner_listings
  add constraint owner_listings_city_ok check (char_length(btrim(city)) > 0);
alter table public.broker_listings
  drop constraint if exists broker_listings_city_ok;
alter table public.broker_listings
  add constraint broker_listings_city_ok check (char_length(btrim(city)) > 0);
alter table public.pg_listings
  drop constraint if exists pg_listings_city_ok;
alter table public.pg_listings
  add constraint pg_listings_city_ok check (char_length(btrim(city)) > 0);
alter table public.tenant_flatmate_profiles
  drop constraint if exists tenant_flatmate_city_ok;
alter table public.tenant_flatmate_profiles
  add constraint tenant_flatmate_city_ok check (char_length(btrim(city)) > 0);

-- ---------------------------------------------------------------------------
-- Ahmedabad areas, so commute minutes live in the database.
-- ---------------------------------------------------------------------------
create table if not exists public.areas (
  area text primary key,
  city text not null default 'Ahmedabad',
  landmark text,
  pincode char(6),
  lat double precision not null,
  lng double precision not null,
  constraint areas_city_ok check (char_length(btrim(city)) > 0)
);

insert into public.areas (area, city, landmark, pincode, lat, lng) values
  ('Navrangpura', 'Ahmedabad', 'Near Law Garden', '380009', 23.036, 72.561),
  ('Ellisbridge', 'Ahmedabad', 'Near Ellisbridge town hall', '380006', 23.022, 72.571),
  ('Paldi', 'Ahmedabad', 'Off Paldi cross road', '380007', 23.011, 72.563),
  ('Ambawadi', 'Ahmedabad', 'Near Ambawadi circle', '380006', 23.022, 72.547),
  ('Satellite', 'Ahmedabad', 'Opposite Jodhpur cross road', '380015', 23.030, 72.517),
  ('Vastrapur', 'Ahmedabad', 'Near Vastrapur lake', '380015', 23.039, 72.529),
  ('Bodakdev', 'Ahmedabad', 'Near Taj Skyline', '380054', 23.046, 72.516),
  ('Thaltej', 'Ahmedabad', 'Near Thaltej cross road', '380059', 23.050, 72.496),
  ('Prahlad Nagar', 'Ahmedabad', 'Near Prahlad Nagar garden', '380015', 23.012, 72.512),
  ('Bopal', 'Ahmedabad', 'Near Bopal gam', '380058', 23.033, 72.465),
  ('Gota', 'Ahmedabad', 'Near Gota cross road', '382481', 23.107, 72.548),
  ('Chandkheda', 'Ahmedabad', 'Near ONGC colony', '382424', 23.112, 72.572),
  ('Naranpura', 'Ahmedabad', 'Near Naranpura gam', '380013', 23.056, 72.562),
  ('Nikol', 'Ahmedabad', 'Near Nikol canal', '382350', 23.046, 72.650),
  ('Maninagar', 'Ahmedabad', 'Near Maninagar railway station', '380008', 23.000, 72.602),
  ('CG Road', 'Ahmedabad', 'Near Municipal market', '380009', 23.031, 72.557),
  ('Law Garden', 'Ahmedabad', 'Beside Law Garden', '380006', 23.027, 72.560),
  ('Gurukul', 'Ahmedabad', 'Near Gurukul road', '380052', 23.048, 72.528),
  ('Shivranjani', 'Ahmedabad', 'Near Shivranjani cross road', '380015', 23.031, 72.528),
  ('Ashram Road', 'Ahmedabad', 'Near Income Tax circle', '380009', 23.041, 72.571)
on conflict (area) do nothing;

alter table public.areas enable row level security;
drop policy if exists areas_read on public.areas;
create policy areas_read on public.areas
  for select to anon, authenticated
  using (true);
revoke insert, update, delete on public.areas from anon, authenticated;
grant select on public.areas to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Indexes for same-city published homes and the preference lookup.
-- ---------------------------------------------------------------------------
create index if not exists owner_listings_city_idx
  on public.owner_listings (lower(city), status) where status = 'published';
create index if not exists broker_listings_city_idx
  on public.broker_listings (lower(city), status) where status = 'published';
create index if not exists pg_listings_city_idx
  on public.pg_listings (lower(city), status) where status = 'published';
create index if not exists tenant_flats_city_idx
  on public.tenant_flats_profiles (lower(city)) where auto_post_seeker;
create index if not exists tenant_flatmate_city_idx
  on public.tenant_flatmate_profiles (lower(city)) where auto_post_profile;
create index if not exists tenant_flats_prefs_user_idx
  on public.tenant_flats_prefs (user_id);
create index if not exists tenant_flatmate_prefs_user_idx
  on public.tenant_flatmate_prefs (user_id);
create index if not exists owner_prefs_listing_idx
  on public.owner_prefs (owner_listing_id);

-- ---------------------------------------------------------------------------
-- Policies again, with auth.uid() read once per statement.
-- The rules are the same as the first migration.
-- ---------------------------------------------------------------------------
drop policy if exists users_self_select on public.users;
drop policy if exists users_self_insert on public.users;
drop policy if exists users_self_update on public.users;
create policy users_self_select on public.users
  for select to authenticated
  using (user_id = (select auth.uid()));
create policy users_self_insert on public.users
  for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy users_self_update on public.users
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists tfp_owner_all on public.tenant_flats_profiles;
drop policy if exists tfp_seeker_read on public.tenant_flats_profiles;
create policy tfp_owner_all on public.tenant_flats_profiles
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy tfp_seeker_read on public.tenant_flats_profiles
  for select to authenticated
  using (auto_post_seeker);

drop policy if exists tmp_owner_all on public.tenant_flatmate_profiles;
drop policy if exists tmp_seeker_read on public.tenant_flatmate_profiles;
create policy tmp_owner_all on public.tenant_flatmate_profiles
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy tmp_seeker_read on public.tenant_flatmate_profiles
  for select to authenticated
  using (auto_post_profile);

drop policy if exists owner_listings_read on public.owner_listings;
drop policy if exists owner_listings_write on public.owner_listings;
create policy owner_listings_read on public.owner_listings
  for select to anon, authenticated
  using (status = 'published' or user_id = (select auth.uid()));
create policy owner_listings_write on public.owner_listings
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists broker_listings_read on public.broker_listings;
drop policy if exists broker_listings_write on public.broker_listings;
create policy broker_listings_read on public.broker_listings
  for select to anon, authenticated
  using (status = 'published' or user_id = (select auth.uid()));
create policy broker_listings_write on public.broker_listings
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists pg_listings_read on public.pg_listings;
drop policy if exists pg_listings_write on public.pg_listings;
create policy pg_listings_read on public.pg_listings
  for select to anon, authenticated
  using (status = 'published' or user_id = (select auth.uid()));
create policy pg_listings_write on public.pg_listings
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists tfpref_own on public.tenant_flats_prefs;
drop policy if exists tmpref_own on public.tenant_flatmate_prefs;
drop policy if exists opref_own on public.owner_prefs;
create policy tfpref_own on public.tenant_flats_prefs
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy tmpref_own on public.tenant_flatmate_prefs
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
create policy opref_own on public.owner_prefs
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists matches_read on public.matches;
create policy matches_read on public.matches
  for select to authenticated
  using (
    seeker_user_id = (select auth.uid())
    or matched_user_id = (select auth.uid())
  );

drop policy if exists rules_read on public.matching_rules;
create policy rules_read on public.matching_rules
  for select to authenticated
  using (true);

drop policy if exists swipes_own on public.swipes;
create policy swipes_own on public.swipes
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists chats_read on public.chats;
drop policy if exists chats_insert on public.chats;
create policy chats_read on public.chats
  for select to authenticated
  using (
    from_user_id = (select auth.uid())
    or to_user_id = (select auth.uid())
  );
create policy chats_insert on public.chats
  for insert to authenticated
  with check (from_user_id = (select auth.uid()));
