# Babynou changelog

The website (babynou.com) updates on every push. The Android app only gets these changes when a new build is uploaded to Play.

## Next Android update (versionCode 2, versionName 1.1)

Changes since the 1.0 build:

- Nursing is pink (it was dark blue) in Right now, the legend, the day strip and the Trends nursing chart. Bottles stay blue.
- Right now: Feed and Milk are now one Feed row (last feed time and amount, next feed, milk total and feed count, with the milk bar). A new Sleep row shows Awake / Sleeping time, the last nap or night sleep, total sleep for 24 h (or a daily average in the 7-day view) with the usual range for the baby's age, and a bar of night sleep and naps. It appears once sleep has been logged.

**Release notes for Play** (≤ 500 characters, update as items are added):

> • Nursing now shows in pink, so it's easy to tell apart from bottles.
> • Home now shows sleep: how long she's been awake, her last nap and total sleep, next to feeds and diapers.

**To release:** `git pull`, then in `android-app`: `npm run sync`. Raise `versionCode` and `versionName` in `android/app/build.gradle`, build the signed bundle with the same keystore, upload to Production, paste the notes, then move this section under "Released" with the date.

## Released

### 1.0 (versionCode 1), submitted to Play November 28, 2026

First release, built from commit 474b6ac. Every feature free (`premiumOpen: true`).
