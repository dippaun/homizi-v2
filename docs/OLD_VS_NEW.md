# Old homizi-app and Homizi v2

The old app is [dippaun/homizi-app](https://github.com/dippaun/homizi-app), live at https://dippaun.github.io/homizi-app/. v2 is this repo, built only from `docs/HOMIZI_SPEC.md`. The old repo and its Supabase project were not changed.

## (a) What the old app had that v2 does not

The old client is a large Flutter app (hundreds of Dart files) aimed at several cities, with a hosted-or-demo split. These are in the old app and not in v2, because the v2 spec does not ask for them:

- Email OTP, magic link, Google sign-in, and the on-device `test5@homizi.in` / `000000` mailbox. v2 keeps phone OTP only. `000000` is refused as a phone code.
- Demo login for `demo@homizi.in` and `9979099873` behind a build flag. v2's only built-in pair is `+91 9999999999` / `123456`.
- Hindi as well as English.
- Identity checks (Digio / `start-kyc`), selfie checks, and verification badges the client cannot set.
- Saved searches, a twelve-step search wizard, Explore, filters, and a saved tab. v2 search is the kept search style plus the spec's cards. Saved homes sit under Profile.
- Full chat threads, Realtime, visit requests, and hiding a phone number inside a message. v2 stores the first message only.
- Contact consent, mutual-match functions, block, and report.
- Notifications, Firebase push, and Sentry.
- Razorpay and RevenueCat premium screens. The spec says payments stay a demo if they exist. v2 has no payment screen at all.
- Maps, commute polylines, and an office picker backed by a maps key. v2 estimates minutes between Ahmedabad areas on the device.
- Rent split, admin, moderation queues, and official posts.
- Listing photos as storage objects with a minimum size. v2 records the old sequence (Room, Kitchen, WC, then Hall, Balcony, building) as labels. There is no storage bucket in the 13 tables.
- Demo homes across Bengaluru, Pune, Mumbai, Hyderabad, and Delhi NCR. v2's sample data is Ahmedabad.
- Android and iOS targets. v2 is the web app.
- The old database shape (interests, payments, conversations, messages, visits). v2 uses the 13 tables in the spec.

## (b) What v2 has that the old app did not

- The role flow from the final diagram: Tenent flats, Tenent + flatemate, Owner, Broker, and PG owner, each ending on the screen the spec names.
- One registration: full name, email, phone, profile photo, then the main page. Role stays empty until they pick one.
- Listing branches the diagram draws: shared room (owner living there, or broker persons leaving / required), full flat with rent and consent, row house / bungalow without rent or consent, PG sharings with a price for each.
- Parking: none, bike, car, or both, on the card's other details.
- Office commute and nearby places (metro, bus, market, hospital, school) from the pincode.
- A match score from `list_flat_matches`, `list_flatmate_matches`, and `list_tenant_matches`. The weights start as the `matching_rules` rows (area 20, budget 20, and the rest of the spec table) and blend with learned multipliers. Unanswered fields are left out. Results are same-city, including 0%. The card's corner shows only the matched items as `+` signs. HOMIZI fits lists every compared row, passes first.
- The special rules: only a maximum rent, a later move-in is still shown, "prefer not to say" shows men and women, nonveg accepts veg and nonveg.
- Profile pages per role, and the visitor view with no edit, no email, and no phone.
- Row level security that matches the spec, checked on a local Postgres, including "a person cannot read someone else's phone" and "a row house can publish with no rent".
- A web build that still runs when `SUPABASE_URL` and `SUPABASE_ANON_KEY` are missing.

## (c) Which one runs the job better

| Area | Better | Why |
|---|---|---|
| Registration | v2 | The spec asks for four fields and then the app. v2 does that, then the same phone OTP test pair. The old flow also collects consent, email codes, and several demo paths the spec dropped. |
| Listing flows | v2 | Owner, broker, and PG each follow the diagram, including the row-house skip and the broker's persons questions. The old wizard is more polished (real photo files, quality checks) but it is a different flow. |
| Matching | v2 for this product | Scores come from the database: seeded `matching_rules`, blended with weights learned from likes, skips, and chat starts. The old app ranks with its own priority model. |
| Profiles | Old app, for now | The old profile is a finished screen with more states. v2 matches the role designs and the 13 tables, and it hides email and phone from visitors. The six-photo gallery waits on the optional migration, so the page is thinner than the pictures. |
| Chats | Old app | The old app has a thread, realtime, and a rule against sending a phone number. v2 keeps the drafted first message, which is all the spec's `chats` table can store. |
| Performance / code size | v2 | v2 is one web client and a small set of screens. The old app pulls maps, payments, push, sentry, and a very large feature tree, so the web download and the mental model are both heavier. |

v2 is the one to ship for the diagram and the 13 tables. The old app is still ahead anywhere the spec left a gap on purpose: long chats, identity, and payments.
