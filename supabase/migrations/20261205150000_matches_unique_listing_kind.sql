-- Listings live in three tables (owner, broker, PG), so two different homes
-- can share the same uuid. The old unique index ignored the listing kind and
-- made list_flat_matches fail with a duplicate key error in that case.
-- No function in this project uses ON CONFLICT against this index, so nothing
-- else changes. Keeps the same rows; only the key gets wider. Matches with no
-- listing (flatmate / tenant) have a null kind and a null listing id together
-- (table check), so they still dedupe on the three other columns.

drop index if exists public.matches_unique_idx;

create unique index matches_unique_idx
  on public.matches (
    pref_kind,
    pref_id,
    matched_user_id,
    coalesce(matched_listing_kind, 'owner'::public.listing_kind),
    coalesce(matched_listing_id, '00000000-0000-0000-0000-000000000000'::uuid)
  );
