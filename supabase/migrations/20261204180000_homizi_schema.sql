-- ============================================================================
-- HOMIZI database schema (Postgres / Supabase)
-- Source: flow2.dot + db_gen.py (final diagram). Column names are clean snake_case.
-- Anything marked "(Homizi suggestion)" was added by Homizi, not by Deep.
-- NOTE: auth.users is the Supabase auth table. Never put keys or secrets in this file.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- ENUMS
-- ---------------------------------------------------------------------------
create type user_role          as enum ('tenant_flats','tenant_flatmate','owner','broker','pg_owner');
create type tenant_type        as enum ('family','bachelor');                          -- (Homizi suggestion) added for owner match
create type wake_type          as enum ('early_awake','night_owl');
create type food_type          as enum ('veg','eggetarian','nonveg');
create type gender_type        as enum ('male','female','prefer_not_to_say');
create type roommate_gender    as enum ('male','female','both');                       -- 'both' = Prefer not to say
create type smoking_type       as enum ('smoker','non_smoker','occasional');
create type drinking_type      as enum ('drinker','non_drinker','occasional');
create type cleanliness_type   as enum ('mandatory','allowed_if_messy');
create type cooking_type       as enum ('should_cook','ok_hire_cook');
create type listing_type       as enum ('shared_room','full_flat','rowhouse','bungalow');
create type pref_listing_type  as enum ('shared_room','full_flat','rowhouse','bungalow','pg');
create type bhk_type           as enum ('1','2','3','4','4+');
create type parking_type       as enum ('none','bike','car','both');
create type furnishing_type    as enum ('furnished','semi_furnished','unfurnished');
create type occupancy_type     as enum ('single','double','triple','full_flat');
create type listing_status     as enum ('draft','published');
create type listing_kind       as enum ('owner','broker','pg');                        -- (Homizi suggestion) which listing table a listing_id points to
create type pref_kind          as enum ('tenant_flats','tenant_flatmate','owner');     -- (Homizi suggestion) which preference table a pref_id points to
create type swipe_action       as enum ('save','interested','skip','like');
create type swipe_via          as enum ('swipe','button');
create type match_type         as enum ('flat','flatmate','tenant');

-- ---------------------------------------------------------------------------
-- helper: updated_at trigger (Homizi suggestion)
-- ---------------------------------------------------------------------------
create or replace function set_updated_at() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;

-- ---------------------------------------------------------------------------
-- 1. MAIN DATABASE: users  (saved at Registration, before Role)
-- ---------------------------------------------------------------------------
create table users (
  user_id       uuid primary key references auth.users(id) on delete cascade,
  full_name     text not null,
  email         text not null unique,
  phone         text not null unique check (phone ~ '^\+91[6-9][0-9]{9}$'),
  profile_photo text,                                  -- storage path / URL
  role          user_role,                             -- null until the user selects a role
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- 2. PROFILE TABLES
-- ---------------------------------------------------------------------------
-- 2a. Tenent flats ID
create table tenant_flats_profiles (
  tenant_flats_id   uuid primary key default gen_random_uuid(),
  user_id           uuid not null unique references users(user_id) on delete cascade,
  dob               date,
  city              text,
  languages         text[] not null default '{}',
  tenant_type       tenant_type,                       -- (Homizi suggestion)
  office_address    text,                              -- Office / college / Business address (for commute)
  smoker            boolean,
  drinker           boolean,
  wake_type         wake_type,
  food              food_type,
  pets              boolean,
  cooking           boolean,
  auto_post_seeker  boolean not null default true,     -- automatically post profile so owner can see tenent as a seeker
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);

-- 2b. Tenent + flatemate ID
create table tenant_flatmate_profiles (
  flatmate_id         uuid primary key default gen_random_uuid(),
  user_id             uuid not null unique references users(user_id) on delete cascade,
  gender              gender_type,
  food                food_type,
  smoking             smoking_type,
  drinking            drinking_type,
  cleanliness         cleanliness_type,
  cooking             cooking_type,
  pets                boolean,
  office_address      text,                            -- for commute
  move_in_month       date check (move_in_month is null or extract(day from move_in_month) = 1),  -- first day of month
  max_budget          numeric(10,2) check (max_budget is null or max_budget >= 0),               -- INR
  auto_post_profile   boolean not null default true,   -- roommate seekers
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- 3. LISTING TABLES
-- ---------------------------------------------------------------------------
-- 3a. Owner ID
create table owner_listings (
  owner_listing_id   uuid primary key default gen_random_uuid(),
  user_id            uuid not null references users(user_id) on delete cascade,
  living_there       boolean,                          -- shared room: "Are you living there?" yes / no, I am owner
  listing_type       listing_type not null,
  building_name      text,                             -- flat / shared room
  society_name       text,                             -- rowhouse / bungalow
  area               text,
  landmark           text,
  pincode            char(6) check (pincode is null or pincode ~ '^[1-9][0-9]{5}$'),
  possession         date,                             -- full flat
  bhk                bhk_type,
  rent               numeric(10,2) check (rent is null or rent >= 0),          -- INR / month
  deposit            numeric(10,2) check (deposit is null or deposit >= 0),
  maintenance        numeric(10,2) check (maintenance is null or maintenance >= 0),
  furniture          text[] not null default '{}',
  amenities          text[] not null default '{}',
  parking            parking_type,                     -- new: none / bike / car / both
  nearby_places      jsonb not null default '{}',      -- auto from pincode: metro, bus, market, hospital, school
  photos             text[] not null default '{}',     -- sequential order
  consent_accepted   boolean not null default false,
  title              text,
  status             listing_status not null default 'draft',
  accurate_matching  boolean not null default false,   -- asked after Post; Yes opens Preference of owner
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  -- Row house / Bungalow flow has no rent and no consent step (open question), so those are exempt.
  constraint owner_listing_publish_ok check (
    status = 'draft'
    or (title is not null and listing_type in ('rowhouse','bungalow'))
    or (title is not null and rent is not null and consent_accepted)
  )
);

-- 3b. Broker ID (Homizi suggestion: same listing columns as Owner)
create table broker_listings (
  broker_listing_id  uuid primary key default gen_random_uuid(),
  user_id            uuid not null references users(user_id) on delete cascade,
  someone_leaving    boolean,                          -- shared room: is someone leaving there?
  persons_leaving    smallint check (persons_leaving between 1 and 4),
  persons_required   smallint check (persons_required between 1 and 4),
  listing_type       listing_type not null,
  building_name      text,
  society_name       text,
  area               text,
  landmark           text,
  pincode            char(6) check (pincode is null or pincode ~ '^[1-9][0-9]{5}$'),
  possession         date,
  bhk                bhk_type,
  rent               numeric(10,2) check (rent is null or rent >= 0),
  deposit            numeric(10,2) check (deposit is null or deposit >= 0),
  maintenance        numeric(10,2) check (maintenance is null or maintenance >= 0),
  furniture          text[] not null default '{}',
  amenities          text[] not null default '{}',
  parking            parking_type,
  nearby_places      jsonb not null default '{}',
  photos             text[] not null default '{}',
  consent_accepted   boolean not null default false,
  title              text,
  status             listing_status not null default 'draft',
  brokerage          numeric(10,2) check (brokerage is null or brokerage >= 0),   -- INR
  per_person_rent    boolean not null default false,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  constraint broker_listing_publish_ok check (
    status = 'draft'
    or (title is not null and listing_type in ('rowhouse','bungalow'))
    or (title is not null and rent is not null and consent_accepted)
  )
);

-- 3c. PG owner ID
create table pg_listings (
  pg_id              uuid primary key default gen_random_uuid(),
  user_id            uuid not null references users(user_id) on delete cascade,
  pg_name            text not null,                    -- preview title
  area               text,
  landmark           text,
  pincode            char(6) check (pincode is null or pincode ~ '^[1-9][0-9]{5}$'),
  sharing_single     boolean not null default false,
  single_rent        numeric(10,2) check (single_rent >= 0),
  single_deposit     numeric(10,2) check (single_deposit >= 0),
  single_maintenance numeric(10,2) check (single_maintenance >= 0),
  sharing_double     boolean not null default false,
  double_rent        numeric(10,2) check (double_rent >= 0),
  double_deposit     numeric(10,2) check (double_deposit >= 0),
  double_maintenance numeric(10,2) check (double_maintenance >= 0),
  sharing_triple     boolean not null default false,
  triple_rent        numeric(10,2) check (triple_rent >= 0),
  triple_deposit     numeric(10,2) check (triple_deposit >= 0),
  triple_maintenance numeric(10,2) check (triple_maintenance >= 0),
  furniture          text[] not null default '{}',
  amenities          text[] not null default '{}',
  parking            parking_type,
  nearby_places      jsonb not null default '{}',
  photos             text[] not null default '{}',
  status             listing_status not null default 'draft',
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  constraint pg_sharing_rent_ok check (
    (not sharing_single or single_rent is not null)
    and (not sharing_double or double_rent is not null)
    and (not sharing_triple or triple_rent is not null)
  ),
  constraint pg_publish_ok check (
    status = 'draft' or (sharing_single or sharing_double or sharing_triple)
  )
);

-- ---------------------------------------------------------------------------
-- 4. PREFERENCE TABLES (each inherits the profile id + user_id)
-- ---------------------------------------------------------------------------
-- 4a. Tenent flats Preference  (Preference of Room Sharer)
create table tenant_flats_prefs (
  tenant_flats_pref_id  uuid primary key default gen_random_uuid(),
  tenant_flats_id       uuid not null unique references tenant_flats_profiles(tenant_flats_id) on delete cascade,
  user_id               uuid not null references users(user_id) on delete cascade,
  pref_areas            text[] not null default '{}',
  pref_listing_type     pref_listing_type[] not null default '{}',
  pref_bhk              bhk_type[] not null default '{}',
  pref_occupancy_type   occupancy_type,
  pref_furnishing       furnishing_type,
  pref_amenities        text[] not null default '{}',
  pref_max_budget       numeric(10,2) check (pref_max_budget >= 0),     -- only max rent
  pref_move_in_month    date check (pref_move_in_month is null or extract(day from pref_move_in_month) = 1),
                                                                         -- a later month is still shown
  pref_commute_from     text,                                            -- inherits profile office_address
  pref_max_commute_min  smallint check (pref_max_commute_min > 0),       -- minutes
  pref_parking          parking_type,
  pref_pets             boolean,
  pref_food             food_type,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- 4b. Tenent + flatemate Preference  (Roommate finder)
create table tenant_flatmate_prefs (
  flatmate_pref_id      uuid primary key default gen_random_uuid(),
  flatmate_id           uuid not null unique references tenant_flatmate_profiles(flatmate_id) on delete cascade,
  user_id               uuid not null references users(user_id) on delete cascade,
  pref_roommate_gender  roommate_gender,        -- 'both' when Prefer not to say
  pref_food             food_type,              -- nonveg is treated as veg + nonveg
  pref_smoking          smoking_type,
  pref_drinking         drinking_type,
  pref_cleanliness      cleanliness_type,
  pref_cooking          cooking_type,
  pref_pets             boolean,
  pref_move_in_flexible boolean not null default false,
  pref_max_commute_min  smallint check (pref_max_commute_min > 0),
  pref_max_budget       numeric(10,2) check (pref_max_budget >= 0),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- 4c. Owner Preference (only if accurate_matching = yes)
create table owner_prefs (
  owner_pref_id           uuid primary key default gen_random_uuid(),
  owner_listing_id        uuid not null unique references owner_listings(owner_listing_id) on delete cascade,
  user_id                 uuid not null references users(user_id) on delete cascade,
  pref_looking_for        tenant_type,
  pref_smoker_allowed     boolean,
  pref_drinker_allowed    boolean,
  pref_late_coming_allowed boolean,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- 5. MATCHING: matches (scores) + matching_rules
-- ---------------------------------------------------------------------------
create table matches (
  match_id            uuid primary key default gen_random_uuid(),
  pref_kind           pref_kind not null,           -- (Homizi suggestion) which preference table pref_id lives in
  pref_id             uuid not null,                -- tenant_flats_pref_id / flatmate_pref_id / owner_pref_id
  seeker_user_id      uuid not null references users(user_id) on delete cascade,
  matched_user_id     uuid not null references users(user_id) on delete cascade,
  matched_listing_id  uuid,                         -- Owner / Broker / PG owner ID (null for flatmate / tenant matches)
  matched_listing_kind listing_kind,                -- (Homizi suggestion)
  match_type          match_type not null,
  matched_on          text[] not null default '{}', -- list of columns that matched
  match_score         smallint not null check (match_score between 0 and 100),
  fits                jsonb not null default '[]',  -- (Homizi suggestion) per-row detail for the HOMIZI fits dashboard
  created_at          timestamptz not null default now(),
  check (seeker_user_id <> matched_user_id),
  check ((matched_listing_id is null) = (matched_listing_kind is null))
);
create unique index matches_unique_idx on matches
  (pref_kind, pref_id, matched_user_id, coalesce(matched_listing_id, '00000000-0000-0000-0000-000000000000'::uuid));

create table matching_rules (
  rule_id        serial primary key,
  rule_set       text not null check (rule_set in ('tenant_flats_pref_to_listings','flatmate_pref_to_flatmates','owner_pref_to_tenant_flats')),
  pref_column    text not null,
  target_column  text not null,
  operator       text not null check (operator in ('eq','gte','subset','lte','within','compatible')),
  weight         smallint not null check (weight between 0 and 100),   -- (Homizi suggestion) weights per rule_set add up to 100
  note           text,
  unique (rule_set, pref_column, target_column)
);

-- ---------------------------------------------------------------------------
-- 6. SWIPES + CHATS
-- ---------------------------------------------------------------------------
create table swipes (
  swipe_id        uuid primary key default gen_random_uuid(),
  user_id         uuid not null references users(user_id) on delete cascade,
  listing_id      uuid,                                   -- Owner / Broker / PG owner ID (property card)
  listing_kind    listing_kind,                           -- (Homizi suggestion)
  target_user_id  uuid references users(user_id) on delete cascade,   -- roommate card
  action          swipe_action not null,                  -- save / interested / skip / like
  via             swipe_via not null default 'swipe',
  created_at      timestamptz not null default now(),
  -- a property card swipe has a listing, a roommate card like has a target user
  check (
    (listing_id is not null and listing_kind is not null and target_user_id is null and action in ('save','interested','skip'))
    or (listing_id is null and listing_kind is null and target_user_id is not null and action = 'like' and target_user_id <> user_id)
  )
);
create unique index swipes_listing_unique_idx on swipes (user_id, listing_id, action) where listing_id is not null;
create unique index swipes_target_unique_idx  on swipes (user_id, target_user_id, action) where target_user_id is not null;

create table chats (
  chat_id        uuid primary key default gen_random_uuid(),
  from_user_id   uuid not null references users(user_id) on delete cascade,
  to_user_id     uuid not null references users(user_id) on delete cascade,   -- owner / broker / PG owner / roommate
  listing_id     uuid,                                    -- empty for roommate chat
  listing_kind   listing_kind,                            -- (Homizi suggestion)
  first_message  text not null,                           -- auto drafted: Hello {name} ... I am interested
  created_at     timestamptz not null default now(),
  check (from_user_id <> to_user_id),
  check ((listing_id is null) = (listing_kind is null))
);

-- ---------------------------------------------------------------------------
-- INDEXES
-- ---------------------------------------------------------------------------
create index owner_listings_user_idx   on owner_listings (user_id);
create index owner_listings_search_idx on owner_listings (status, pincode, bhk) where status = 'published';
create index owner_listings_amen_idx   on owner_listings using gin (amenities);
create index broker_listings_user_idx  on broker_listings (user_id);
create index broker_listings_search_idx on broker_listings (status, pincode, bhk) where status = 'published';
create index broker_listings_amen_idx  on broker_listings using gin (amenities);
create index pg_listings_user_idx      on pg_listings (user_id);
create index pg_listings_search_idx    on pg_listings (status, pincode) where status = 'published';
create index tenant_flats_prefs_areas_idx on tenant_flats_prefs using gin (pref_areas);
create index matches_seeker_idx        on matches (seeker_user_id, match_score desc);
create index matches_matched_idx       on matches (matched_user_id);
create index swipes_user_idx           on swipes (user_id, created_at desc);
create index chats_from_idx            on chats (from_user_id, created_at desc);
create index chats_to_idx              on chats (to_user_id, created_at desc);

-- updated_at triggers
create trigger trg_users_updated        before update on users                    for each row execute function set_updated_at();
create trigger trg_tfp_updated          before update on tenant_flats_profiles    for each row execute function set_updated_at();
create trigger trg_tmp_updated          before update on tenant_flatmate_profiles for each row execute function set_updated_at();
create trigger trg_owner_updated        before update on owner_listings           for each row execute function set_updated_at();
create trigger trg_broker_updated       before update on broker_listings          for each row execute function set_updated_at();
create trigger trg_pg_updated           before update on pg_listings              for each row execute function set_updated_at();
create trigger trg_tfpref_updated       before update on tenant_flats_prefs       for each row execute function set_updated_at();
create trigger trg_tmpref_updated       before update on tenant_flatmate_prefs    for each row execute function set_updated_at();
create trigger trg_ownerpref_updated    before update on owner_prefs              for each row execute function set_updated_at();

-- ---------------------------------------------------------------------------
-- SEED: matching rules (columns from the diagram; weights are a Homizi suggestion)
-- ---------------------------------------------------------------------------
insert into matching_rules (rule_set, pref_column, target_column, operator, weight, note) values
 ('tenant_flats_pref_to_listings','pref_areas','area','eq',20,'listing area is one of the preferred areas'),
 ('tenant_flats_pref_to_listings','pref_bhk','bhk','eq',15,null),
 ('tenant_flats_pref_to_listings','pref_max_budget','rent','gte',20,'pref_max_budget >= rent'),
 ('tenant_flats_pref_to_listings','pref_listing_type','listing_type','eq',10,null),
 ('tenant_flats_pref_to_listings','pref_furnishing','furniture','subset',5,'furnishing preference vs furniture list'),
 ('tenant_flats_pref_to_listings','pref_amenities','amenities','subset',10,'preferred amenities are a subset of listing amenities'),
 ('tenant_flats_pref_to_listings','pref_occupancy_type','sharing_*','eq',5,'PG: sharing_single / sharing_double / sharing_triple'),
 ('tenant_flats_pref_to_listings','pref_parking','parking','eq',5,null),
 ('tenant_flats_pref_to_listings','pref_max_commute_min','commute(office_address, area)','lte',10,'commute minutes from office_address to listing area'),
 ('flatmate_pref_to_flatmates','pref_roommate_gender','gender','eq',15,'both = male and female'),
 ('flatmate_pref_to_flatmates','pref_food','food','eq',15,'nonveg preference accepts veg + nonveg'),
 ('flatmate_pref_to_flatmates','pref_smoking','smoking','eq',15,null),
 ('flatmate_pref_to_flatmates','pref_drinking','drinking','eq',10,null),
 ('flatmate_pref_to_flatmates','pref_cleanliness','cleanliness','eq',15,null),
 ('flatmate_pref_to_flatmates','pref_cooking','cooking','eq',10,null),
 ('flatmate_pref_to_flatmates','pref_pets','pets','eq',10,null),
 ('flatmate_pref_to_flatmates','pref_max_commute_min','commute(both office_address)','lte',10,'both office commutes within limit'),
 ('owner_pref_to_tenant_flats','pref_looking_for','tenant_type','eq',40,'family / bachelor'),
 ('owner_pref_to_tenant_flats','pref_smoker_allowed','smoker','compatible',20,null),
 ('owner_pref_to_tenant_flats','pref_drinker_allowed','drinker','compatible',20,null),
 ('owner_pref_to_tenant_flats','pref_late_coming_allowed','wake_type','compatible',20,'compared with wake_type = night_owl');

-- ---------------------------------------------------------------------------
-- ROW LEVEL SECURITY (sample policies; review before production)
-- ---------------------------------------------------------------------------
alter table users                    enable row level security;
alter table tenant_flats_profiles    enable row level security;
alter table tenant_flatmate_profiles enable row level security;
alter table owner_listings           enable row level security;
alter table broker_listings          enable row level security;
alter table pg_listings              enable row level security;
alter table tenant_flats_prefs       enable row level security;
alter table tenant_flatmate_prefs    enable row level security;
alter table owner_prefs              enable row level security;
alter table matches                  enable row level security;
alter table matching_rules           enable row level security;
alter table swipes                   enable row level security;
alter table chats                    enable row level security;

-- users: only you read / edit your full row (email + phone are private).
create policy users_self_select on users for select to authenticated using (user_id = auth.uid());
create policy users_self_insert on users for insert to authenticated with check (user_id = auth.uid());
create policy users_self_update on users for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Visitors see a profile through this view: no email / phone (profile-visit rule). (Homizi suggestion)
create view public_profiles as
  select user_id, full_name, profile_photo, role from users;
grant select on public_profiles to authenticated;

-- profiles: edit only your own; other signed-in users read only profiles that are auto-posted.
create policy tfp_owner_all   on tenant_flats_profiles for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy tfp_seeker_read on tenant_flats_profiles for select to authenticated using (auto_post_seeker);
create policy tmp_owner_all   on tenant_flatmate_profiles for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy tmp_seeker_read on tenant_flatmate_profiles for select to authenticated using (auto_post_profile);

-- listings: owner-only edit, public read for published.
create policy owner_listings_read  on owner_listings for select to anon, authenticated
  using (status = 'published' or user_id = auth.uid());
create policy owner_listings_write on owner_listings for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy broker_listings_read  on broker_listings for select to anon, authenticated
  using (status = 'published' or user_id = auth.uid());
create policy broker_listings_write on broker_listings for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy pg_listings_read  on pg_listings for select to anon, authenticated
  using (status = 'published' or user_id = auth.uid());
create policy pg_listings_write on pg_listings for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- preferences: private to their owner (the matching job runs with the service role on the server).
create policy tfpref_own on tenant_flats_prefs    for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy tmpref_own on tenant_flatmate_prefs for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy opref_own  on owner_prefs           for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- matches: written by the server; read by the seeker or the matched user.
create policy matches_read on matches for select to authenticated
  using (seeker_user_id = auth.uid() or matched_user_id = auth.uid());

-- matching rules: read-only for signed-in users (needed for the HOMIZI fits dashboard).
create policy rules_read on matching_rules for select to authenticated using (true);

-- swipes: your own only.
create policy swipes_own on swipes for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- chats: both people can read; only the sender can create.
create policy chats_read   on chats for select to authenticated using (from_user_id = auth.uid() or to_user_id = auth.uid());
create policy chats_insert on chats for insert to authenticated with check (from_user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- API grants (Homizi v2)
-- The statements above are docs/db/homizi_schema.sql, unchanged.
-- A new Supabase project does not always grant anon / authenticated access,
-- so these grants make the Data API line up with the policies.
-- RLS still decides the rows. No secrets belong in this file.
-- ---------------------------------------------------------------------------

grant usage on schema public to anon, authenticated, service_role;

grant select, insert, update, delete on
  public.users,
  public.tenant_flats_profiles,
  public.tenant_flatmate_profiles,
  public.owner_listings,
  public.broker_listings,
  public.pg_listings,
  public.tenant_flats_prefs,
  public.tenant_flatmate_prefs,
  public.owner_prefs,
  public.swipes
to authenticated;

grant select, insert on public.chats to authenticated;
grant select on public.matches, public.matching_rules to authenticated;

grant select on public.owner_listings, public.broker_listings, public.pg_listings to anon;

grant all privileges on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;

revoke all on public.public_profiles from public, anon;
grant select on public.public_profiles to authenticated, service_role;

-- The view lists name, photo and role only. It must keep the owner's rights:
-- users RLS would hide every other person, and a select policy on users
-- would also expose email and phone. Email and phone are not in this view.
alter view public.public_profiles set (security_invoker = false);

comment on view public.public_profiles is
  'Visitor slice of users: full_name, profile_photo, role. No email or phone.';
