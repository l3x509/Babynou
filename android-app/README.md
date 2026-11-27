# Babynou Android app

The Android app is the same web app from the repo root, packaged with [Capacitor](https://capacitorjs.com) 8. Package name: `app.lexcellent.bebenou`.

Store listing text, graphics and Play Console answers are in `store-assets/LISTING.md`.

## What you need on your computer

- Node.js 22 or newer
- Android Studio (current stable), with the Android SDK it installs

## Build the app bundle (.aab) for Google Play

From this `android-app` folder:

```
npm install          # first time only
npm run sync         # copies the web app into www/ and updates the Android project
npm run open         # opens the project in Android Studio
```

In Android Studio:

1. Wait for Gradle to finish syncing.
2. **Build → Generate Signed App Bundle or APK → Android App Bundle**.
3. First time: **Create new…** keystore. Save it as `~/bebenou-release.keystore`, write down both passwords, and keep a backup copy somewhere safe (e.g. Documents and a USB drive). You need this same key for every future update.
4. Choose **release**, then **Create**. The file is `android/app/release/app-release.aab`.
5. In Play Console, create the app, then upload the .aab to **Testing → Internal testing** first.

Let Play App Signing manage the app signing key (the default). Your keystore then serves as the upload key.

After pulling new code that adds plugins (like this version), run `npm install` again before `npm run sync`.

## Every update

1. Make the change in the web app (repo root) and push. The website updates by itself.
2. In `android/app/build.gradle`, raise `versionCode` by 1 (1 → 2 → 3…) and set `versionName` (e.g. "1.1").
3. Set `APP_VERSION` near the top of the script in `index.html` to the same `versionName`.
4. `npm run sync`, then build a new signed bundle with the same keystore and upload it.

## Icons and splash screen

The source images are in `assets/` (peach tile with the Babynou mark; light and dark splash). After changing them:

```
npm run icons        # rebuilds the Android icon and splash files
```

## How the app build differs from the website

`npm run sync` copies the web app into `www/` and:

- adds `vendor/capacitor.js`, which only the app build loads;
- swaps the Supabase library from the CDN for a copy inside the app (`vendor/supabase.js`), so the app starts even when the CDN is slow. It's the same version as the website (2.45.4); if you change the version in `index.html`, change it in `package.json` and `scripts/sync-www.mjs` too.

Inside the app:

- the phone's Back button closes an open form, then goes back to Home, and closes the app from Home (`@capacitor/app`);
- the status bar and navigation bar icons follow the app's light or dark theme;
- reminders (feed check, vitamin D, medicine, appointments) are scheduled on the phone with `@capacitor/local-notifications`, so they arrive even when the app is closed. Android 13 and newer asks the parent for notification permission the first time reminders are turned on (Settings → Reminders);
- backups, CSV exports and the doctor report (PDF) open the phone's share sheet (`@capacitor/filesystem` + `@capacitor/share`), so parents can save them to Files or Drive or send them;
- the screen stays on while a feed, sleep or activity timer is running (`@capacitor-community/keep-awake`; parents can turn it off in Settings → Display);
- the website's offline service worker and the "Add to home screen" section are not used, since the app is already installed.

Your Supabase keys come from `config.js` in the repo root, so the app and the website share the same family logs.

## Before you submit (v1.0, free launch)

Weekend checklist, in order. Details for each Supabase step are in the main README.

1. **Supabase → SQL Editor:** run `migrations/002`, `003`, `004` and `005` in order (each is safe to run twice).
2. **Supabase → Authentication → Emails → SMTP:** connect Resend (or Brevo) with a sender like `hello@lexcellentsolutions.com`. Without it, sign-up confirmation and password reset emails only reach your own team (2 an hour).
3. **Supabase → Authentication → URL Configuration:** Site URL and Redirect URLs = `https://l3x509.github.io/Baby-App/`.
4. **Create the privacy@lexcellentsolutions.com mailbox** (or an alias to your inbox). It's the contact on the privacy, terms and deletion pages and in the listing.
5. **Optional: Ask's personal answers.** Deploy `supabase/functions/ask` and add the `ANTHROPIC_API_KEY` secret (main README, "Ask Babynou"). Without it, Ask still answers from the built-in guides.
6. **Optional: Google sign-in.** The button stays hidden while `googleWebClientId` is empty, so this can wait for an update.
7. **Build:** `npm install`, `npm run sync`, `npm run open`, then Generate Signed App Bundle with your keystore.
8. **Play Console:** create the app, fill the listing and App content from `store-assets/LISTING.md`, upload to **Internal testing**, install it on your phone, then promote the same build to **Production**.

**Premium is free for everyone in v1** (`premiumOpen: true` in `config.js`; Settings shows "Every feature is free"). To start selling it later: set up the Play subscription and RevenueCat, deploy `supabase/functions/premium`, fill in `rcAndroidKey`, then set `premiumOpen: false`. To let launch families keep Premium as a thank-you, first run this in the SQL Editor:

```
update premium_access set premium = true, note = 'launch family' where premium = false;
```

**Name: Babynou** (babynou.com). The package stays `app.lexcellent.bebenou` (users never see it, and it can't change after the first upload). Code names like `BebenouWidget` and the RevenueCat entitlement `bebenou_premium` stay as they are.
