-- Learned weights. The same idea as the old app's question_rules_and_learning
-- migration, fitted to v2's matching_rules.
--
-- A like, an "I am interested", or a chat start is a positive signal.
-- A skip is a pass. A save is ignored.
-- From 10 signals on a rule (at least 3 positive and 3 passes) that rule's
-- multiplier moves between 0.6 and 1.4:
--   lift  = average credit on positives minus average credit on passes
--   trust = n / (n + 20)
--   multiplier = clamp(1 + 0.8 * lift * trust, 0.6, 1.4)
-- list_*_matches blends that multiplier into the seeded weight and scales
-- the rule set so it still sums to 100.
-- No external model. Apply after 20261204202000. No secrets.

create table if not exists public.match_signals (
  user_id    uuid not null references public.users (user_id) on delete cascade,
  side       text not null check (side in ('flat', 'flatmate', 'tenant')),
  target_id  uuid not null,
  action     text not null check (action in ('like', 'pass', 'contact')),
  score      integer,
  factors    jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default pg_catalog.now(),
  primary key (user_id, side, target_id)
);

alter table public.match_signals enable row level security;
drop policy if exists match_signals_read on public.match_signals;
create policy match_signals_read on public.match_signals
  for select to authenticated
  using (user_id = (select auth.uid()));
revoke insert, update, delete on public.match_signals from anon, authenticated;
grant select on public.match_signals to authenticated, service_role;

create index if not exists match_signals_user_idx
  on public.match_signals (user_id, side);

create or replace function private.relearn(p_user uuid, p_side text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_side not in ('flat', 'flatmate', 'tenant') then
    return;
  end if;
  delete from public.learned_weights
   where user_id = p_user and side = p_side;
  insert into public.learned_weights (user_id, side, factor, multiplier, evidence, updated_at)
  with f as (
    select s.action,
           e->>'key' as k,
           (e->>'credit')::numeric as c
      from public.match_signals s
      cross join lateral jsonb_array_elements(s.factors) e
     where s.user_id = p_user
       and s.side = p_side
       and e->>'credit' is not null
  ), g as (
    select k,
           count(*) filter (where action in ('like', 'contact')) as nl,
           count(*) filter (where action = 'pass') as np,
           avg(c) filter (where action in ('like', 'contact')) as al,
           avg(c) filter (where action = 'pass') as ap
      from f
     group by k
  )
  select p_user,
         p_side,
         k,
         case
           when nl >= 3 and np >= 3 and nl + np >= 10 then
             greatest(0.6, least(1.4, round(
               1 + 0.8 * (al - ap) * ((nl + np)::numeric / (nl + np + 20)),
               2
             )))
           else 1.0
         end,
         (nl + np)::int,
         pg_catalog.now()
    from g;
end;
$$;

create or replace function private.remember_signal(
  p_user uuid,
  p_side text,
  p_target uuid,
  p_action text,
  p_blob jsonb
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_blob is null or p_side is null or p_target is null then
    return;
  end if;
  insert into public.match_signals (user_id, side, target_id, action, score, factors)
  values (
    p_user,
    p_side,
    p_target,
    p_action,
    (p_blob->>'score')::int,
    coalesce(p_blob->'factors', '[]'::jsonb)
  )
  on conflict (user_id, side, target_id) do update
    set action = excluded.action,
        score = excluded.score,
        factors = excluded.factors,
        created_at = pg_catalog.now();
  perform private.relearn(p_user, p_side);
end;
$$;

-- Likes, interested taps, and skips. A save does not teach the model.
create or replace function private.capture_swipe_signal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  who uuid;
  act text;
  side text;
  target uuid;
  blob jsonb;
begin
  if tg_op = 'DELETE' then
    who := old.user_id;
    if old.listing_id is not null and old.action::text in ('interested', 'like', 'skip') then
      delete from public.match_signals
       where user_id = who and side = 'flat' and target_id = old.listing_id;
      perform private.relearn(who, 'flat');
    elsif old.target_user_id is not null and old.action::text = 'like' then
      delete from public.match_signals
       where user_id = who and side = 'flatmate' and target_id = old.target_user_id;
      perform private.relearn(who, 'flatmate');
    end if;
    return null;
  end if;
  if auth.uid() is distinct from new.user_id then
    return null;
  end if;
  if new.action::text = 'save' then
    return null;
  end if;
  act := case new.action::text
    when 'skip' then 'pass'
    when 'like' then 'like'
    when 'interested' then 'like'
    else null
  end;
  if act is null then
    return null;
  end if;
  if new.listing_id is not null then
    side := 'flat';
    target := new.listing_id;
    blob := private.score_home(new.user_id, new.listing_id, new.listing_kind::text);
  elsif new.target_user_id is not null then
    side := 'flatmate';
    target := new.target_user_id;
    blob := private.score_mate(new.user_id, new.target_user_id);
  else
    return null;
  end if;
  perform private.remember_signal(new.user_id, side, target, act, blob);
  return null;
exception
  when others then
    raise warning 'capture_swipe_signal skipped: %', sqlerrm;
    return null;
end;
$$;

-- Starting a chat is a contact, a positive signal, on the home or the person.
create or replace function private.capture_chat_signal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  side text;
  target uuid;
  blob jsonb;
begin
  if tg_op <> 'INSERT' then
    return null;
  end if;
  if auth.uid() is distinct from new.from_user_id then
    return null;
  end if;
  if new.listing_id is not null then
    side := 'flat';
    target := new.listing_id;
    blob := private.score_home(new.from_user_id, new.listing_id, new.listing_kind::text);
  else
    side := 'flatmate';
    target := new.to_user_id;
    blob := private.score_mate(new.from_user_id, new.to_user_id);
  end if;
  perform private.remember_signal(new.from_user_id, side, target, 'contact', blob);
  return null;
exception
  when others then
    raise warning 'capture_chat_signal skipped: %', sqlerrm;
    return null;
end;
$$;

drop trigger if exists swipes_capture_signal on public.swipes;
create trigger swipes_capture_signal
  after insert or update of action or delete on public.swipes
  for each row execute function private.capture_swipe_signal();

drop trigger if exists chats_capture_signal on public.chats;
create trigger chats_capture_signal
  after insert on public.chats
  for each row execute function private.capture_chat_signal();

create or replace function public.reset_learned_weights()
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then
    return;
  end if;
  delete from public.learned_weights where user_id = me;
  delete from public.match_signals where user_id = me;
end;
$$;

create or replace function public.my_learned_weights()
returns table (side text, factor text, multiplier numeric, evidence integer)
language sql
stable
security definer
set search_path = ''
as $$
  select w.side, w.factor, w.multiplier, w.evidence
    from public.learned_weights w
   where w.user_id = auth.uid()
   order by w.side, abs(w.multiplier - 1) desc, w.factor;
$$;

revoke all on function private.relearn(uuid, text) from public, anon, authenticated;
revoke all on function private.remember_signal(uuid, text, uuid, text, jsonb) from public, anon, authenticated;
revoke all on function private.capture_swipe_signal() from public, anon, authenticated;
revoke all on function private.capture_chat_signal() from public, anon, authenticated;
revoke all on function public.reset_learned_weights() from public, anon;
revoke all on function public.my_learned_weights() from public, anon;
grant execute on function public.reset_learned_weights() to authenticated;
grant execute on function public.my_learned_weights() to authenticated;
