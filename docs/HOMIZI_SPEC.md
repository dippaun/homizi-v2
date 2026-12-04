# HOMIZI · Build Spec (flow, screens, matching engine, database)

> Built from the final diagram (`diagrams/homizi_design_flow.png` / `flow2.dot`) and the DB tables.
> Wording in quotes and spellings such as "Tenent" and "flatemate" are Deep's own and are kept on purpose for labels.
> Anything marked **(Homizi suggestion)** was added by Homizi, not by Deep, and can be changed.
> No keys, tokens or secrets belong in this repo.

## Contents
1. Overview
2. Keep current design
3. End-to-end flow per role
4. Screen-by-screen spec (incl. Profile pages)
5. Matching engine
6. DB schema (full SQL + ER diagram)
7. Open questions for Deep

---

## 1. Overview

**HOMIZI** is a Flutter web + Supabase rental and flatmate app for India. People find a flat, find a flatmate, or list a property (flat, shared room, row house, bungalow, PG). Every card shows a match score so people see only what fits them.

### Roles
| Role (as in the diagram) | What they do | DB role value |
|---|---|---|
| Tenant · Looking for Flats ("Tenent flats") | Searches homes, swipes property cards | `tenant_flats` |
| Tenant · Looking for Flatmate ("Tenent + flatemate") | Finds a roommate, swipes roommate cards | `tenant_flatmate` |
| Owner | Lists Shared Room / Full flats / Rowhouse / Bungalow | `owner` |
| Broker | Same steps as Owner plus brokerage; lists on behalf of owners | `broker` (Homizi suggestion: own table) |
| PG owner | Lists a PG with Single / Double / Triple sharing | `pg_owner` |

### Brand and build rules
- Colours only through `HomiziColors`: **orange `#F75620`**, **ink `#172033`**. No other hard-coded colours.
- Never white text on yellow.
- Use realistic Indian data (₹ rents, Ahmedabad areas like Navrangpura, +91 phone numbers, 6-digit pincodes).
- No NoBroker branding anywhere.
- **One Back button per page.**
- **Every flow ends on a confirmation screen** (for example the "Published" toast / success page).
- Reuse and reshape existing screens; only create a new screen when none exists.
- Razorpay stays on the demo gateway; no real payments.
- Diagram colour key (for reading the PNG): ink = screen/role · orange = action/preference table · indigo = database / one-role-only step · green = keep current design · sky = new Parking / Office commute steps · red = hidden items / negatives.

---

## 2. Keep current design

These pages keep the look of the current app. Only the content listed in this spec is added.

| Keep | Where it is used | Notes |
|---|---|---|
| **Homepage style** | "Before Selecting Role" page (tabs: Home, Profile) | Keep as is |
| **Search style** | "Show search of Homes" (flat finder) | Keep search UI |
| **Roommate finding style** | "Show Roommate page" | Keep roommate UI |
| **Property results after search** | Property results shown after search | Keep current result style; the new tinder card (section 4.5) is the card in it |
| **Preferences style** | Preference of Room Sharer, Roommate finder, Preference of owner | Keep the current preference screen layout |

---

## 3. End-to-end flow per role

### 3.0 Overall flow (mermaid)

```mermaid
flowchart TD
  splash[Splash Screen] --> reg["Registration<br/>mail & phone, profile photo, full name"]
  reg --> home["Homepage (before selecting role)<br/>tabs: Home, Profile"]
  home --> tenant[Tenant]
  home --> owner[Owner]
  home --> broker[Broker]
  home --> pg[PG owner]

  tenant --> flats[Looking for Flats]
  tenant --> mate[Looking for Flatmate]
  flats --> flatsd["Details: About you, Looking for,<br/>Budget (max rent), Office address, Preference"]
  flatsd --> fcom[Ask for Office commute]
  fcom --> prrs[Preference of Room Sharer]
  prrs --> scrs[Add for Scoring]
  scrs --> tauto["Automatically post profile<br/>so owner can see tenent as a seeker"]
  tauto --> ehomes["Show search of Homes<br/>(4 tabs)"]
  mate --> mated["Roommate choices (6)"]
  mated --> mcom[Ask for Office commute]
  mcom --> prrf[Roommate finder preferences]
  prrf --> scrf[Add for Scoring]
  scrf --> erm["Show Roommate page<br/>(5 tabs)"]

  owner --> what["What do you want to list?"]
  broker --> what
  what -->|Owner| sro[Shared Room - Owner only]
  what -->|Broker| srb[Shared Room - Broker only]
  what --> ff[Full flats]
  what --> rb[Row house / Bungalow]
  sro --> bld[Building name, area, landmark, pincode, possession]
  srb --> bld
  ff --> bld
  bld --> bhk[BHK] --> price[Rent, deposit, maintenance] --> fu[Furniture] --> am[Amenities] --> pk[Parking] --> ph[Photos] --> consent[Consent, T&C] --> prev[Preview + title] --> post[Post]
  rb --> soc[Area / society] --> bhk2[BHK] --> fu2[Furniture] --> am2[Amenities] --> pk2[Parking] --> ph2[Photos] --> prev2[Preview + title] --> post2[Post]

  post --> m1{"Owner: accurate matching?"}
  post2 --> m1
  m1 -->|Yes| prob[Preference of owner] --> sco[Add for scoring] --> eown[Owner's page]
  m1 -->|No| mno["Post listing / homepage with toast: Published"]
  post -->|Broker| ebrk[Broker homepage]
  post2 -->|Broker| ebrk

  pg --> p1[PG name] --> p2[Area] --> p3[Sharings: Single / Double / Triple] --> prent[Rent, deposit, maintenance per sharing] --> pfu[Furniture] --> pam[Amenities] --> ppk[Parking] --> pph[Photos] --> p5[Preview with PG name] --> p6[Post] --> epg[PG owner homepage]

  ehomes --> card[Property card]
  erm --> rcard[Roommate card]
  tauto -.seeker visible to Owner.-> eown
```

### 3.1 Common start (all roles)
1. **Splash Screen.**
2. **Registration** – only ask for mail & Phone, Profile Photo, number, along with full name. Let them enter the main page. (Saved to `users`.)
3. **Homepage** (keep current homepage style) – "Before Selecting Role it will show bottom of two tabs": **Home** and **Profile**.
4. User picks a role: **Tenant**, **Owner**, **Broker** or **PG owner**.

### 3.2 Tenant · Looking for Flats
1. Choose **Tenant → Looking for Flats**.
2. **For flats ask for details:**
   - About You: Name, DOB, City, Languages
   - Looking for: Areas, BHK, furnishing, Amenities
   - Budget (only ask maximum rent), Move in
   - Office / college / Business address
   - Preference: Pet, food, smoking, drinking, cooking
3. **Ask for Office commute** (new, sky-blue step): max commute time from office address.
4. **Preference of Room Sharer** (keep current preferences style): Budget · Occupancy type · Location & commute · Move in month ("if its After month still allow to show") · Lifestyle & habits (Smoker, Drinker, early awake / nightowl, food, Pets, cooking).
5. **Add for Scoring** (saves the preference table used for matching).
6. **Automatically post profile** so owner can see tenent as a seeker.
7. **Ends on "Show search of Homes"** (keep search style + property results style): tabs **Home, Search, Chats, Profile**.

### 3.3 Tenant · Looking for Flatmate
1. Choose **Tenant → Looking for Flatmate**.
2. "If selected automatically post profile for roommate seekers." Ask for the **Roommate choices:**
   1. Gender – Male, Female, Prefer not to say. If Prefer not to say selected then show Male, Female both.
   2. Their food – Veg, Eggetarian, Nonveg. If selected Nonveg, assume Veg + Nonveg.
   3. Smoking Preference – Smoker, Nonsmoker, occasional Smoker.
   4. Drinking – Drinker, Non Drinker, occasional.
   5. Cleanliness – Mandatory keeping, Allowed if Messy.
   6. Cooking – Should be cooking, it's okay if they don't cook, they'll hire cook for Room.
3. **Ask for Office commute:** Office / college address, max commute time.
4. **Roommate finder** preferences (keep current preferences style): food habits? · Smoker? · Drinker? · cleanliness? · Pets? · cooking? · Move in flexibility.
5. **Add for Scoring.**
6. **Ends on "Show Roommate page"** (keep roommate finding style): tabs **Home, Search, Roommates, Chats, Profile** (Homizi suggestion for names).

### 3.4 Owner and Broker (same steps, shown once in the diagram)
1. Choose **Owner** or **Broker**.
2. **What do you want to list?** Shared Room / Full flats / Rowhouse / Bungalow.
3. Branch:
   - **Shared Room · Owner only:** "Are you living there?" – Yes, No I am owner.
   - **Shared Room · Broker only:** "If someone is leaving there? If yes, Persons – 1, 2, 3, 4?" then "How many Persons Required – 1, 2, 3, 4?"
   - **Full flats** and the Shared-room branches continue to the flat path (3.4.1).
   - **Row house / Bungalow** continues to the row house path (3.4.2).

#### 3.4.1 Flat path (Shared Room, Full flats)
1. **Ask for building name** – after entering building name, Area, landmark, Pincode are automatically filled. Ask for Possession.
2. **Ask for BHK:** 1, 2, 3, 4, 4+.
3. **Ask for Rent, deposit & Maintenance.** Broker adds Brokerage / Per Person if selected.
4. **Ask for Furniture.**
5. **Ask for Amenities.**
6. **Ask for Parking:** None · Bike · Car · Both (new).
7. **Ask for Photos sequentially** (as per conditions already Homizi has).
8. **Consent, terms & conditions.**
9. **Show whole listing Preview and ask title.**
10. **Post.**

#### 3.4.2 Row house / Bungalow path
1. **Ask for Area / society – tenement name** (landmark, Pincode automatically detected).
2. **Ask for BHK.**
3. **Ask for Furniture.**
4. **Ask for Amenities.**
5. **Ask for Parking:** None · Bike · Car · Both (new).
6. **Ask for photos.**
7. **Show Preview of post, ask title.**
8. **Post.**
(No rent and no consent step in the diagram – see open questions.)

#### 3.4.3 After Post
- **Owner:** "Ask them for accurate Matching? Yes / No"
  - **Yes** → **Preference of owner** (keep preferences style: Looking for family / Bachelor; Smoker allowed? Drinker allowed? Late coming allowed?) → **add for scoring matching** → **Owner's page** (tabs Home, My Listings, Matches, Chats, Profile – Homizi suggestion).
  - **No** → "Post listing / Show homepage with toast of Published."
- **Broker:** Post → **Broker homepage** (tabs Home, Listings, Leads, Chats, Profile – Homizi suggestion).
- The Owner also sees tenants who auto-posted as seekers.

### 3.5 PG owner
1. Choose **PG owner**.
2. **Ask for PG name?**
3. **Ask for Area** (landmark automatically detected).
4. **Ask for Available sharings? – multiple sharing:** Single · Double · Triple.
5. For each chosen sharing: **Ask for Rent, deposit & Maintenance** (Single / Double / Triple).
6. **Ask for Furniture.**
7. **Ask for Amenities.**
8. **Ask for Parking:** None · Bike · Car · Both (new).
9. **Ask for Photos.**
10. **Show preview with Name of PG.**
11. **Post.**
12. **Ends on PG owner homepage** (tabs Home, My PG, Enquiries, Chats, Profile – Homizi suggestion). No consent step in the diagram – see open questions.

### 3.6 Where each role ends
| Role | End screen |
|---|---|
| Tenant · Flats | Show search of Homes (4 tabs) |
| Tenant · Flatmate | Show Roommate page (5 tabs) |
| Owner · accurate matching Yes | Owner's page |
| Owner · accurate matching No | Homepage with "Published" toast (open question: Owner's page instead?) |
| Broker | Broker homepage |
| PG owner | PG owner homepage |

---

## 4. Screen-by-screen spec

All tab names below are **(Homizi suggestion)** unless noted. Real names per role are an open question.

### 4.1 Splash Screen
HOMIZI logo on ink `#172033`. Goes straight to Registration (or Homepage if already registered).

### 4.2 Registration
Fields: full name, email, phone (+91), profile photo. Nothing else. Saves to `users` (role empty). Then enter the main page.

### 4.3 Homepage – before selecting role *(keep current design)*
- Content: "Before Selecting Role" home.
- Bottom tabs: **Home**, **Profile** (as in the diagram).
- Role picker: Tenant / Owner / Broker / PG owner.

### 4.4 Role pages (after selecting a role)
| Page | Footer tabs (Homizi suggestion) | Notes |
|---|---|---|
| Show search of Homes (Tenent, only flat finding) | **Home · Search · Chats · Profile** | 4 tabs, **no Saved tab**. Keep search + property results style. Saved items live elsewhere (e.g. under Profile). |
| Show Roommate page (Tenent, flat + Roommate) | **Home · Search · Roommates · Chats · Profile** | Keep roommate finding style. |
| Owner's page | **Home · My Listings · Matches · Chats · Profile** | "Profile wise bottom". Matches = tenants who fit. |
| Broker homepage | **Home · Listings · Leads · Chats · Profile** | |
| PG owner homepage | **Home · My PG · Enquiries · Chats · Profile** | |

### 4.5 Property card (tinder style) → detail → chat
Shown in "Show search of Homes". One card per property (Owner, Broker or PG listing).

**Card corners**
| Corner | Content |
|---|---|
| Top left | Match score, e.g. **87% match** |
| Top right | **♡ Save** |
| Bottom left | **₹14,000 / month** (rent / month), with BHK · area under it |
| Bottom right | Matching symbols, **only + signs**, e.g. `+ Budget + Area + BHK + Pets + Commute` |
| Centre | Property photo |

**Swipes**
- Swipe left = **Skip** (next card).
- Swipe right = **I am interested** → opens the message box directly.
- ♡ = **Save** (saved to listings).
- Each is stored in `swipes` with `via = swipe` or `button`.

**Click the card → Property detail page, in this order**
1. **Photo showcasing + listing details** (title, rent, deposit, maintenance, BHK, area, possession).
2. **Amenities** (icons grid).
3. **Other details** – Parking (None / Bike / Car / Both), Furnished or not, Furniture list. *(Parking added here.)*
4. **Office commute | Near by places (one row)** – commute time from your office address | auto from the property pincode: metro, bus, market, hospital, school. *(Add Office commute everywhere needed.)*
5. **HOMIZI fits** – positive first (✓) to negative last (✗): what matches, what does not match.
6. **Actions:** ♡ **Save** · **I am interested** · **Skip**.

**HOMIZI fits dashboard** (opens when tapping HOMIZI fits)
- Big match score (e.g. 87%) and a label Great / Good match.
- Rows, each = column compared + weight it holds in the score. Green ✓ first, red ✗ last. Example:
  - ✓ Budget ₹14,000 ≤ ₹15,000 · ✓ Area Navrangpura · ✓ 2 BHK · ✓ Pets allowed · ✓ Commute 18 min · ✓ Parking: Bike
  - ✗ Bachelor not allowed · ✗ Move in after your month
- Data comes from `matches.fits` (Homizi suggestion) and `matching_rules`.

**Message box (opens directly on I am interested or right swipe)**
- Auto-drafted tenant message, editable, with property details. Deep's wording: *"hello {name} with property details and say that i am interested"*.
- Current draft text **(Homizi suggestion wording)**, verbatim:

> "Hello {name}, I saw your {BHK} {listing_type} in {area} at ₹{rent} / month on HOMIZI. I am interested. Is it still available?"

- Button: **Send ➤**. Stored in `chats.first_message` with `listing_id`.
- Skip → next card. Save → "Saved to listings".

### 4.6 Roommate card (in "Show Roommate page")
| Corner | Content |
|---|---|
| Top left | Matching score, e.g. **82% match** |
| Top right | **♥ Like** button |
| Centre | Profile photo of the roommate |
| Bottom left | **Name** + preference matching in **one line**, symbolic **positive → negative, green → red** (e.g. `Harsh, 24  ● Veg ● Non smoker ● Clean ● Occasional drinker ● Pets`) |
| Bottom right | **✉ Message** option |

Actions:
- **♥ Like** → "Liked (saved)"; stored in `swipes` with `target_user_id` and `action = like`.
- **✉ Message** → opens the message box (roommate chat: `chats.listing_id` empty).
- **Click the card** → opens that person's profile (see 4.7).

### 4.7 Profile-visit rule (everywhere)
> When one profile visits another, show it exactly as that person's own Profile page, **without edit options and some settings**. Pages differ by role (Tenent / Owner / Broker / PG owner), but everyone sees the same page for that role.

- Example: Jay swipes on Harsh → Harsh's profile opens in Jay's phone exactly as Harsh sees his own profile (photo, name, about, preferences, lifestyle, HOMIZI fits with Jay).
- **Hidden for visitors:** Edit options · some settings (account, privacy, logout, switch role).
- Visitor actions: ♥ Like · ✉ Message.
- Used in: Roommates tab · Owner Matches · Broker Leads · PG Enquiries · Chats header · property card lister.
- Data for visitors comes from the `public_profiles` view and the role's profile table (RLS shows only auto-posted profiles). Email and phone stay private.

### 4.8 Profile pages (per role)
Designs for the Profile page of each role (Tenant, Owner, Broker, PG owner) are in **`designs/profiles/`**: each role's own page (Edit and View tabs) and the visitor view, with a README that maps every section to its table and columns. The Tenant · flats page is the same as Tenant · flatmate with the 4-tab footer and the flats profile fields. Build each role's Profile page from those designs, and build the visitor view (4.7) from the same page, minus edit options and some settings.

### 4.9 Preference screens *(keep current preferences style)*
| Screen | Fields |
|---|---|
| Preference of Room Sharer | Budget · Occupancy type · Location & commute · Move in month · Lifestyle & habits (Smoker, Drinker, early awake / nightowl, food, Pets, cooking) |
| Roommate finder | food habits · Smoker · Drinker · cleanliness · Pets · cooking · Move in flexibility |
| Preference of owner (only if accurate matching = Yes) | Looking for family / Bachelor · Smoker allowed? · Drinker allowed? · Late coming allowed? |

---

## 5. Matching engine

1. **Preference tables inherit the profile values.** `tenant_flats_prefs` inherits `tenant_flats_id`, `user_id` and `office_address` (as `pref_commute_from`); `tenant_flatmate_prefs` inherits `flatmate_id`, `user_id`; `owner_prefs` inherits `owner_listing_id`, `user_id`.
2. **Scoring**: each preference is scored against the matching account. Every rule has a weight; the total is the 0–100 `match_score` stored in `matches`, with the matched columns in `matched_on`.
3. **Who matches whom**
   - Tenent flats pref → Owner / Broker / PG owner listings (`match_type = flat`)
   - Tenent + flatemate pref → other flatmates (`match_type = flatmate`)
   - Owner pref → Tenent flats (`match_type = tenant`), only if `accurate_matching = yes`
4. **Special rules from Deep:** only max rent is asked · a move-in month later than asked is still shown · Prefer not to say gender shows both Male and Female · Nonveg preference assumes Veg + Nonveg.

### Scored fields and rules (as in the diagram)
| Rule set | Rule |
|---|---|
| **Tenent flats pref → listings** | `pref_areas = area` · `pref_bhk = bhk` · `pref_max_budget ≥ rent` · `pref_listing_type = listing_type` · `pref_furnishing / pref_amenities ⊂ furniture / amenities` · `pref_occupancy_type = sharing_*` · `pref_parking = parking` · `commute(office_address → area) ≤ pref_max_commute_min` |
| **Flatmate pref → other flatmates** | `pref_roommate_gender = gender` · `pref_food = food` · `pref_smoking = smoking` · `pref_drinking = drinking` · `pref_cleanliness = cleanliness` · `pref_cooking = cooking` · `pref_pets = pets` · both office commutes `≤ pref_max_commute_min` |
| **Owner pref → Tenent flats** | `pref_looking_for = tenant_type` · `pref_smoker_allowed` vs `smoker` · `pref_drinker_allowed` vs `drinker` · `pref_late_coming_allowed` vs `wake_type` (night owl) |

The same rules are seeded into the `matching_rules` table. **Weights are a Homizi suggestion** (each rule set adds up to 100): tenant flats – area 20, budget 20, BHK 15, listing type 10, amenities 10, commute 10, furnishing 5, occupancy 5, parking 5 · flatmate – gender, food, smoking, cleanliness 15 each, drinking, cooking, pets, commute 10 each · owner – looking for 40, smoker / drinker / late coming 20 each.

**Property card bottom right** shows only the matched items as + signs; **HOMIZI fits** shows all rows, ✓ first then ✗.

---

## 6. DB schema

Postgres / Supabase. **13 tables:** `users`, `tenant_flats_profiles`, `tenant_flatmate_profiles`, `owner_listings`, `broker_listings`, `pg_listings`, `tenant_flats_prefs`, `tenant_flatmate_prefs`, `owner_prefs`, `matches`, `matching_rules`, `swipes`, `chats` (+ the view `public_profiles`).

Notes:
- Diagram names → SQL: "One main database" = `users`; "Tenent flats ID" = `tenant_flats_profiles`; "Tenent + flatemate ID" = `tenant_flatmate_profiles`; "Owner ID" = `owner_listings`; "Broker ID" = `broker_listings` **(Homizi suggestion)**; "PG owner ID" = `pg_listings`.
- `tenant_type` **(Homizi suggestion)**, added so owners can match family / bachelor.
- `listing_kind` / `pref_kind` columns **(Homizi suggestion)**: `listing_id` and `pref_id` can point to different tables, so the kind says which one (no FK is possible on these).
- `matches.fits`, `public_profiles` view, `matching_rules.weight` **(Homizi suggestion)**.
- `users.user_id` references Supabase `auth.users(id)`.
- Supabase grants table access to `anon` / `authenticated` by default; RLS policies below decide who sees what.
- The same SQL is in `db/homizi_schema.sql`. It was run clean on a throwaway Postgres 17.

```sql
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
```

### ER diagram

```mermaid
erDiagram
  users ||--o| tenant_flats_profiles : "Tenent flats only"
  users ||--o| tenant_flatmate_profiles : "Tenent flate + Room mate"
  users ||--o{ owner_listings : "Owner"
  users ||--o{ broker_listings : "Broker (Homizi suggestion)"
  users ||--o{ pg_listings : "PG owner"
  tenant_flats_profiles ||--o| tenant_flats_prefs : "inherits id"
  tenant_flatmate_profiles ||--o| tenant_flatmate_prefs : "inherits id"
  owner_listings ||--o| owner_prefs : "inherits id"
  users ||--o{ matches : "seeker_user_id"
  users ||--o{ matches : "matched_user_id"
  users ||--o{ swipes : "user_id"
  users ||--o{ swipes : "target_user_id (roommate like)"
  users ||--o{ chats : "from_user_id"
  users ||--o{ chats : "to_user_id"
  tenant_flats_prefs }o..o{ matches : "pref_id (pref_kind)"
  tenant_flatmate_prefs }o..o{ matches : "pref_id (pref_kind)"
  owner_prefs }o..o{ matches : "pref_id (pref_kind)"
  owner_listings }o..o{ swipes : "listing_id (listing_kind)"
  broker_listings }o..o{ swipes : "listing_id (listing_kind)"
  pg_listings }o..o{ swipes : "listing_id (listing_kind)"
  owner_listings }o..o{ chats : "listing_id (listing_kind)"
  matching_rules ||..o{ matches : "scores with"

  users {
    uuid user_id PK
    text full_name
    text email
    text phone
    text profile_photo
    user_role role
    timestamptz created_at
  }
  tenant_flats_profiles {
    uuid tenant_flats_id PK
    uuid user_id FK
    date dob
    text city
    text_array languages
    tenant_type tenant_type
    text office_address
    boolean smoker
    boolean drinker
    wake_type wake_type
    food_type food
    boolean pets
    boolean cooking
    boolean auto_post_seeker
  }
  tenant_flatmate_profiles {
    uuid flatmate_id PK
    uuid user_id FK
    gender_type gender
    food_type food
    smoking_type smoking
    drinking_type drinking
    cleanliness_type cleanliness
    cooking_type cooking
    boolean pets
    text office_address
    date move_in_month
    numeric max_budget
    boolean auto_post_profile
  }
  owner_listings {
    uuid owner_listing_id PK
    uuid user_id FK
    boolean living_there
    listing_type listing_type
    text building_name
    text society_name
    text area
    text landmark
    char pincode
    date possession
    bhk_type bhk
    numeric rent
    numeric deposit
    numeric maintenance
    text_array furniture
    text_array amenities
    parking_type parking
    jsonb nearby_places
    text_array photos
    boolean consent_accepted
    text title
    listing_status status
    boolean accurate_matching
  }
  broker_listings {
    uuid broker_listing_id PK
    uuid user_id FK
    boolean someone_leaving
    smallint persons_leaving
    smallint persons_required
    listing_type listing_type
    text area
    char pincode
    bhk_type bhk
    numeric rent
    parking_type parking
    jsonb nearby_places
    listing_status status
    numeric brokerage
    boolean per_person_rent
  }
  pg_listings {
    uuid pg_id PK
    uuid user_id FK
    text pg_name
    text area
    char pincode
    boolean sharing_single
    numeric single_rent
    boolean sharing_double
    numeric double_rent
    boolean sharing_triple
    numeric triple_rent
    parking_type parking
    jsonb nearby_places
    listing_status status
  }
  tenant_flats_prefs {
    uuid tenant_flats_pref_id PK
    uuid tenant_flats_id FK
    uuid user_id FK
    text_array pref_areas
    pref_listing_type_array pref_listing_type
    bhk_type_array pref_bhk
    occupancy_type pref_occupancy_type
    furnishing_type pref_furnishing
    text_array pref_amenities
    numeric pref_max_budget
    date pref_move_in_month
    text pref_commute_from
    smallint pref_max_commute_min
    parking_type pref_parking
    boolean pref_pets
    food_type pref_food
  }
  tenant_flatmate_prefs {
    uuid flatmate_pref_id PK
    uuid flatmate_id FK
    uuid user_id FK
    roommate_gender pref_roommate_gender
    food_type pref_food
    smoking_type pref_smoking
    drinking_type pref_drinking
    cleanliness_type pref_cleanliness
    cooking_type pref_cooking
    boolean pref_pets
    boolean pref_move_in_flexible
    smallint pref_max_commute_min
    numeric pref_max_budget
  }
  owner_prefs {
    uuid owner_pref_id PK
    uuid owner_listing_id FK
    uuid user_id FK
    tenant_type pref_looking_for
    boolean pref_smoker_allowed
    boolean pref_drinker_allowed
    boolean pref_late_coming_allowed
  }
  matches {
    uuid match_id PK
    pref_kind pref_kind
    uuid pref_id
    uuid seeker_user_id FK
    uuid matched_user_id FK
    uuid matched_listing_id
    listing_kind matched_listing_kind
    match_type match_type
    text_array matched_on
    smallint match_score
    jsonb fits
  }
  matching_rules {
    serial rule_id PK
    text rule_set
    text pref_column
    text target_column
    text operator
    smallint weight
  }
  swipes {
    uuid swipe_id PK
    uuid user_id FK
    uuid listing_id
    listing_kind listing_kind
    uuid target_user_id FK
    swipe_action action
    swipe_via via
    timestamptz created_at
  }
  chats {
    uuid chat_id PK
    uuid from_user_id FK
    uuid to_user_id FK
    uuid listing_id
    listing_kind listing_kind
    text first_message
    timestamptz created_at
  }
```

---

## 7. Open questions still waiting on Deep

1. **Row house / Bungalow has no rent (and no deposit / maintenance) and no consent step** in the diagram. Should it? Right now the SQL lets row house / bungalow publish without rent and consent.
2. **PG has no consent step.** Should PG owners accept terms & conditions before Post?
3. **Owner "No" (no accurate matching):** should it end on **Owner's page** (with the Published toast on top) instead of the plain homepage with a toast?
4. **Real tab names per role.** The tabs for Owner, Broker, PG owner, flat finder (Home, Search, Chats, Profile) and Roommate page are Homizi suggestions. Please confirm or give the real names.
5. **"Pets allowed" in HOMIZI fits:** the example shows ✓ Pets allowed, but listings have no pets column (only the tenant's `pref_pets`). Should Owner / Broker / PG listings get a "pets allowed" field?
6. **Chats:** the diagram has only the first message. Should there be a full conversation (messages table) after the first message?
7. **Broker table and `tenant_type`:** both are Homizi suggestions; confirm they stay.
8. **Matching weights:** the weights are Homizi suggestions; confirm or give Deep's own numbers.
