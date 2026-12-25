# sobr: Deploy checklist

How a build gets from this repo onto a phone (and later a store), what must be true before
it does, and how to check it worked. Keep this current; it's the list you run every release.

---

## 0. Pipelines at a glance

| Target | How | Where it lands |
| --- | --- | --- |
| **Android APK (sideload)** | `.github/workflows/android-apk.yml` on every push to `main` / `claude/**` touching the app, or *Run workflow* by hand | GitHub **Releases** (tag `android-v<version>-<run>`) + a workflow artifact |
| Android Play Store | `.github/workflows/android-aab.yml` (*Run workflow*), or EAS | Workflow artifact (`.aab`) → Play Console |
| Website (marketing + legal) | Vercel, from `vercel.json` on push to `main` | `https://sobr.gcsandesh.com.np` (also `https://sobr-alpha.vercel.app`) |
| iOS (compile check) | `.github/workflows/ios-build.yml` on app changes: unsigned Release build for the Simulator | Workflow artifact (`sobr.app`) |
| iOS (App Store) | `eas build -p ios` (paid Apple Developer account, $99/yr) | TestFlight → App Store |
| Web | `pnpm --filter @sobr/mobile export:web` → static `dist/` | Any static host (Vercel/Netlify/Cloudflare Pages) |
| Backend | SQL in `packages/db/migrations/`, edge function in `supabase/functions/send-email` | Supabase project `uqozokfjfstsfuelgzcy` |

---

## 1. One-time setup

### GitHub Actions (for the APK)
- [ ] Repo → **Settings → Secrets and variables → Actions → New repository secret**:
  - `EXPO_PUBLIC_SUPABASE_URL` = `https://<project-ref>.supabase.co`
  - `EXPO_PUBLIC_SUPABASE_ANON_KEY` = the project's anon (or `sb_publishable_…`) key
  - Both are public by design (they ship inside the app). **Never** add `DATABASE_URL`,
    `RESEND_API_KEY` or the service-role key here or anywhere in the app.
- [ ] Without the two secrets the workflow still builds, but the APK boots to the *setup*
      screen and no Release is published (you'll see a warning annotation on the run).

### Supabase dashboard
- [ ] Authentication → Providers → Email → **Confirm email OFF** (password sign-up must
      return a session; see HANDOVER → "Auth: email + password").
- [ ] **Password reset link opens the app** (no SMTP needed): Authentication → URL
      Configuration → **Redirect URLs** → add `sobr://reset-password`. The default Reset
      Password email's link then opens the app's reset screen instead of `localhost:3000`.
      The link only works on the phone that requested the reset.
- [ ] *(Optional)* Code-in-email instead of a link: enable **custom SMTP** (Supabase requires
      it before templates can be edited; Resend: host `smtp.resend.com`, port `465`, user
      `resend`, password = API key, sender `onboarding@resend.dev`; or Gmail with an App
      Password), then paste `packages/db/email/reset-password.html` into Templates → Reset
      Password. The app accepts the code too.
- [ ] *(Optional, later)* Authentication → Hooks → **Send Email** → the `send-email`
      function, to send all auth mail through Resend with the app's own design. Not needed
      while you're the only user: Supabase's built-in mailer plus the template above works.
- [ ] All migrations applied, in order: `0000_init` → `0001_grants` → `0002_email` →
      `0003_email_visuals` → `0004_day_photos` → `0005_time_zone_guard` → `0006_freeze_per_run` → `0007_account_lifecycle` → `0008_mood` → `0009_time_zone_trigger_definer`.
      Verify grants: `select table_name, privilege_type from information_schema.role_table_grants where grantee='authenticated' and table_schema='public';`
      (every app table needs SELECT/INSERT/UPDATE/DELETE, or nothing saves).
- [ ] Resend: until a domain is verified, `onboarding@resend.dev` only delivers to the
      Resend account owner's address. Verify a domain and set the `EMAIL_FROM` secret before
      anyone else relies on password reset or reminder emails.

---

## 2. Pre-release checks (every release)

Run locally, all must pass (CI runs the first three too):

- [ ] `pnpm install --frozen-lockfile`
- [ ] `pnpm --filter @sobr/core test`: domain math green
- [ ] `cd apps/mobile && pnpm exec tsc --noEmit`: app typechecks
- [ ] `cd apps/mobile && pnpm exec expo export --platform android`: JS bundle builds
- [ ] `pnpm dlx expo-doctor` (needs network): config sane

Product checks:

- [ ] `EXPO_PUBLIC_SKIP_AUTH` is not `1` in any build env (it is also `__DEV__`-gated, so a
      release build ignores it, but don't rely on one guard).
- [ ] Bump `expo.version` in `apps/mobile/app.json` for user-visible releases. (CI sets
      `android.versionCode` from the run number automatically.)
- [ ] Support screen numbers still correct (`apps/mobile/app/support.tsx`): Nepal
      ambulance 102, national helpline 1166, plus findahelpline.com.
- [ ] Privacy policy (`apps/mobile/src/content/legal.ts`) still matches reality: any new
      processor, SDK, or data field means the policy changes in the same PR, and
      `LEGAL_UPDATED` moves.
- [ ] Copy pass on anything new: "slip", never "failure/relapse"; no drinking-centric
      chrome (PROJECT.md → Principles).

---

## 3. Ship the Android APK

1. Push to `main` (or a `claude/**` branch), or open **Actions → Android APK → Run workflow**.
2. Wait for both jobs (`Tests + typecheck`, then `Release APK`, ~15–25 min cold, faster
   with the Gradle cache).
3. Open **Releases** on the phone → newest `sobr … (build N)` → tap the `.apk`.
4. First install only: allow **Install unknown apps** for the browser when Android asks.
5. Later builds install over the top (same signature, higher versionCode). Data lives in
   the account, so even an uninstall/reinstall loses nothing but local notification
   settings.

**Signing note.** The CI APK is signed with the React Native template's debug keystore.
That's fine for personal sideloading and keeps updates installable, but it is *not* a
private key: never upload that APK to a store. Play Store builds go through EAS (below),
which manages a real upload key.

---

## 4. Post-install smoke test (5 minutes, on the phone)

- [ ] App opens to **Sign in** (not the setup screen → secrets missing).
- [ ] Create account / sign in → onboarding (name optional) → pick a win rule → Home.
- [ ] Tap **It was a clear day** → streak 1, calendar shows the day green.
- [ ] Open the day → write a Reflection → Save → note appears on Home and in History.
- [ ] Quick-add (+) a drink to today → the note is still there (regression check).
- [ ] Settings → Currency / Time zone sheets change and persist after restart.
- [ ] Settings → Notifications → enable Daily check-in → Android permission prompt appears;
      when it fires, the status-bar icon is the leaf, and tapping it opens today's check-in.
- [ ] Settings → Your data → Export → the share sheet offers a `.csv` file.
- [ ] Day screen → add a photo → it shows, and a dot appears on the calendar.
- [ ] Account → change name → Home greeting updates.
- [ ] Sign out → Forgot password → code arrives (see Resend note) → new password works.
- [ ] Support → tapping a number opens the dialer.

---

## 5. Play Store

Listing text, Data safety answers and every Play form: **[STORE_LISTING.md](./STORE_LISTING.md)**.

### Signed bundle (.aab), without EAS
`.github/workflows/android-aab.yml` builds a Play-ready bundle signed with your own upload
key. One-time setup, on your computer (needs Java; Android Studio includes `keytool`):

```sh
keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 upload-keystore.jks > upload-keystore.b64   # macOS: base64 -i upload-keystore.jks
```

Then add four repo secrets (Settings → Secrets and variables → Actions):

| Secret | Value |
| --- | --- |
| `ANDROID_UPLOAD_KEYSTORE_BASE64` | contents of `upload-keystore.b64` |
| `ANDROID_UPLOAD_KEYSTORE_PASSWORD` | the keystore password you chose |
| `ANDROID_UPLOAD_KEY_ALIAS` | `upload` |
| `ANDROID_UPLOAD_KEY_PASSWORD` | the key password (same as the keystore one if you pressed Enter) |

Keep `upload-keystore.jks` and its password somewhere safe besides GitHub (a password
manager). With Play App Signing, Google holds the real app key; a lost upload key can be
reset, but it takes days.

Run it: **Actions → Android AAB (Play Store) → Run workflow**, then download the `.aab`
from the run's artifacts. The workflow fails early if a secret is missing, and checks the
bundle really is signed with your key. versionCode is `1000 + run number`, always rising.

The Play build and the sideload APK are signed differently, so a phone can't update one
from the other: uninstall the sideloaded app before installing from Play (data is safe in
the account).

### Checklist
- [ ] Google Play developer account ($25 one-time, personal account).
- [ ] Website live on Vercel (§6b): privacy policy and account deletion URLs.
- [ ] `LEGAL_CONTACT_EMAIL` set in `legal.ts` once the domain email works.
- [ ] Upload keystore + four secrets above; run the AAB workflow.
- [ ] Play Console forms per STORE_LISTING.md; reviewer test account created.
- [ ] Closed testing with 12+ testers for 14 days → apply for production.
- [ ] (Alternative to the workflow) EAS: `eas build -p android --profile production`
      manages the upload key for you; needs an Expo account and `eas init`.

## 6. Web

- [ ] `cd apps/mobile && EXPO_PUBLIC_SUPABASE_URL=… EXPO_PUBLIC_SUPABASE_ANON_KEY=… pnpm exec expo export --platform web`
- [ ] Deploy `apps/mobile/dist/` as a single-page app (all routes → `index.html`).
- [ ] Add the site origin to Supabase → Authentication → URL Configuration → Redirect URLs.

---

## 6b. Website (Vercel)

One Vercel project serves the marketing site at `/` plus `/privacy`, `/terms` and
`/delete-account`. `site/build.mjs` assembles it: the marketing page from `site/src/`, the
legal pages rendered from the app's `legal.ts`. `vercel.json` holds the build settings, so
nothing needs typing into the dashboard.

- [ ] One-time: vercel.com → **Add New → Project** → import `gcsandesh/sobr`. Leave Root
      Directory as the repo root; the framework preset becomes "Other" from `vercel.json`.
      Deploy. The site is then at `https://sobr.gcsandesh.com.np` (also `https://sobr-alpha.vercel.app`).
- [ ] Node version: Project → Settings → **Node.js Version 22.x or newer** (the build
      imports a `.ts` file and fails with a clear message on older Node).
- Every push to `main` touching `site/`, `legal.ts`, the brand assets or `vercel.json`
  redeploys; other pushes are skipped by `ignoreCommand`, which compares against the last
  deployed commit (`VERCEL_GIT_PREVIOUS_SHA`) and always builds when there is none, such as
  the first deploy or a manual redeploy. Branches get preview URLs.
- [ ] Domain later: Project → Settings → **Domains** → add it, then set the DNS records
      Vercel shows (at Cloudflare: DNS only, grey cloud).
- Local preview: `node site/build.mjs && npx serve site/dist` (clean URLs like `/privacy`
  need a server; opening the file directly breaks those links).
- The "Download" buttons point at GitHub Releases; switch `DOWNLOAD_URL` in
  `site/build.mjs` to the Play Store link at launch.

## 7. Rollback

- **APK:** older builds stay on the Releases page; installing an older versionCode over a
  newer one needs an uninstall first (data is safe in the account).
- **Database:** migrations are forward-only. Write a compensating migration rather than
  editing an applied one; take a backup (Supabase → Database → Backups) before any
  destructive change.
- **Edge function:** redeploy the previous commit's `supabase/functions/send-email`.
