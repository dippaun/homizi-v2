-- ============================================================================
-- NOT APPLIED BY DEFAULT.
-- Do not move this file into supabase/migrations until Deep says yes.
-- `supabase db push` only runs supabase/migrations, so this file stays out.
-- It is the same change as docs/db/homizi_profile_extras.sql.
-- Run it by hand, after 20261204180000_homizi_schema.sql, only if Deep wants
-- up to 6 photos and 3 prompt answers on a profile.
-- No keys or secrets in this file.
-- ============================================================================

-- 1. Up to 6 profile photos (users.profile_photo stays as photo 1, the face photo).
alter table users add column if not exists photos text[] not null default '{}';
alter table users drop constraint if exists users_photos_max6;
alter table users add constraint users_photos_max6 check (cardinality(photos) <= 6);

-- 2. Answers to short prompts, e.g. [{"q":"The flatmate I am","a":"The one who reorders the water can."}]
--    At most 3, each answer at most 150 characters.
alter table users add column if not exists prompts jsonb not null default '[]';
create or replace function prompts_ok(p jsonb) returns boolean language sql immutable as $$
  select jsonb_typeof(p) = 'array' and jsonb_array_length(p) <= 3
     and not exists (select 1 from jsonb_array_elements(p) e
                      where jsonb_typeof(e) <> 'object' or coalesce(e->>'q','') = ''
                         or length(coalesce(e->>'a','')) not between 1 and 150)
$$;
alter table users drop constraint if exists users_prompts_ok;
alter table users add constraint users_prompts_ok check (prompts_ok(prompts));

-- 3. Visitors see photos and prompts through the public view (still no email or phone).
create or replace view public_profiles as
  select user_id, full_name, profile_photo, role, photos, prompts from users;
alter view public.public_profiles set (security_invoker = false);
grant select on public_profiles to authenticated;
