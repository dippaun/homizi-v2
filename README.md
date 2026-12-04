# Homizi v2

Flutter web app for rentals and flatmates in India, built from `docs/HOMIZI_SPEC.md`. The old app at [homizi-app](https://github.com/dippaun/homizi-app) was read for the phone OTP sign-in and the screens the spec says to keep. It was not modified, and neither was its Supabase project.

## Run

```bash
flutter pub get
flutter run -d chrome --web-port 7357
```

With no `--dart-define`, the app builds and runs. A **Database not connected** notice stays on screen. Phone OTP then accepts only the old test pair: **+91 9999999999** and code **123456**. No text is sent.

When the database exists:

```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://gygofxrrylkzvwodtbzw.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-publishable-or-anon-key
```

The key is the publishable or anon key. Never the service role. Do not commit it.

```bash
flutter analyze
flutter test
flutter build web --release --base-href /homizi-v2/
```

GitHub Pages (after merge to `main`) publishes that build to the `gh-pages` branch. The site path is `/homizi-v2/`. Secrets `SUPABASE_URL` and `SUPABASE_ANON_KEY` are optional; an empty pair still builds and shows the notice.

Database setup, RLS, and the phone provider are in `supabase/README.md`.

## What each role does

| Role | Flow | Where it ends |
|---|---|---|
| Everyone | Splash, then full name, email, +91 phone, profile photo, then phone OTP | Homepage with **Home** and **Profile** |
| Tenent flats | About you, what they want, max rent, office, habits, commute, room-sharer preferences, scoring | Search of homes: **Home · Search · Chats · Profile** |
| Tenent + flatemate | Six roommate choices, commute, roommate finder, scoring. Profile is posted for seekers | Roommate page: **Home · Search · Roommates · Chats · Profile** |
| Owner | Shared room, full flat, row house, or bungalow, then photos in order (Room, Kitchen, WC, …). After post, accurate matching yes or no | Yes: owner's page **Home · My Listings · Matches · Chats · Profile**. No: the role homepage with a **Published** toast |
| Broker | Same listing steps, plus someone leaving / persons required, and brokerage | Broker homepage **Home · Listings · Leads · Chats · Profile** |
| PG owner | PG name, area, single / double / triple prices, furniture, amenities, parking, photos | PG homepage **Home · My PG · Enquiries · Chats · Profile** |

Match scores come from the database functions `list_flat_matches`, `list_flatmate_matches`, and `list_tenant_matches`. They read `matching_rules`, blend any learned multipliers, leave unanswered fields out, and return same-city results including 0%. The device does not score when the database is connected. With no database, the bundled Ahmedabad sample is ranked on the device so the screens still show a percentage. There is no external model. A right swipe or **I am interested** opens the drafted first message. Chats store that first message only. A like, a skip, or that first message updates the learned weights.

## Open questions — defaults used

These are the spec's current defaults. They are not new product decisions.

1. **Row house / bungalow** can be published with no rent, deposit, maintenance, or consent. The form does not ask for them.
2. **PG has no consent step.**
3. **Owner says no to accurate matching:** the app returns to the homepage (Home and Profile) with a Published toast, not the owner's tab page.
4. **Tab names** are the ones suggested in the spec (table above).
5. **Pets on a listing** were not added. Listings have no pets column, so HOMIZI fits does not score "pets allowed".
6. **Chats** are the first message only. There is no messages table, and "replies in N minutes" is hidden.
7. **Broker listings** and **tenant_type** stay. They are how brokers list and how owners match family or bachelor.
8. **Weights** are the ones in the spec (each set adds up to 100).

Profile extras (six photos and three prompts) are in `supabase/optional/` and are not part of the app until that migration is applied.
