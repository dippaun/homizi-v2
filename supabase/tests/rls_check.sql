-- RLS and constraint checks for the default Homizi migration.
-- Runs as the table owner, then SET ROLE so policies apply.
-- Expects tool/auth_stub.sql and the schema migration already applied.

insert into auth.users (id) values
  ('11111111-1111-4111-8111-111111111111'),
  ('22222222-2222-4222-8222-222222222222');

update auth._uid set id = '11111111-1111-4111-8111-111111111111';

set role authenticated;
insert into public.users (user_id, full_name, email, phone, profile_photo)
values (
  '11111111-1111-4111-8111-111111111111',
  'Ananya Deshpande',
  'ananya.deshpande@example.in',
  '+919812340001',
  'sample:ananya'
);
reset role;

update auth._uid set id = '22222222-2222-4222-8222-222222222222';
set role authenticated;
insert into public.users (user_id, full_name, email, phone)
values (
  '22222222-2222-4222-8222-222222222222',
  'Suresh Kulkarni',
  'suresh.kulkarni@example.in',
  '+919812340002'
);
reset role;

-- A signed-in person cannot insert a row for someone else.
update auth._uid set id = '11111111-1111-4111-8111-111111111111';
set role authenticated;
do $$
begin
  insert into public.users (user_id, full_name, email, phone)
  values (
    '22222222-2222-4222-8222-222222222222',
    'Stolen',
    'stolen@example.in',
    '+919812340099'
  );
  raise exception 'cross-user insert should have been rejected';
exception
  when insufficient_privilege then
    null;
end $$;
reset role;

-- Own row only, through the users table.
update auth._uid set id = '11111111-1111-4111-8111-111111111111';
set role authenticated;
do $$
declare
  n int;
begin
  select count(*) into n from public.users;
  if n <> 1 then
    raise exception 'users RLS expected 1 row, saw %', n;
  end if;
  select count(*) into n from public.public_profiles;
  if n <> 2 then
    raise exception 'public_profiles expected both names, saw %', n;
  end if;
end $$;
reset role;

-- Phone shape and pincode shape.
do $$
begin
  insert into public.users (user_id, full_name, email, phone)
  values ('11111111-1111-4111-8111-111111111111', 'Bad', 'bad@example.in', '+911234567890');
  raise exception 'phone check should have failed';
exception
  when check_violation then
    null;
end $$;

update auth._uid set id = '11111111-1111-4111-8111-111111111111';
set role authenticated;

insert into public.tenant_flats_profiles (user_id, city, auto_post_seeker, tenant_type, smoker, drinker, wake_type)
values (
  '11111111-1111-4111-8111-111111111111',
  'Ahmedabad',
  true,
  'bachelor',
  false,
  false,
  'early_awake'
);

insert into public.owner_listings (
  user_id, listing_type, area, pincode, bhk, rent, title, status, consent_accepted, parking
) values (
  '11111111-1111-4111-8111-111111111111',
  'full_flat',
  'Navrangpura',
  '380009',
  '2',
  14000,
  '2 BHK, Navrangpura',
  'published',
  true,
  'bike'
);

insert into public.owner_listings (
  user_id, listing_type, area, pincode, title, status
) values (
  '11111111-1111-4111-8111-111111111111',
  'full_flat',
  'Satellite',
  '380015',
  'Draft flat',
  'draft'
);

-- Row house / bungalow may publish with no rent and no consent (open question 1).
insert into public.owner_listings (
  user_id, listing_type, society_name, area, pincode, bhk, title, status, consent_accepted
) values (
  '11111111-1111-4111-8111-111111111111',
  'rowhouse',
  'Shree Bungalows',
  'Paldi',
  '380007',
  '3',
  'Row house, Paldi',
  'published',
  false
);

insert into public.tenant_flats_prefs (tenant_flats_id, user_id, pref_areas, pref_max_budget)
select tenant_flats_id, user_id, array['Navrangpura'], 15000
from public.tenant_flats_profiles
where user_id = '11111111-1111-4111-8111-111111111111';

reset role;

-- Full flat cannot publish without rent and consent.
do $$
begin
  insert into public.owner_listings (
    user_id, listing_type, title, status, consent_accepted
  ) values (
    '11111111-1111-4111-8111-111111111111',
    'full_flat',
    'Missing rent',
    'published',
    false
  );
  raise exception 'full flat publish without rent should have failed';
exception
  when check_violation then
    null;
end $$;

-- Bad pincode.
do $$
begin
  insert into public.owner_listings (
    user_id, listing_type, title, status, pincode, rent, consent_accepted
  ) values (
    '11111111-1111-4111-8111-111111111111',
    'full_flat',
    'Bad pin',
    'draft',
    '012345',
    10000,
    true
  );
  raise exception 'pincode check should have failed';
exception
  when check_violation then
    null;
end $$;

-- Visitor cannot read the other person's private prefs or draft.
update auth._uid set id = '22222222-2222-4222-8222-222222222222';
set role authenticated;
do $$
declare
  n int;
begin
  select count(*) into n from public.tenant_flats_prefs;
  if n <> 0 then
    raise exception 'prefs should be private, saw %', n;
  end if;
  select count(*) into n from public.owner_listings where status = 'draft';
  if n <> 0 then
    raise exception 'another person''s draft should be hidden, saw %', n;
  end if;
  select count(*) into n from public.owner_listings where status = 'published';
  if n <> 2 then
    raise exception 'published listings should be visible, saw %', n;
  end if;
  select count(*) into n from public.tenant_flats_profiles;
  if n <> 1 then
    raise exception 'auto-posted seeker should be visible, saw %', n;
  end if;
end $$;
reset role;

-- Turning auto-post off hides the seeker from the other person.
update auth._uid set id = '11111111-1111-4111-8111-111111111111';
set role authenticated;
update public.tenant_flats_profiles set auto_post_seeker = false
where user_id = '11111111-1111-4111-8111-111111111111';
reset role;

update auth._uid set id = '22222222-2222-4222-8222-222222222222';
set role authenticated;
do $$
declare
  n int;
begin
  select count(*) into n from public.tenant_flats_profiles;
  if n <> 0 then
    raise exception 'seeker with auto_post off should be hidden, saw %', n;
  end if;
end $$;
reset role;

-- Anon sees published listings only, and not users.
set role anon;
do $$
declare
  n int;
begin
  select count(*) into n from public.owner_listings;
  if n <> 2 then
    raise exception 'anon published count expected 2, saw %', n;
  end if;
  begin
    select count(*) into n from public.users;
    if n <> 0 then
      raise exception 'anon should not see users, saw %', n;
    end if;
  exception
    when insufficient_privilege then
      null;
  end;
end $$;
reset role;

-- Matches have no insert policy for signed-in users.
update auth._uid set id = '11111111-1111-4111-8111-111111111111';
set role authenticated;
do $$
begin
  insert into public.matches (
    pref_kind, pref_id, seeker_user_id, matched_user_id, match_type, match_score
  ) values (
    'tenant_flats',
    '33333333-3333-4333-8333-333333333333',
    '11111111-1111-4111-8111-111111111111',
    '22222222-2222-4222-8222-222222222222',
    'flat',
    80
  );
  raise exception 'client insert into matches should have been rejected';
exception
  when insufficient_privilege then
    null;
end $$;
reset role;

-- Rule weights still add up to 100 in each set.
do $$
declare
  bad int;
begin
  select count(*) into bad from (
    select rule_set
    from public.matching_rules
    group by rule_set
    having sum(weight) <> 100
  ) s;
  if bad <> 0 then
    raise exception 'a matching rule set does not add up to 100';
  end if;
  if (select count(*) from public.matching_rules) <> 21 then
    raise exception 'expected 21 matching rules';
  end if;
end $$;

-- PG publish needs at least one sharing. No consent column on pg_listings.
update auth._uid set id = '22222222-2222-4222-8222-222222222222';
set role authenticated;
insert into public.pg_listings (user_id, pg_name, area, pincode, sharing_single, single_rent, status)
values (
  '22222222-2222-4222-8222-222222222222',
  'Sunita PG',
  'Navrangpura',
  '380009',
  true,
  12000,
  'published'
);
reset role;

do $$
begin
  insert into public.pg_listings (user_id, pg_name, status, sharing_single, sharing_double, sharing_triple)
  values (
    '22222222-2222-4222-8222-222222222222',
    'Empty PG',
    'published',
    false,
    false,
    false
  );
  raise exception 'PG with no sharing should not publish';
exception
  when check_violation then
    null;
end $$;
