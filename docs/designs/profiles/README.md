# Profile page designs (spec section 4.8)

Four roles, each with three images at 390 × 844 width (2× scale). The live, clickable versions are on the design canvas, row 15.

| Role | My profile · Edit | My profile · View | Seen by a visitor |
|---|---|---|---|
| Tenant (flatmate seeker) | `tenant_1_my_profile_edit.png` | `tenant_2_my_profile_view.png` | `tenant_3_seen_by_visitor.png` |
| Owner | `owner_1_…` | `owner_2_…` | `owner_3_…` |
| PG owner | `pg_owner_1_…` | `pg_owner_2_…` | `pg_owner_3_…` |
| Broker | `broker_1_…` | `broker_2_…` | `broker_3_…` |

`all_profiles_overview.png` shows all of them side by side.

## Rules applied from the spec
- **Visitor view (4.7):**
  - It's the same page as the person's own **View** tab.
  - There are no edit options and no Account section: no email, phone, switch role, privacy or log out.
  - Visitor actions are **✉ Message** and **♥ Like**. Message opens the message box with the drafted first message (4.5).
- **HOMIZI fits:**
  - Only the visitor view shows it: ✓ rows first, then ✗ rows.
  - Each row shows its weight from `matching_rules`.
  - The values come from `matches.fits`.
- **Footers (4.4), one per role:**

  | Role | Footer tabs |
  |---|---|
  | Flatmate seeker | Home · Search · Roommates · Chats · Profile |
  | Flat seeker | Home · Search · Chats · Profile |
  | Owner | Home · My Listings · Matches · Chats · Profile |
  | Broker | Home · Listings · Leads · Chats · Profile |
  | PG owner | Home · My PG · Enquiries · Chats · Profile |

  A visitor view uses the *visitor's* footer: a tenant opening an owner's profile from Search keeps the tenant footer.
- **Back button and colours:** one Back button per page. Colours come from `HomiziColors` only.

## Where each section's data comes from

| Section on the page | Table and columns |
|---|---|
| Name, photo | `users.full_name`, `users.profile_photo` (+ `users.photos`, see below) |
| Account (own page only) | `users.email`, `users.phone`. Shown masked. Never shown to visitors |
| Tenant: About me | `tenant_flatmate_profiles`: `gender`, `office_address`, `move_in_month`, `max_budget`, `auto_post_profile` |
| Tenant: My habits | `tenant_flatmate_profiles`: `food`, `smoking`, `drinking`, `cleanliness`, `cooking`, `pets` |
| Tenant: Roommate I want | `tenant_flatmate_prefs`: all `pref_*` columns. Opens the existing Preferences screen |
| Owner: My listings | `owner_listings`: `title`, `listing_type`, `bhk`, `rent`, `deposit`, `maintenance`, `furniture`, `parking`, `living_there`, `status`, `photos` |
| Owner: Preference of owner | `owner_listings.accurate_matching` + `owner_prefs`: `pref_looking_for`, `pref_smoker_allowed`, `pref_drinker_allowed`, `pref_late_coming_allowed` |
| PG: My PG | `pg_listings`: `pg_name`, `area`, `landmark`, `pincode`, `status` |
| PG: Sharings and prices | `pg_listings`: `sharing_single/double/triple` and each one's `*_rent`, `*_deposit`, `*_maintenance` |
| PG: Furniture, amenities, parking | `pg_listings`: `furniture`, `amenities`, `parking` |
| Broker: My listings | `broker_listings`: same as owner, plus `brokerage`, `per_person_rent`, `persons_leaving`, `persons_required` |
| Office commute · Nearby | Commute is worked out from the visitor's `office_address` to the listing. Nearby places come from `nearby_places` (metro, bus, market, hospital, school) |

## Not in the 13 tables yet
1. **Up to 6 photos and 3 short prompt answers per person.** These make the page feel like a person, not a form.
   - `db/homizi_profile_extras.sql` adds `users.photos` and `users.prompts`, and puts both in `public_profiles`.
   - It's tested on top of `homizi_schema.sql`. Apply it only after Deep says yes.
2. **"Replies in about N min"** on the owner, PG and broker pages. `chats` only stores the first message, so this can't be worked out yet (open question 6). Hide that line until a messages table exists.
3. **Age, city and languages** are only in `tenant_flats_profiles`, not in `tenant_flatmate_profiles`, so the flatmate page doesn't show them. Add them there if Deep wants them.
