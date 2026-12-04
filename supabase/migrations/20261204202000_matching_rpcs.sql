-- Matching lives in the database.
-- list_flat_matches, list_flatmate_matches, and list_tenant_matches
-- read matching_rules, blend any learned multipliers, ignore unanswered
-- fields, and return every same-city result with a score (including 0).
-- The client does not score. Apply after 20261204201000. No secrets.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

-- Learned multipliers. Empty until the learning migration fills them.
-- A missing row means 1.0, so the seeded weights are unchanged.
create table if not exists public.learned_weights (
  user_id    uuid not null references public.users (user_id) on delete cascade,
  side       text not null check (side in ('flat', 'flatmate', 'tenant')),
  factor     text not null,
  multiplier numeric(4,2) not null default 1.0 check (multiplier between 0.6 and 1.4),
  evidence   integer not null default 0 check (evidence >= 0),
  updated_at timestamptz not null default pg_catalog.now(),
  primary key (user_id, side, factor)
);

alter table public.learned_weights enable row level security;
drop policy if exists learned_weights_read on public.learned_weights;
create policy learned_weights_read on public.learned_weights
  for select to authenticated
  using (user_id = (select auth.uid()));
revoke insert, update, delete on public.learned_weights from anon, authenticated;
grant select on public.learned_weights to authenticated, service_role;

create index if not exists learned_weights_user_idx
  on public.learned_weights (user_id, side);

create or replace function private.learned_multiplier(p_user uuid, p_side text, p_key text)
returns numeric
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select w.multiplier
      from public.learned_weights w
     where w.user_id = p_user
       and w.side = p_side
       and w.factor = p_key
  ), 1.0);
$$;

-- Seed weight times the learned multiplier, then scaled so the set sums to 100.
-- With every multiplier at 1.0 this returns the seeded weights unchanged.
create or replace function private.blended_weight_rows(p_user uuid, p_side text, p_set text)
returns table (pref_column text, weight integer)
language sql
stable
security definer
set search_path = ''
as $$
  with raw as (
    select r.pref_column,
           r.rule_id,
           r.weight::numeric * private.learned_multiplier(p_user, p_side, r.pref_column) as raw
      from public.matching_rules r
     where r.rule_set = p_set
  ), tot as (
    select coalesce(sum(raw), 0) as s from raw
  ), parts as (
    select raw.pref_column,
           raw.rule_id,
           case when tot.s = 0 then 0 else floor(100 * raw.raw / tot.s)::int end as base,
           case when tot.s = 0 then 0
                else (100 * raw.raw / tot.s) - floor(100 * raw.raw / tot.s)
           end as frac
      from raw
      cross join tot
  ), ranked as (
    select pref_column, base, frac,
           row_number() over (order by frac desc, rule_id) as rn
      from parts
  ), extra as (
    select greatest((100 - coalesce(sum(base), 0))::int, 0) as n from ranked
  )
  select ranked.pref_column,
         ranked.base + case when ranked.rn <= extra.n then 1 else 0 end
    from ranked
    cross join extra
   order by ranked.rn;
$$;

create or replace function private.json_texts(p jsonb)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select coalesce(array(select jsonb_array_elements_text(coalesce(p, '[]'::jsonb))), '{}'::text[]);
$$;

create or replace function private.text_subset(need text[], have text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select not exists (
    select 1
      from unnest(coalesce(need, '{}'::text[])) n
     where not exists (
       select 1
         from unnest(coalesce(have, '{}'::text[])) h
        where lower(h) = lower(n)
     )
  );
$$;

create or replace function private.commute_minutes(p_from text, p_to text)
returns integer
language plpgsql
stable
set search_path = ''
as $$
declare
  a public.areas;
  b public.areas;
  km double precision;
  minutes integer;
begin
  if p_from is null or p_to is null or btrim(p_from) = '' or btrim(p_to) = '' then
    return null;
  end if;
  select * into a
    from public.areas
   where p_from ilike '%' || area || '%'
   order by char_length(area) desc
   limit 1;
  select * into b
    from public.areas
   where p_to ilike '%' || area || '%'
   order by char_length(area) desc
   limit 1;
  if a.area is null or b.area is null then
    return null;
  end if;
  if a.area = b.area then
    return 12;
  end if;
  km := 2 * 6371 * asin(sqrt(
    power(sin(radians(b.lat - a.lat) / 2), 2)
    + cos(radians(a.lat)) * cos(radians(b.lat))
      * power(sin(radians(b.lng - a.lng) / 2), 2)
  ));
  minutes := round(km / 16.0 * 60)::int;
  if minutes < 8 then
    return 8;
  end if;
  if minutes > 90 then
    return 90;
  end if;
  return minutes;
end;
$$;

create or replace function private.home_blob(p_id uuid, p_kind text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  j jsonb;
begin
  if p_kind = 'owner' then
    select jsonb_build_object(
      'id', l.owner_listing_id,
      'user_id', l.user_id,
      'kind', 'owner',
      'listing_type', l.listing_type::text,
      'title', coalesce(l.title, ''),
      'city', l.city,
      'area', coalesce(l.area, ''),
      'landmark', coalesce(l.landmark, ''),
      'pincode', coalesce(l.pincode, ''),
      'building_name', l.building_name,
      'society_name', l.society_name,
      'bhk', l.bhk::text,
      'rent', l.rent,
      'deposit', l.deposit,
      'maintenance', l.maintenance,
      'furniture', to_jsonb(l.furniture),
      'amenities', to_jsonb(l.amenities),
      'parking', l.parking::text,
      'nearby', l.nearby_places,
      'photos', to_jsonb(l.photos),
      'possession', to_char(l.possession, 'YYYY-MM-DD'),
      'consent', l.consent_accepted,
      'status', l.status::text,
      'share_single', false,
      'single_rent', null,
      'share_double', false,
      'double_rent', null,
      'share_triple', false,
      'triple_rent', null,
      'persons_required', null,
      'brokerage', null,
      'per_person', false,
      'pg_name', null,
      'living_there', l.living_there
    ) into j
      from public.owner_listings l
     where l.owner_listing_id = p_id;
  elsif p_kind = 'broker' then
    select jsonb_build_object(
      'id', l.broker_listing_id,
      'user_id', l.user_id,
      'kind', 'broker',
      'listing_type', l.listing_type::text,
      'title', coalesce(l.title, ''),
      'city', l.city,
      'area', coalesce(l.area, ''),
      'landmark', coalesce(l.landmark, ''),
      'pincode', coalesce(l.pincode, ''),
      'building_name', l.building_name,
      'society_name', l.society_name,
      'bhk', l.bhk::text,
      'rent', l.rent,
      'deposit', l.deposit,
      'maintenance', l.maintenance,
      'furniture', to_jsonb(l.furniture),
      'amenities', to_jsonb(l.amenities),
      'parking', l.parking::text,
      'nearby', l.nearby_places,
      'photos', to_jsonb(l.photos),
      'possession', to_char(l.possession, 'YYYY-MM-DD'),
      'consent', l.consent_accepted,
      'status', l.status::text,
      'share_single', false,
      'single_rent', null,
      'share_double', false,
      'double_rent', null,
      'share_triple', false,
      'triple_rent', null,
      'persons_required', l.persons_required,
      'brokerage', l.brokerage,
      'per_person', l.per_person_rent,
      'pg_name', null,
      'living_there', null
    ) into j
      from public.broker_listings l
     where l.broker_listing_id = p_id;
  elsif p_kind = 'pg' then
    select jsonb_build_object(
      'id', l.pg_id,
      'user_id', l.user_id,
      'kind', 'pg',
      'listing_type', 'pg',
      'title', coalesce(l.pg_name, ''),
      'city', l.city,
      'area', coalesce(l.area, ''),
      'landmark', coalesce(l.landmark, ''),
      'pincode', coalesce(l.pincode, ''),
      'building_name', null,
      'society_name', null,
      'bhk', null,
      'rent', null,
      'deposit', null,
      'maintenance', null,
      'furniture', to_jsonb(l.furniture),
      'amenities', to_jsonb(l.amenities),
      'parking', l.parking::text,
      'nearby', l.nearby_places,
      'photos', to_jsonb(l.photos),
      'possession', null,
      'consent', false,
      'status', l.status::text,
      'share_single', l.sharing_single,
      'single_rent', l.single_rent,
      'share_double', l.sharing_double,
      'double_rent', l.double_rent,
      'share_triple', l.sharing_triple,
      'triple_rent', l.triple_rent,
      'persons_required', null,
      'brokerage', null,
      'per_person', false,
      'pg_name', l.pg_name,
      'living_there', null
    ) into j
      from public.pg_listings l
     where l.pg_id = p_id;
  end if;
  if j is null then
    return null;
  end if;
  return j || jsonb_build_object(
    'owner_name', coalesce((
      select u.full_name from public.users u where u.user_id = (j->>'user_id')::uuid
    ), 'HOMIZI')
  );
end;
$$;

create or replace function private.push_fit(
  p_yes jsonb,
  p_no jsonb,
  p_factors jsonb,
  p_matched text[],
  p_earned integer,
  p_possible integer,
  p_column text,
  p_label text,
  p_ok boolean,
  p_weight integer,
  p_detail text
) returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object(
    'yes', case when p_ok
      then p_yes || jsonb_build_array(jsonb_build_object(
        'column', p_column, 'label', p_label, 'ok', true,
        'weight', p_weight, 'detail', p_detail))
      else p_yes end,
    'no', case when p_ok then p_no
      else p_no || jsonb_build_array(jsonb_build_object(
        'column', p_column, 'label', p_label, 'ok', false,
        'weight', p_weight, 'detail', p_detail)) end,
    'factors', p_factors || jsonb_build_array(jsonb_build_object(
      'key', p_column, 'credit', case when p_ok then 1 else 0 end)),
    'matched', to_jsonb(case when p_ok then p_matched || p_column else p_matched end),
    'earned', p_earned + case when p_ok then p_weight else 0 end,
    'possible', p_possible + p_weight
  );
$$;

create or replace function private.pack_score(p_state jsonb, p_extra jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object(
    'score', case
      when coalesce((p_state->>'possible')::int, 0) = 0 then 0
      else least(100, greatest(0, round(
        (100.0 * (p_state->>'earned')::numeric) / (p_state->>'possible')::numeric
      )::int))
    end,
    'matched_on', coalesce(p_state->'matched', '[]'::jsonb),
    'fits', coalesce(p_state->'yes', '[]'::jsonb) || coalesce(p_state->'no', '[]'::jsonb),
    'factors', coalesce(p_state->'factors', '[]'::jsonb)
  ) || coalesce(p_extra, '{}'::jsonb);
$$;

create or replace function private.score_home(p_user uuid, p_listing uuid, p_kind text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  j jsonb;
  pref public.tenant_flats_prefs;
  v_city text;
  rw record;
  state jsonb := jsonb_build_object(
    'yes', '[]'::jsonb, 'no', '[]'::jsonb, 'factors', '[]'::jsonb,
    'matched', '[]'::jsonb, 'earned', 0, 'possible', 0
  );
  v_ok boolean;
  v_detail text;
  v_rent numeric;
  v_need text[];
  v_minutes integer;
  v_skip boolean;
begin
  j := private.home_blob(p_listing, p_kind);
  if j is null or (j->>'status') <> 'published' then
    return null;
  end if;
  if (j->>'user_id')::uuid = p_user then
    return null;
  end if;
  select city into v_city from public.tenant_flats_profiles where user_id = p_user;
  if v_city is null or lower(btrim(v_city)) <> lower(btrim(j->>'city')) then
    return null;
  end if;
  select * into pref from public.tenant_flats_prefs where user_id = p_user;
  if not found then
    return null;
  end if;

  if (j->>'listing_type') = 'pg' then
    if pref.pref_occupancy_type::text = 'single' and (j->>'share_single')::boolean then
      v_rent := (j->>'single_rent')::numeric;
    elsif pref.pref_occupancy_type::text = 'double' and (j->>'share_double')::boolean then
      v_rent := (j->>'double_rent')::numeric;
    elsif pref.pref_occupancy_type::text = 'triple' and (j->>'share_triple')::boolean then
      v_rent := (j->>'triple_rent')::numeric;
    else
      select min(v) into v_rent from (
        select (j->>'single_rent')::numeric as v where coalesce((j->>'share_single')::boolean, false)
        union all
        select (j->>'double_rent')::numeric where coalesce((j->>'share_double')::boolean, false)
        union all
        select (j->>'triple_rent')::numeric where coalesce((j->>'share_triple')::boolean, false)
      ) offered;
    end if;
  else
    v_rent := (j->>'rent')::numeric;
  end if;

  for rw in
    select * from private.blended_weight_rows(p_user, 'flat', 'tenant_flats_pref_to_listings')
  loop
    v_skip := case rw.pref_column
      when 'pref_areas' then coalesce(array_length(pref.pref_areas, 1), 0) = 0
      when 'pref_bhk' then coalesce(array_length(pref.pref_bhk, 1), 0) = 0
      when 'pref_max_budget' then pref.pref_max_budget is null
      when 'pref_listing_type' then coalesce(array_length(pref.pref_listing_type, 1), 0) = 0
      when 'pref_furnishing' then pref.pref_furnishing is null
      when 'pref_amenities' then coalesce(array_length(pref.pref_amenities, 1), 0) = 0
      when 'pref_occupancy_type' then pref.pref_occupancy_type is null
      when 'pref_parking' then pref.pref_parking is null
      when 'pref_max_commute_min' then pref.pref_max_commute_min is null
      else true
    end;
    if v_skip then
      continue;
    end if;
    v_ok := false;
    v_detail := rw.pref_column;
    if rw.pref_column = 'pref_areas' then
      v_ok := exists (
        select 1 from unnest(pref.pref_areas) a where lower(a) = lower(j->>'area')
      );
      v_detail := 'Area ' || coalesce(j->>'area', '');
    elsif rw.pref_column = 'pref_bhk' then
      v_ok := (j->>'bhk') is not null
        and (j->>'bhk')::public.bhk_type = any (pref.pref_bhk);
      v_detail := case when j->>'bhk' is null then 'BHK not listed' else (j->>'bhk') || ' BHK' end;
    elsif rw.pref_column = 'pref_max_budget' then
      v_ok := v_rent is not null and pref.pref_max_budget >= v_rent;
      v_detail := case
        when v_rent is null then 'Rent not listed'
        else 'Budget ' || v_rent::text || ' ≤ ' || pref.pref_max_budget::text
      end;
    elsif rw.pref_column = 'pref_listing_type' then
      v_ok := (j->>'listing_type')::public.pref_listing_type = any (pref.pref_listing_type);
      v_detail := coalesce(j->>'listing_type', '');
    elsif rw.pref_column = 'pref_furnishing' then
      v_need := case pref.pref_furnishing::text
        when 'unfurnished' then array[]::text[]
        when 'semi_furnished' then array['Bed', 'Wardrobe']
        when 'furnished' then array['Bed', 'Wardrobe', 'Sofa', 'Dining table']
        else null
      end;
      v_ok := v_need is not null and private.text_subset(v_need, private.json_texts(j->'furniture'));
      v_detail := coalesce(pref.pref_furnishing::text, '');
    elsif rw.pref_column = 'pref_amenities' then
      v_ok := private.text_subset(pref.pref_amenities, private.json_texts(j->'amenities'));
      v_detail := array_to_string(pref.pref_amenities, ', ');
    elsif rw.pref_column = 'pref_occupancy_type' then
      v_ok := case pref.pref_occupancy_type::text
        when 'full_flat' then (j->>'listing_type') in ('full_flat', 'rowhouse', 'bungalow')
        when 'single' then ((j->>'listing_type') = 'pg' and coalesce((j->>'share_single')::boolean, false))
          or (j->>'listing_type') = 'shared_room'
        when 'double' then ((j->>'listing_type') = 'pg' and coalesce((j->>'share_double')::boolean, false))
          or ((j->>'listing_type') = 'shared_room' and coalesce((j->>'persons_required')::int, 0) >= 2)
        when 'triple' then ((j->>'listing_type') = 'pg' and coalesce((j->>'share_triple')::boolean, false))
          or ((j->>'listing_type') = 'shared_room' and coalesce((j->>'persons_required')::int, 0) >= 3)
        else false
      end;
      v_detail := pref.pref_occupancy_type::text;
    elsif rw.pref_column = 'pref_parking' then
      v_ok := (j->>'parking') is not null and pref.pref_parking::text = j->>'parking';
      v_detail := 'Parking: ' || coalesce(j->>'parking', 'Not set');
    elsif rw.pref_column = 'pref_max_commute_min' then
      v_minutes := private.commute_minutes(pref.pref_commute_from, j->>'area');
      v_ok := v_minutes is not null and v_minutes <= pref.pref_max_commute_min;
      v_detail := case
        when v_minutes is null then 'Commute not known'
        else 'Commute ' || v_minutes::text || ' min'
      end;
    end if;
    state := private.push_fit(
      state->'yes', state->'no', state->'factors',
      private.json_texts(state->'matched'),
      (state->>'earned')::int, (state->>'possible')::int,
      rw.pref_column,
      case rw.pref_column
        when 'pref_areas' then 'Area'
        when 'pref_bhk' then 'BHK'
        when 'pref_max_budget' then 'Budget'
        when 'pref_listing_type' then 'Type'
        when 'pref_furnishing' then 'Furnishing'
        when 'pref_amenities' then 'Amenities'
        when 'pref_occupancy_type' then 'Occupancy'
        when 'pref_parking' then 'Parking'
        when 'pref_max_commute_min' then 'Commute'
        else rw.pref_column
      end,
      v_ok, rw.weight, v_detail
    );
  end loop;
  return private.pack_score(state, jsonb_build_object('home', j));
end;
$$;

create or replace function private.score_mate(p_user uuid, p_other uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  me public.tenant_flatmate_profiles;
  them public.tenant_flatmate_profiles;
  pref public.tenant_flatmate_prefs;
  them_name text;
  rw record;
  state jsonb := jsonb_build_object(
    'yes', '[]'::jsonb, 'no', '[]'::jsonb, 'factors', '[]'::jsonb,
    'matched', '[]'::jsonb, 'earned', 0, 'possible', 0
  );
  v_ok boolean;
  v_detail text;
  v_skip boolean;
  v_minutes integer;
  mate jsonb;
begin
  if p_user = p_other then
    return null;
  end if;
  select * into me from public.tenant_flatmate_profiles where user_id = p_user;
  if not found then
    return null;
  end if;
  select * into them from public.tenant_flatmate_profiles where user_id = p_other;
  if not found or not them.auto_post_profile then
    return null;
  end if;
  if lower(btrim(me.city)) <> lower(btrim(them.city)) then
    return null;
  end if;
  select * into pref from public.tenant_flatmate_prefs where user_id = p_user;
  if not found then
    return null;
  end if;
  select full_name into them_name from public.users where user_id = p_other;
  for rw in
    select * from private.blended_weight_rows(p_user, 'flatmate', 'flatmate_pref_to_flatmates')
  loop
    v_skip := case rw.pref_column
      when 'pref_roommate_gender' then pref.pref_roommate_gender is null
      when 'pref_food' then pref.pref_food is null
      when 'pref_smoking' then pref.pref_smoking is null
      when 'pref_drinking' then pref.pref_drinking is null
      when 'pref_cleanliness' then pref.pref_cleanliness is null
      when 'pref_cooking' then pref.pref_cooking is null
      when 'pref_pets' then pref.pref_pets is null
      when 'pref_max_commute_min' then pref.pref_max_commute_min is null
      else true
    end;
    if v_skip then
      continue;
    end if;
    v_ok := false;
    v_detail := rw.pref_column;
    if rw.pref_column = 'pref_roommate_gender' then
      if them.gender is null then
        v_ok := false;
        v_detail := 'Gender not set';
      elsif pref.pref_roommate_gender::text = 'both' then
        v_ok := them.gender::text in ('male', 'female', 'prefer_not_to_say');
        v_detail := 'Gender ' || them.gender::text;
      elsif them.gender::text = 'prefer_not_to_say' then
        v_ok := true;
        v_detail := 'Gender ' || them.gender::text;
      else
        v_ok := pref.pref_roommate_gender::text = them.gender::text;
        v_detail := 'Gender ' || them.gender::text;
      end if;
    elsif rw.pref_column = 'pref_food' then
      if them.food is null then
        v_ok := false;
        v_detail := 'Food not set';
      elsif pref.pref_food::text = 'nonveg' then
        v_ok := them.food::text in ('veg', 'eggetarian', 'nonveg');
        v_detail := 'Food ' || them.food::text;
      else
        v_ok := pref.pref_food = them.food;
        v_detail := 'Food ' || them.food::text;
      end if;
    elsif rw.pref_column = 'pref_smoking' then
      v_ok := them.smoking is not null and pref.pref_smoking = them.smoking;
      v_detail := coalesce(them.smoking::text, '');
    elsif rw.pref_column = 'pref_drinking' then
      v_ok := them.drinking is not null and pref.pref_drinking = them.drinking;
      v_detail := coalesce(them.drinking::text, '');
    elsif rw.pref_column = 'pref_cleanliness' then
      v_ok := them.cleanliness is not null and pref.pref_cleanliness = them.cleanliness;
      v_detail := coalesce(them.cleanliness::text, '');
    elsif rw.pref_column = 'pref_cooking' then
      v_ok := them.cooking is not null and pref.pref_cooking = them.cooking;
      v_detail := coalesce(them.cooking::text, '');
    elsif rw.pref_column = 'pref_pets' then
      v_ok := them.pets is not null and pref.pref_pets = them.pets;
      v_detail := case when them.pets then 'Has pets' when them.pets = false then 'No pets' else 'Pets not set' end;
    elsif rw.pref_column = 'pref_max_commute_min' then
      v_minutes := private.commute_minutes(me.office_address, them.office_address);
      v_ok := v_minutes is not null and v_minutes <= pref.pref_max_commute_min;
      v_detail := case
        when v_minutes is null then 'Commute not known'
        else 'Commute both under ' || pref.pref_max_commute_min::text || ' min · ' || v_minutes::text || ' min'
      end;
    end if;
    state := private.push_fit(
      state->'yes', state->'no', state->'factors',
      private.json_texts(state->'matched'),
      (state->>'earned')::int, (state->>'possible')::int,
      rw.pref_column,
      case rw.pref_column
        when 'pref_roommate_gender' then 'Gender'
        when 'pref_food' then 'Food'
        when 'pref_smoking' then 'Smoking'
        when 'pref_drinking' then 'Drinking'
        when 'pref_cleanliness' then 'Cleanliness'
        when 'pref_cooking' then 'Cooking'
        when 'pref_pets' then 'Pets'
        when 'pref_max_commute_min' then 'Commute'
        else rw.pref_column
      end,
      v_ok, rw.weight, v_detail
    );
  end loop;
  mate := jsonb_build_object(
    'user_id', them.user_id,
    'name', coalesce(them_name, 'HOMIZI'),
    'photo', null,
    'gender', them.gender::text,
    'food', them.food::text,
    'smoking', them.smoking::text,
    'drinking', them.drinking::text,
    'cleanliness', them.cleanliness::text,
    'cooking', them.cooking::text,
    'pets', them.pets,
    'office', them.office_address,
    'move_in', to_char(them.move_in_month, 'YYYY-MM-DD'),
    'max_budget', them.max_budget,
    'city', them.city,
    'auto_post', them.auto_post_profile
  );
  return private.pack_score(state, jsonb_build_object(
    'matched_user_id', them.user_id,
    'matched_name', coalesce(them_name, 'HOMIZI'),
    'mate', mate
  ));
end;
$$;

create or replace function private.score_tenant(p_owner uuid, p_listing uuid, p_tenant uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  home public.owner_listings;
  pref public.owner_prefs;
  seeker public.tenant_flats_profiles;
  seeker_name text;
  rw record;
  state jsonb := jsonb_build_object(
    'yes', '[]'::jsonb, 'no', '[]'::jsonb, 'factors', '[]'::jsonb,
    'matched', '[]'::jsonb, 'earned', 0, 'possible', 0
  );
  v_ok boolean;
  v_detail text;
  v_skip boolean;
  person jsonb;
begin
  if p_owner = p_tenant then
    return null;
  end if;
  select * into home from public.owner_listings where owner_listing_id = p_listing;
  if not found or home.user_id <> p_owner or not home.accurate_matching then
    return null;
  end if;
  if home.status::text <> 'published' then
    return null;
  end if;
  select * into pref from public.owner_prefs where owner_listing_id = p_listing;
  if not found then
    return null;
  end if;
  select * into seeker from public.tenant_flats_profiles where user_id = p_tenant;
  if not found or not seeker.auto_post_seeker then
    return null;
  end if;
  if seeker.city is null or lower(btrim(seeker.city)) <> lower(btrim(home.city)) then
    return null;
  end if;
  select full_name into seeker_name from public.users where user_id = p_tenant;
  for rw in
    select * from private.blended_weight_rows(p_owner, 'tenant', 'owner_pref_to_tenant_flats')
  loop
    v_skip := case rw.pref_column
      when 'pref_looking_for' then pref.pref_looking_for is null
      when 'pref_smoker_allowed' then pref.pref_smoker_allowed is null
      when 'pref_drinker_allowed' then pref.pref_drinker_allowed is null
      when 'pref_late_coming_allowed' then pref.pref_late_coming_allowed is null
      else true
    end;
    if v_skip then
      continue;
    end if;
    v_ok := false;
    v_detail := rw.pref_column;
    if rw.pref_column = 'pref_looking_for' then
      v_ok := seeker.tenant_type is not null and pref.pref_looking_for = seeker.tenant_type;
      v_detail := 'Looking for ' || coalesce(seeker.tenant_type::text, 'not set');
    elsif rw.pref_column = 'pref_smoker_allowed' then
      if pref.pref_smoker_allowed then
        v_ok := true;
        v_detail := 'Smoker allowed';
      else
        v_ok := seeker.smoker = false;
        v_detail := case when seeker.smoker = false then 'Not a Smoker' else 'Smoker' end;
      end if;
    elsif rw.pref_column = 'pref_drinker_allowed' then
      if pref.pref_drinker_allowed then
        v_ok := true;
        v_detail := 'Drinker allowed';
      else
        v_ok := seeker.drinker = false;
        v_detail := case when seeker.drinker = false then 'Not a Drinker' else 'Drinker' end;
      end if;
    elsif rw.pref_column = 'pref_late_coming_allowed' then
      if pref.pref_late_coming_allowed then
        v_ok := true;
        v_detail := 'Late coming allowed';
      else
        v_ok := seeker.wake_type::text = 'early_awake';
        v_detail := coalesce(seeker.wake_type::text, '');
      end if;
    end if;
    state := private.push_fit(
      state->'yes', state->'no', state->'factors',
      private.json_texts(state->'matched'),
      (state->>'earned')::int, (state->>'possible')::int,
      rw.pref_column,
      case rw.pref_column
        when 'pref_looking_for' then 'Looking for'
        when 'pref_smoker_allowed' then 'Smoker'
        when 'pref_drinker_allowed' then 'Drinker'
        when 'pref_late_coming_allowed' then 'Late coming'
        else rw.pref_column
      end,
      v_ok, rw.weight, v_detail
    );
  end loop;
  person := jsonb_build_object(
    'user_id', seeker.user_id,
    'name', coalesce(seeker_name, 'HOMIZI'),
    'city', seeker.city,
    'office', seeker.office_address,
    'tenant_type', seeker.tenant_type::text,
    'smoker', seeker.smoker,
    'drinker', seeker.drinker,
    'wake', seeker.wake_type::text,
    'food', seeker.food::text,
    'pets', seeker.pets,
    'cooking', seeker.cooking,
    'languages', to_jsonb(seeker.languages),
    'dob', to_char(seeker.dob, 'YYYY-MM-DD'),
    'auto_post', seeker.auto_post_seeker
  );
  return private.pack_score(state, jsonb_build_object(
    'matched_user_id', seeker.user_id,
    'matched_name', coalesce(seeker_name, 'HOMIZI'),
    'listing_id', home.owner_listing_id,
    'seeker', person
  ));
end;
$$;

create or replace function private.sorted_matches(p_rows jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce((
    select jsonb_agg(elem order by (elem->>'score')::int desc, elem->>'listing_id', elem->>'matched_user_id')
      from jsonb_array_elements(coalesce(p_rows, '[]'::jsonb)) elem
  ), '[]'::jsonb);
$$;

create or replace function public.list_flat_matches()
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  v_city text;
  v_pref uuid;
  rec record;
  blob jsonb;
  out jsonb := '[]'::jsonb;
begin
  if me is null then
    return '[]'::jsonb;
  end if;
  select city into v_city from public.tenant_flats_profiles where user_id = me;
  select tenant_flats_pref_id into v_pref from public.tenant_flats_prefs where user_id = me;
  if v_city is null or btrim(v_city) = '' or v_pref is null then
    return '[]'::jsonb;
  end if;
  delete from public.matches where seeker_user_id = me and match_type = 'flat';
  for rec in
    select id, kind
      from (
        select owner_listing_id as id, 'owner'::text as kind, city, user_id, status::text as status
          from public.owner_listings
        union all
        select broker_listing_id, 'broker', city, user_id, status::text
          from public.broker_listings
        union all
        select pg_id, 'pg', city, user_id, status::text
          from public.pg_listings
      ) homes
     where homes.status = 'published'
       and homes.user_id <> me
       and lower(btrim(homes.city)) = lower(btrim(v_city))
  loop
    blob := private.score_home(me, rec.id, rec.kind);
    if blob is null then
      continue;
    end if;
    insert into public.matches (
      pref_kind, pref_id, seeker_user_id, matched_user_id,
      matched_listing_id, matched_listing_kind, match_type,
      matched_on, match_score, fits
    ) values (
      'tenant_flats',
      v_pref,
      me,
      (blob->'home'->>'user_id')::uuid,
      rec.id,
      rec.kind::public.listing_kind,
      'flat',
      private.json_texts(blob->'matched_on'),
      (blob->>'score')::int,
      blob->'fits'
    );
    out := out || jsonb_build_array(jsonb_build_object(
      'score', blob->'score',
      'matched_user_id', blob->'home'->'user_id',
      'matched_name', blob->'home'->'owner_name',
      'listing_id', rec.id,
      'listing_kind', rec.kind,
      'match_type', 'flat',
      'matched_on', blob->'matched_on',
      'fits', blob->'fits',
      'home', blob->'home'
    ));
  end loop;
  return private.sorted_matches(out);
end;
$$;

create or replace function public.list_flatmate_matches()
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  v_city text;
  v_pref uuid;
  rec record;
  blob jsonb;
  out jsonb := '[]'::jsonb;
begin
  if me is null then
    return '[]'::jsonb;
  end if;
  select city into v_city from public.tenant_flatmate_profiles where user_id = me;
  select flatmate_pref_id into v_pref from public.tenant_flatmate_prefs where user_id = me;
  if v_city is null or btrim(v_city) = '' or v_pref is null then
    return '[]'::jsonb;
  end if;
  delete from public.matches where seeker_user_id = me and match_type = 'flatmate';
  for rec in
    select user_id
      from public.tenant_flatmate_profiles
     where auto_post_profile
       and user_id <> me
       and lower(btrim(city)) = lower(btrim(v_city))
  loop
    blob := private.score_mate(me, rec.user_id);
    if blob is null then
      continue;
    end if;
    insert into public.matches (
      pref_kind, pref_id, seeker_user_id, matched_user_id,
      matched_listing_id, matched_listing_kind, match_type,
      matched_on, match_score, fits
    ) values (
      'tenant_flatmate',
      v_pref,
      me,
      rec.user_id,
      null,
      null,
      'flatmate',
      private.json_texts(blob->'matched_on'),
      (blob->>'score')::int,
      blob->'fits'
    );
    out := out || jsonb_build_array(jsonb_build_object(
      'score', blob->'score',
      'matched_user_id', blob->'matched_user_id',
      'matched_name', blob->'matched_name',
      'listing_id', null,
      'listing_kind', null,
      'match_type', 'flatmate',
      'matched_on', blob->'matched_on',
      'fits', blob->'fits',
      'mate', blob->'mate'
    ));
  end loop;
  return private.sorted_matches(out);
end;
$$;

create or replace function public.list_tenant_matches()
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
  home record;
  seeker record;
  blob jsonb;
  out jsonb := '[]'::jsonb;
begin
  if me is null then
    return '[]'::jsonb;
  end if;
  delete from public.matches where seeker_user_id = me and match_type = 'tenant';
  for home in
    select l.owner_listing_id, p.owner_pref_id
      from public.owner_listings l
      join public.owner_prefs p on p.owner_listing_id = l.owner_listing_id
     where l.user_id = me
       and l.accurate_matching
       and l.status = 'published'
  loop
    for seeker in
      select t.user_id
        from public.tenant_flats_profiles t
       where t.auto_post_seeker
         and t.user_id <> me
    loop
      blob := private.score_tenant(me, home.owner_listing_id, seeker.user_id);
      if blob is null then
        continue;
      end if;
      insert into public.matches (
        pref_kind, pref_id, seeker_user_id, matched_user_id,
        matched_listing_id, matched_listing_kind, match_type,
        matched_on, match_score, fits
      ) values (
        'owner',
        home.owner_pref_id,
        me,
        seeker.user_id,
        home.owner_listing_id,
        'owner',
        'tenant',
        private.json_texts(blob->'matched_on'),
        (blob->>'score')::int,
        blob->'fits'
      );
      out := out || jsonb_build_array(jsonb_build_object(
        'score', blob->'score',
        'matched_user_id', blob->'matched_user_id',
        'matched_name', blob->'matched_name',
        'listing_id', blob->'listing_id',
        'listing_kind', 'owner',
        'match_type', 'tenant',
        'matched_on', blob->'matched_on',
        'fits', blob->'fits',
        'seeker', blob->'seeker'
      ));
    end loop;
  end loop;
  return private.sorted_matches(out);
end;
$$;

revoke all on function private.learned_multiplier(uuid, text, text) from public, anon, authenticated;
revoke all on function private.blended_weight_rows(uuid, text, text) from public, anon, authenticated;
revoke all on function private.json_texts(jsonb) from public, anon, authenticated;
revoke all on function private.text_subset(text[], text[]) from public, anon, authenticated;
revoke all on function private.commute_minutes(text, text) from public, anon, authenticated;
revoke all on function private.home_blob(uuid, text) from public, anon, authenticated;
revoke all on function private.push_fit(jsonb, jsonb, jsonb, text[], integer, integer, text, text, boolean, integer, text) from public, anon, authenticated;
revoke all on function private.pack_score(jsonb, jsonb) from public, anon, authenticated;
revoke all on function private.score_home(uuid, uuid, text) from public, anon, authenticated;
revoke all on function private.score_mate(uuid, uuid) from public, anon, authenticated;
revoke all on function private.score_tenant(uuid, uuid, uuid) from public, anon, authenticated;
revoke all on function private.sorted_matches(jsonb) from public, anon, authenticated;

revoke all on function public.list_flat_matches() from public, anon;
revoke all on function public.list_flatmate_matches() from public, anon;
revoke all on function public.list_tenant_matches() from public, anon;
grant execute on function public.list_flat_matches() to authenticated;
grant execute on function public.list_flatmate_matches() to authenticated;
grant execute on function public.list_tenant_matches() to authenticated;
