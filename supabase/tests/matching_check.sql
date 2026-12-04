-- Scores, same-city filter, unanswered fields, and the learning blend.
-- Runs after the migrations, as the table owner, then as authenticated.

insert into auth.users (id) values
  ('01000000-0000-4000-8000-000000000001'),
  ('01000000-0000-4000-8000-000000000002'),
  ('01000000-0000-4000-8000-000000000003');

insert into public.users (user_id, full_name, email, phone) values
  ('01000000-0000-4000-8000-000000000001', 'Ananya Deshpande', 'seeker.match@example.in', '+919811110001'),
  ('01000000-0000-4000-8000-000000000002', 'Budget Only', 'budget.match@example.in', '+919811110002'),
  ('01000000-0000-4000-8000-000000000003', 'Suresh Kulkarni', 'owner.match@example.in', '+919811110003');

insert into public.tenant_flats_profiles (user_id, city, auto_post_seeker, tenant_type, smoker, drinker, wake_type)
values
  ('01000000-0000-4000-8000-000000000001', 'Ahmedabad', true, 'bachelor', false, false, 'early_awake'),
  ('01000000-0000-4000-8000-000000000002', 'Ahmedabad', true, 'bachelor', false, false, 'early_awake');

insert into public.tenant_flats_prefs (
  tenant_flats_id, user_id, pref_areas, pref_listing_type, pref_bhk,
  pref_occupancy_type, pref_furnishing, pref_amenities, pref_max_budget,
  pref_commute_from, pref_max_commute_min, pref_parking
)
select tenant_flats_id, user_id,
       array['Navrangpura'],
       array['full_flat']::public.pref_listing_type[],
       array['2']::public.bhk_type[],
       'full_flat',
       'furnished',
       array['Lift'],
       15000,
       'Navrangpura, Ahmedabad',
       30,
       'bike'
  from public.tenant_flats_profiles
 where user_id = '01000000-0000-4000-8000-000000000001';

insert into public.tenant_flats_prefs (
  tenant_flats_id, user_id, pref_max_budget
)
select tenant_flats_id, user_id, 1000
  from public.tenant_flats_profiles
 where user_id = '01000000-0000-4000-8000-000000000002';

insert into public.owner_listings (
  owner_listing_id, user_id, listing_type, title, city, area, pincode, bhk,
  rent, furniture, amenities, parking, status, consent_accepted
) values (
  '01000000-0000-4000-8000-000000000011',
  '01000000-0000-4000-8000-000000000003',
  'full_flat',
  '2 BHK, Sai Residency, Navrangpura',
  'Ahmedabad',
  'Navrangpura',
  '380009',
  '2',
  14000,
  array['Bed', 'Wardrobe', 'Sofa', 'Dining table', 'Fridge'],
  array['Lift', 'Security'],
  'bike',
  'published',
  true
), (
  '01000000-0000-4000-8000-000000000012',
  '01000000-0000-4000-8000-000000000003',
  'shared_room',
  'Far shared room',
  'Ahmedabad',
  'Bopal',
  '380058',
  '1',
  90000,
  array[]::text[],
  array[]::text[],
  'none',
  'published',
  true
), (
  '01000000-0000-4000-8000-000000000013',
  '01000000-0000-4000-8000-000000000003',
  'full_flat',
  'Pune flat',
  'Pune',
  'Kothrud',
  '411038',
  '2',
  14000,
  array['Bed', 'Wardrobe', 'Sofa', 'Dining table'],
  array['Lift'],
  'bike',
  'published',
  true
);

-- The RLS fixture also publishes Ahmedabad homes. This check only scores its own.
delete from public.pg_listings;
delete from public.broker_listings;
delete from public.owner_listings
 where owner_listing_id not in (
   '01000000-0000-4000-8000-000000000011',
   '01000000-0000-4000-8000-000000000012',
   '01000000-0000-4000-8000-000000000013'
 );

-- set_updated_at keeps a fixed search_path.
do $$
begin
  if not exists (
    select 1
      from pg_proc p
      join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public'
       and p.proname = 'set_updated_at'
       and exists (
         select 1 from unnest(coalesce(p.proconfig, array[]::text[])) cfg
          where cfg like 'search_path=%'
       )
  ) then
    raise exception 'set_updated_at is missing a search_path';
  end if;
end $$;

update auth._uid set id = '01000000-0000-4000-8000-000000000001';
set role authenticated;

do $$
declare
  rows jsonb := public.list_flat_matches();
  perfect int;
  pune int;
  seen int;
begin
  select count(*) into seen from jsonb_array_elements(rows);
  if seen <> 2 then
    raise exception 'same-city homes expected 2, saw %', seen;
  end if;
  select (elem->>'score')::int into perfect
    from jsonb_array_elements(rows) elem
   where elem->>'listing_id' = '01000000-0000-4000-8000-000000000011';
  if perfect <> 100 then
    raise exception 'fitting Navrangpura flat expected 100, saw %', perfect;
  end if;
  select count(*) into pune
    from jsonb_array_elements(rows) elem
   where elem->>'listing_id' = '01000000-0000-4000-8000-000000000013';
  if pune <> 0 then
    raise exception 'a Pune home was shown to an Ahmedabad seeker';
  end if;
end $$;

reset role;
update auth._uid set id = '01000000-0000-4000-8000-000000000002';
set role authenticated;

do $$
declare
  rows jsonb := public.list_flat_matches();
  score int;
  fits int;
  seen int;
begin
  select count(*) into seen from jsonb_array_elements(rows);
  if seen <> 2 then
    raise exception 'budget-only seeker should still see both Ahmedabad homes, saw %', seen;
  end if;
  select (elem->>'score')::int, jsonb_array_length(elem->'fits')
    into score, fits
    from jsonb_array_elements(rows) elem
   where elem->>'listing_id' = '01000000-0000-4000-8000-000000000011';
  if score <> 0 or fits <> 1 then
    raise exception 'unanswered fields should leave only budget, score 0, saw % / % fits', score, fits;
  end if;
end $$;

reset role;

-- Learning: 4 likes at credit 1 and 6 passes at credit 0 on one rule.
insert into public.match_signals (user_id, side, target_id, action, score, factors)
select '01000000-0000-4000-8000-000000000001',
       'flat',
       ('02000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
       case when g <= 4 then 'like' else 'pass' end,
       50,
       '[{"key":"pref_areas","credit":1}]'::jsonb
  from generate_series(1, 4) g;

insert into public.match_signals (user_id, side, target_id, action, score, factors)
select '01000000-0000-4000-8000-000000000001',
       'flat',
       ('02000000-0000-4000-8000-' || lpad(g::text, 12, '0'))::uuid,
       'pass',
       20,
       '[{"key":"pref_areas","credit":0}]'::jsonb
  from generate_series(5, 10) g;

select private.relearn(
  '01000000-0000-4000-8000-000000000001'::uuid,
  'flat'
);

do $$
declare
  mult numeric;
  total int;
begin
  select multiplier into mult
    from public.learned_weights
   where user_id = '01000000-0000-4000-8000-000000000001'
     and side = 'flat'
     and factor = 'pref_areas';
  if mult <> 1.27 then
    raise exception 'learned multiplier expected 1.27, saw %', mult;
  end if;
  select sum(weight) into total
    from private.blended_weight_rows(
      '01000000-0000-4000-8000-000000000001'::uuid,
      'flat',
      'tenant_flats_pref_to_listings'
    );
  if total <> 100 then
    raise exception 'blended flat weights should sum to 100, saw %', total;
  end if;
end $$;

-- A skip on a real home records a pass. A chat then replaces it with a contact.
update auth._uid set id = '01000000-0000-4000-8000-000000000001';
set role authenticated;

insert into public.swipes (user_id, listing_id, listing_kind, action, via)
values (
  '01000000-0000-4000-8000-000000000001',
  '01000000-0000-4000-8000-000000000011',
  'owner',
  'skip',
  'button'
);

reset role;

do $$
declare
  act text;
begin
  select action into act
    from public.match_signals
   where user_id = '01000000-0000-4000-8000-000000000001'
     and side = 'flat'
     and target_id = '01000000-0000-4000-8000-000000000011';
  if act <> 'pass' then
    raise exception 'a skip should store a pass, saw %', act;
  end if;
end $$;

update auth._uid set id = '01000000-0000-4000-8000-000000000001';
set role authenticated;

insert into public.chats (from_user_id, to_user_id, listing_id, listing_kind, first_message)
values (
  '01000000-0000-4000-8000-000000000001',
  '01000000-0000-4000-8000-000000000003',
  '01000000-0000-4000-8000-000000000011',
  'owner',
  'Hello Suresh, I am interested.'
);

reset role;

do $$
declare
  act text;
begin
  select action into act
    from public.match_signals
   where user_id = '01000000-0000-4000-8000-000000000001'
     and side = 'flat'
     and target_id = '01000000-0000-4000-8000-000000000011';
  if act <> 'contact' then
    raise exception 'a chat start should store a contact, saw %', act;
  end if;
end $$;
