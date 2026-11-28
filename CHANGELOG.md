# Babynou changelog

The website (babynou.com) updates on every push. The Android app only gets these changes when a new build is uploaded to Play.

## Next Android update (versionCode 2, versionName 1.1)

Changes since the 1.0 build:

- Nursing is pink (it was dark blue) in Right now, the legend, the day strip and the Trends nursing chart. Bottles stay blue.
- Right now, Feed line (24 h view): the bar now shows the time between feeds instead of repeating the Milk bar. Each stretch between two feeds is a block; a daytime stretch over 4 hours is orange (same rule as the "Was a feed missed?" warning), the longest stretch shows its length, and the stretch since the last feed is striped. The 7-day view is unchanged.

**Release notes for Play** (≤ 500 characters, update as items are added):

> • Nursing now shows in pink, so it's easy to tell apart from bottles.
> • The Feed bar now shows the time between feeds, with long daytime gaps in orange.

**To release:** `git pull`, then in `android-app`: `npm run sync`. Raise `versionCode` and `versionName` in `android/app/build.gradle`, build the signed bundle with the same keystore, upload to Production, paste the notes, then move this section under "Released" with the date.

## Released

### 1.0 (versionCode 1), submitted to Play November 28, 2026

First release, built from commit 474b6ac. Every feature free (`premiumOpen: true`).
