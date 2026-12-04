# Database

`migrations/20261204180000_homizi_schema.sql` is the v2 schema. It is `docs/db/homizi_schema.sql` plus the grants a new Supabase project needs so the Data API can see the tables. Row level security still decides the rows.

`optional/20261204190000_profile_extras.sql` is **not applied by default**. It is the profile-extras change (up to 6 photos and 3 prompt answers). Leave it out of `supabase/migrations` until Deep says yes. `supabase db push` will not run it.

Nothing in this folder has been applied to the hosted project `gygofxrrylkzvwodtbzw`. Apply it yourself:

```bash
supabase link --project-ref gygofxrrylkzvwodtbzw
supabase db push
```

Do not put the database password, service role key, or anon key in the repo.

## Auth settings to turn on after the migration

Sign-in is phone OTP, the same idea as the old app. Email is stored on `public.users` and is not a second OTP.

In the dashboard for `gygofxrrylkzvwodtbzw` (https://gygofxrrylkzvwodtbzw.supabase.co):

1. **Authentication → Providers → Phone**: enable the phone provider.
2. Add an SMS provider (Twilio or the provider Supabase offers) with its credentials in the dashboard, not in this repo. Until that is on, real numbers will not receive a code. The app says so.
3. **Authentication → Phone → Test OTPs** (no SMS is sent for these):
   - `+919999999999` → `123456` (this is the number the app tells people to use, including when the build has no database)
   - Optional, from the old app's demo login: `+919979099873` → `123456`
4. The old app also had email test mailboxes (`demo@homizi.in` / `123456`, and `test5@homizi.in` / `000000` as an on-device demo). v2 does not sign in with email. `000000` is refused as a phone code, same as the old app.
5. **Authentication → URL configuration**
   - Site URL: `https://dippaun.github.io/homizi-v2/`
   - Redirect URLs: `https://dippaun.github.io/homizi-v2/**` and `http://localhost:**`
6. Leave email confirmation off. A new phone should be allowed to sign up.
7. Repo secrets for the Pages build, added by Deep, not committed:
   - `SUPABASE_URL` = `https://gygofxrrylkzvwodtbzw.supabase.co`
   - `SUPABASE_ANON_KEY` = the publishable or anon key (never the service role)

`matches` has no insert policy for the signed-in role. The signed-in app calls `list_flat_matches`, `list_flatmate_matches`, and `list_tenant_matches`. Those functions are security definer, check `auth.uid()`, and write the rows. Learned weights move when someone likes, skips, or sends the first message. Apply the migrations in `supabase/migrations/` yourself. This folder is not applied from here.

Local check, with no hosted project:

```bash
./tool/validate_sql.sh
```
