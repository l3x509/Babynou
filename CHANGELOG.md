# Babynou changelog

The website (babynou.com) updates on every push. The Android app only gets these changes when a new build is uploaded to Play.

## Next Android update (versionCode 4, versionName 1.2)

- Web: the signed-out homepage now shows the Get it on Google Play button (`playUrl` set in config.js).
- By the numbers: sleeps over 14 hours (usually a timer left running) are left out of the sleep total and the longest-sleep record, with a note and a button to open each one and fix it.
- **Anonymous daily counts** (migrations/007): homepage visits by source, Start free / Play taps, app opens (web/android), language, app version, sign-ups, first entries, Ask (built-in vs AI), shared summaries, month cards, invites. Totals only, stored in your Supabase; no cookies, IPs or IDs; Do Not Track / Global Privacy Control respected. Privacy policy updated. APP_VERSION set to 1.1.

- Fix: Trends cards squeezed their big numbers into a small red circle (a style name clash with the new month-card badge).
- Fix: checkup due dates could land a day early. A second `addMonths` (added for month cards) had replaced the original.
- Fix: the "+ Temperature", "+ Medicine" add buttons on Health used the homepage's big-button style.
- Fix: on small phones, Right now rows (Diaper, Sleep) and the WHO percentile rows squeezed their text into a narrow column; Settings → Home screen tile names were squeezed in French.
- Fix: French showed "2 dirty, last 6h ago" untranslated on Home; now "· last dirty 6h ago", translated.
- Fix: six words had two conflicting translations (Soft, None, Not now, feeds, Allow, Milk by bottle); the photo blur choices now read No blur / Light blur / Strong blur.
- Removed 51 unused style rules.
- New automatic checks: `tools/audit.mjs` and `tests/smoke.mjs`, run by GitHub on every push.

**Planned for 1.2:**


- Turn on "Continue with Google" (already built): Google Cloud OAuth consent screen + Web client + two Android clients for `com.babynou.app` (upload key SHA-1 and Play App signing key SHA-1), Supabase Google provider, then `googleWebClientId` in config.js and a new build. Steps: README → Sign in with Google.
- Premium payments (Play subscription + RevenueCat), with an in-app heads-up before features become paid.

## Released

### 1.1 (versionCode 3), sent to Play for review December 30, 2026; live on Google Play January 1, 2027

Changes since the 1.0 build:

- Nursing is pink (it was dark blue) in Right now, the legend, the day strip and the Trends nursing chart. Bottles stay blue.
- Right now: Feed and Milk are now one Feed row (last feed time and amount, next feed, milk total and feed count, with the milk bar). A new Sleep row shows Awake / Sleeping time, the last nap or night sleep, total sleep for 24 h (or a daily average in the 7-day view) with the usual range for the baby's age, and a bar of night sleep and naps. It appears once sleep has been logged.
- Formula countdown (Premium): the Bottle form opens with a "Feed now / For later" switch for families who give formula (no separate tile); "For later" and "+ Made a bottle" start a countdown for a prepared bottle: 2 hours on the counter, 24 hours in the fridge (CDC). A "Formula ready" card on Home shows the time left, turns orange in the last 15 minutes and red with "Toss it" after. Notifications 15 minutes before and at expiry. The Bottle form has a "From the prepared bottle" checkbox (like "From the milk stash"): checked by default, it marks the prepared bottle as used so the card clears, warns if that bottle was past the safe time, and fills in the amount if left blank. Unticking it or deleting the bottle puts the prepared bottle back; Quick add links a prepared bottle that was still good. Prepared bottles don't appear in the log.
- Nursing shortcuts (Premium): in the Breastfeed form, "Just finished?" logs a feed that ended now in two taps (Left / Right / Both, then 5, 10, 15 or 30 min); the timer buttons sit under "or start a timer", above the manual fields, and the form suggests which side to start on based on last time. The running nursing timer has "Switch sides after 5m / 10m / 15m" with a vibration, a message and a notification.

- Milk stash tile (Premium) in the log row, after Pump, showing how much milk is in the stash. Tapping it jumps to the Milk stash card (or opens Add milk when there's no stash yet). It can be moved or hidden in Settings like the other tiles.

- Two new icon styles in Settings → Look: Outline (colored ring, no fill) and Stickers (white tilted stickers with a colored outline).

- The Bottle form starts with the same contents as the last bottle (formula or breast milk).

- Growth form: height and head size each have their own in / cm switch (head defaults to cm, as most doctors measure it); belly and chest follow the head unit. Each choice is remembered.
- Growth form: when a height or head size only makes sense in the other unit (for example 21.5 typed while cm is selected), the warning shows the number in the unit typed and offers a one-tap fix ("Use 21.5 in") that converts just that field.

- Opening the app: a signed-in parent now sees their own log straight away (from this phone's copy) while the app checks the connection, instead of the sample data for a moment.
- Sample data: a sleep that is still going on shows as "Sleeping" with a running timer (it used to say "Awake 0m, woke just now" at night).

- Free accounts keep their whole history (it used to be the last 3 days). Premium sells insights, not access to your own records.
- Homepage for visitors: signed-out web visitors see what Babynou is (Track · Share · Understand, Start free, Google Play button once `playUrl` is set in config.js, privacy line) above the sample log. Search and link-preview tags added.
- Share a summary (Premium): from Right now (share icon) or While you were away (Share), a plain-text handoff for the last 6, 12, 24 or 48 hours or today: feeds, sleep, diapers, medicine, temperature, pumping, notes. The text can be edited right there before sharing, and there is a Copy button.
- Ask: personal answers show what they were based on ("Based on the last 7 days of the log: 40 feeds · 30 diapers · …") and a "Worth asking your pediatrician" tag when the answer points to the doctor.
- Edit history: when someone changes an entry by hand, the log shows "edited by …" and the entry shows "Added by Ayelle · edited by Dulex, 3:10 PM".
- Private usage counts for the owner: migrations/006-usage-counts.sql (sign-ups, first log, active families, invites, week-1 retention, Ask use). Nothing leaves your database.

- History → Trends: "Typical day" is replaced by **By the numbers**: total diapers (wet · dirty · both), feeds (about N a day), milk by bottle (in gallons/liters), nursing, sleep and pumping since day one; records (longest sleep, biggest bottle, most diapers in a day); "Who logged" bars for shared logs; the next round number ("Diaper #100 is 32 away"); and a Share button.

- Ask: a **New question** button (stays at the top while you scroll) clears the conversation and goes back to the suggestions. Tapping the Ask tab again does the same.

- Ask: **Your recent questions** at the top of Ask shows the last 5 questions. Tap one to read the answer again (it doesn't use a question), or tap "Ask again with the latest log" for a new answer. Saved on the device only, with a Clear history button. New questions always get a fresh answer.

- Ask: the keyboard no longer pops up by itself when you open Ask or tap New question; it opens only when you tap the text field, and closes after you send so the answer is in view.

- Ask: the suggested questions are now the 5 baby questions parents search for most: crying, how much to feed, how much a newborn should sleep, spit-up after feeding, and diaper rash. New built-in answers (free, instant, with AAP/Nemours/Nationwide Children's sources) for crying, newborn sleep and diaper rash. Built-in answers now match more reliably (longer phrases win).

- Ask: new layout. The question box (with voice) is at the top. Four topic tiles (Feeding · Sleep · Diapers · Health) open short lists of built-in answers. Riyah's log questions are one swipeable row with See all, and Recent shows the last 2 questions with See all. Back to topics returns from any answer.

- Ask: 10 more built-in answers under the topic tiles (each with AAP/CDC/Nemours sources): hunger and fullness cues, starting solids, water, safe sleep, swaddling, pacifiers, constipation, taking a temperature, umbilical cord care, and jaundice. Feeding now has 8 questions, Sleep 5, Diapers 5 and Health 7.

- Home header: Weight and Height now show how old the reading is ("today", "5 d ago", "4 wk ago"). Past 3 weeks it turns amber so it's clear it's time for a new measurement; with none yet it says "add one".

- Ask: the first time you ask about the baby's log, a screen explains exactly what is sent to Anthropic (the Claude AI) and what isn't, with Allow / Not now. The choice can be changed in Settings → Data and backup (new "Ask Babynou" panel). Built-in answers never need it. Privacy policy updated to match. (Required by Apple's App Review guideline 5.1.2(i) for an iPhone version; good practice on Android.)

- **Package name changed to `com.babynou.app`** (was `app.lexcellent.bebenou`) before the first Play release. This is a new Play app entry. If Google sign-in is set up for Android, make new Android OAuth clients for `com.babynou.app` (README → Sign in with Google), and use `com.babynou.app` in RevenueCat.

- Three playful themes: **Sunny Playroom** (sky blue, toy-box primaries), **Bubble Bath** (aqua, bubblegum pink, lemon) and **Crayon Box** (bold colors on cream paper). Unlike the other themes, they also recolor the entry types, in light and dark. Three matching icon styles: **Toy blocks**, **Bath bubbles** (each bubble catches the light in a different spot) and **Crayon** (hand-drawn wobbly lines). Settings → Appearance.

- **Baby photo**: tap the round photo spot next to the baby's name on Home to add a photo. It shows as an avatar and, softly blurred and dimmed, behind the top of Home (choose which part shows and how much blur, or turn the background off). It's a hidden entry, so it syncs to everyone on the log; viewers can tap to see it. Stored in the same private photos bucket. Optional: "Also show it faintly behind the Right now card" (heavily blurred and 85–89% covered by the card color, so the numbers stay readable; the card's size and layout don't change; turned off for people who ask their phone for more contrast).
- **Month cards**: on each monthiversary (for a week, up to 2 years), Home offers "Riyah is 2 months old! Make card". The card has a photo (her baby photo, a photo from that month, one picked just for the card, or none), "2 months", the date, and the month in numbers (weight, height, diapers, feeds). Made on the phone, nothing uploaded. Share or Save. Also from History → Trends → By the numbers → Month card.

- **New logo** (parent and baby in a heart): app icon (launcher, round and adaptive icons), splash screen, Play icon and feature graphic, website favicon, home-screen icons and link preview image. The original artwork is in `store-assets/logo-source.png`.

**Release notes for Play** (≤ 500 characters, update as items are added):

> • New Ask: topics with more trusted answers, and your recent questions saved.
> • Add your baby's photo to Home, and make a card each month.
> • By the numbers: every diaper, bottle and nap since day one.
> • Share an editable summary with a partner or sitter.
> • Sleep on Home, formula countdown, Milk stash tile, two-tap nursing.
> • New playful themes and icon styles.
> • Opens straight to your log, plus many fixes.

**To release:** `git pull`, then in `android-app`: `npm run sync`. `versionCode` 4 / `versionName` 1.1 are already set (2 and 3 were used by earlier uploads) in `android/app/build.gradle`. Build the signed bundle with the same keystore, upload to Production, paste the notes, then move this section under "Released" with the date.


### 1.0 (versionCode 1), submitted to Play November 28, 2026

First release, built from commit 474b6ac. Every feature free (`premiumOpen: true`).
