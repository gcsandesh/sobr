# sobr: pick up where we left off (2026-12-23)

Paste the prompt at the bottom into a new Claude Code session on `gcsandesh/sobr`.
This file is the "where are we right now"; **HANDOVER.md** is the deep project context
(stack, data model, 26 gotchas, conventions) and should be read first.

## State of the code

- **main** has everything up to PR #11: Android fixes (centred tab bar, `PressableStyled`),
  iOS parity + CI iOS build, drinks UI, Play assets, mood on check-in, version **1.0.0**.
- **PR #12 merged** (2026-10-30):
  - the owner's logo, redrawn as a vector: sapling with two leaves on a hill, inside a
    circle, dark green on cream; every icon variant, `Logo.tsx`, Play icon + feature graphic
  - **Bricolage Grotesque** replaces Fraunces for headings and numbers (app, site, store
    templates); body stays Figtree
- Play graphics in `store/play/` are current (new logo + font, re-captured 2026-10-30).

## Releases

- Every push to `main` builds an APK and publishes a GitHub Release
  (https://github.com/gcsandesh/sobr/releases). Branch pushes publish prereleases.
- `ios-build.yml` compiles an unsigned iOS Simulator build on app changes (green).
- `android-aab.yml` (manual) builds the signed Play bundle once the upload-key secrets exist.

## Play launch status (2026-12-23)

Done:
- Supabase migrations 0000 to 0008 applied; purge cron scheduled. 0009 (trigger fix for "permission denied for schema app" in onboarding) written 2026-12-25, owner to run it.
- Play developer account bought ($25, personal). **ID verification pending**: when the
  owner says "verified", continue at "Create app" below.
- Upload keystore made on the owner's Mac (alias `upload`, backed up) and the 4
  `ANDROID_UPLOAD_*` secrets added. `android-aab.yml` ran green (after PR #14), and the
  owner has downloaded the signed `.aab`.
- Website live at https://sobr.gcsandesh.com.np (also sobr-alpha.vercel.app); DNS for
  gcsandesh.com.np is on Vercel. STORE_LISTING.md uses these URLs.
- `LEGAL_CONTACT_EMAIL` set to the owner's Gmail (their explicit choice, PR #15). A todo
  in Notion "Autopilot HQ" tracks moving it to hello@gcsandesh.com.np on Zoho Mail later.

Next, in order (one step per message):
1. Play Console → Create app (name `sobr: Clear days, counted`, English US, App, Free).
2. Main store listing: paste text from STORE_LISTING.md, upload `store/play/` graphics.
3. App content forms (privacy URL, app access with a reviewer account, ads: no,
   content rating, target audience 18+, data safety, health declarations, account deletion URL).
4. Closed testing track: upload the `.aab`, add 12+ testers' Gmail addresses (aim 14-15).
5. After 14 days of 12+ opted-in testers: apply for production.

## Working notes for the next agent

- The owner wants decisions made autonomously, PRs created **and merged** once CI is green,
  short plain replies, and **no em dashes**.
- **Owner-side setup (terminal, GitHub, Play Console, Vercel...) goes ONE step per message**:
  give a single step, wait for "done", then the next. Only add a brief note on consequences
  when it matters. Never dump a list of steps for the owner to scroll back through.
- Verify UI in web screenshots with demo data:
  `cd apps/mobile && EXPO_OFFLINE=1 EXPO_PUBLIC_SKIP_AUTH=1 EXPO_PUBLIC_DEMO_DATA=1 EXPO_PUBLIC_SUPABASE_URL=https://example.supabase.co EXPO_PUBLIC_SUPABASE_ANON_KEY=x pnpm exec expo start --web --offline`
  then Playwright (Chromium is preinstalled in cloud sessions). Web hides Android-only bugs:
  never use `style={({ pressed }) => …}` on a Pressable (HANDOVER gotcha 25).
- Never `pkill -f` a pattern that also appears in your own command line (it kills the shell).
- The cloud environment blocks dl.google.com, api.expo.dev, *.supabase.co and vercel.com;
  the owner runs SQL in the Supabase dashboard.
- Brand assets: SVGs in `apps/mobile/assets/brand/` are the source; PNGs were rasterized
  with headless Chromium at the sizes in `app.json`.

## Ideas parked for later

Dark mode; Drink Control in-app importer; promo video (optional for Play); App Store
submission (needs a $99/yr Apple Developer account).

---

**Prompt for the new session:**

> Continue work on sobr (gcsandesh/sobr). Read NEXT_SESSION.md, then HANDOVER.md. First
> check for open PRs and merge any that are green, then help me through the Play Store
> launch checklist. Make decisions yourself,
> open and merge PRs when green, keep replies short, and don't use em dashes.
