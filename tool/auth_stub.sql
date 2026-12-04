-- Local Postgres stand-in for Supabase auth. Not a migration.
-- The hosted project already has auth.users, auth.uid(), anon, authenticated
-- and service_role. Do not run this file there.

create schema if not exists auth;

create table if not exists auth.users (
  id uuid primary key
);

create table if not exists auth._uid (
  id uuid
);

insert into auth._uid (id) values (null);

create or replace function auth.uid() returns uuid
language sql stable security definer set search_path = auth, public as $$
  select id from auth._uid limit 1;
$$;

do $$ begin
  create role anon nologin noinherit;
exception when duplicate_object then null;
end $$;

do $$ begin
  create role authenticated nologin noinherit;
exception when duplicate_object then null;
end $$;

do $$ begin
  create role service_role nologin noinherit bypassrls;
exception when duplicate_object then null;
end $$;

grant usage on schema auth to anon, authenticated, service_role;
grant execute on function auth.uid() to anon, authenticated, service_role;
