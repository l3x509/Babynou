# Google Play listing for Babynou

> **Name: Babynou.** Before the first upload, have a trademark attorney run a knockout search (US and EU; mention the existing "Bebou: Baby Tracker" app) and register the domain.

Package name: `app.lexcellent.bebenou` (permanent, can't be changed after the first upload)
Category: Parenting · Contains ads: No · In-app purchases: No. Version 1 launches with every feature free (`premiumOpen: true` in config.js). Premium comes in a later update.
Privacy policy URL: https://l3x509.github.io/Baby-App/privacy.html
Account deletion URL: https://l3x509.github.io/Baby-App/delete-account.html
Contact email: privacy@lexcellentsolutions.com (create this mailbox first)

If you move the site to its own domain, update both URLs here and in Play Console.

Limits: app name 30 characters, short description 80, full description 4,000.

Graphics in this folder:
- `play-icon-512.png`: app icon, 512 × 512
- `feature-graphic.png`: 1024 × 500
- `screenshots/`: eight captioned phone screenshots, 1080 × 1920, in upload order: 1 Home (Right now), 2 Classic tiles Home, 3 Milk stash, 4 Logging a bottle, 5 Week view, 6 Trends (dark), 7 Ask Babynou, 8 Growth. They use a fictional 3-week-old ("Ava"). Rebuilt Nov 27 from the current app (`tools/shots.js` then `tools/compose.js`).

---

## English (en-US), default

**App name (30):**
Babynou: Baby Tracker & Log

**Short description (80):**
Track feeds, diapers, milk and growth. Share live with anyone who helps.

**Full description:**

Babynou ("our baby") is a baby log for everyone who cares for your little one: a single parent, two parents, grandparents or a sitter. Log a feed, a bottle or a diaper in one tap, see the whole day at a glance, and share it live with anyone you invite.

LOG IN ONE TAP
• Breastfeeding with a left and right timer, bottles in oz or ml, solids and pumping.
• Sleep with a live timer, naps and night sleep.
• Wet and dirty diapers, and potty training.
• Spit-ups, with a clear note when it's time to call the doctor.
• Growth, teeth, temperature, medicine, symptoms, doctor visits and vaccines.
• A daily vitamin D check-off, so two parents never miss or double a day.
• A milestones checklist for 2, 4, 6, 9 and 12 months.
• Tummy time, bath, walks, and your own trackers, like vitamin D drops.

SHARED WITH ANYONE WHO HELPS (OPTIONAL)
• Invite your coparent, a grandparent or a caregiver with a one-time code.
• Every entry shows who logged it.
• "While you were away" shows what your family logged since you last looked.
• Give someone view-only access when they only need to look.

SEE WHAT'S COMING UP
• The next nap window, based on typical awake times for your baby's age.
• When the next feed is usually due, based on your last 3 days.
• Upcoming doctor appointments, with details you can copy and send.
• The next well-baby checkup on the American Academy of Pediatrics schedule.

IS SHE GETTING ENOUGH?
• A clear check of feeds, milk, wet and dirty diapers against the usual ranges for her age.
• A gentle heads-up when a feed seems overdue, right on the Feed line.
• Average amount per feed and time between feeds, top-ups included.

UNDERSTAND THE PATTERNS
• A 24-hour timeline for each day.
• 7, 14 and 30-day charts for sleep, feeds, milk and diapers.
• Growth charts with the WHO median as a reference line.
• A teeth chart based on the American Dental Association's timeline.

MILK STASH, REMINDERS AND REPORTS
• Track pumped milk in the fridge and freezer, oldest first, with use-by dates.
• Safe storage times for breast milk and formula, from the CDC, one tap away.
• A reminder to get the next bottle ready.
• Reminders for the next feed, vitamin D, medicine and appointments.
• A doctor report (PDF) with growth, the last 14 days and health notes.
• Works offline and syncs when you're back online.

MAKE IT YOURS
• Eight warm themes, each with a light and dark version, plus a dim night mode for 3 AM feeds.
• Five icon styles, including emoji.
• Arrange the log tiles in the order you use them.

YOUR DATA, YOUR CALL
• No ads and no tracking.
• Save a backup or export a spreadsheet for your pediatrician.
• Delete your account any time, in the app or on the web.

ASK BABYNOU
• Ask questions like "Is she getting enough milk?" and get answers from trusted pediatric sources.
• Personal answers look at your baby's recent feeds and diapers.
• Urgent symptoms always point you to 911 or your pediatrician first.

Babynou is a log, not medical advice. Nap windows, growth reference lines and fever notes are general information from public sources (Cleveland Clinic, the World Health Organization, the American Academy of Pediatrics, the American Dental Association). Always follow your pediatrician's guidance.

---

## Play Console answers

**App access:** Without signing in, the app shows sample data. Logging your own baby needs an account. Provide a review account (email + password) with a baby already added, under App content → App access.

**Ads:** No ads.

**Content rating questionnaire:** Pick the category for utility or productivity apps (not games or social networks). No violence, sexual content, profanity, drugs, gambling or user-generated content shared publicly. Users share logs only with people they invite. Expected rating: Everyone / PEGI 3.

**Target audience and content:** 18 and over only. The app is for parents and caregivers; children don't use it. This keeps it out of the Families program.

**Data safety:**
- Data collected: Personal info → Email address, Name (the family display name; from Google if the parent uses "Continue with Google") · Health and fitness → Health info (the baby's logs) · Photos and videos → Photos (optional: milestone and profile photos the parent adds). None of it is used for ads or analytics.
- Purpose: App functionality and Account management.
- Shared with third parties: No (Supabase and Anthropic are service providers processing data on our behalf, which Play doesn't count as sharing). Ask Babynou sends the question and a log summary (no names or email) to Anthropic only when a parent asks for a personal answer.
- Encrypted in transit: Yes.
- Users can request deletion: Yes, in the app and at the account deletion URL above.

**Health apps declaration** (App content → Health apps): Babynou has health features, including a spit-up log, vitamin D check-off and a developmental milestones checklist. Closest categories: Nutrition and Weight Management (feeding), Sleep Management (sleep), Activity and Fitness (growth measurements), Medication and Treatment Management (medicine log), and health status monitoring (temperature). It doesn't connect to medical devices and isn't a regulated medical device.

**AI-generated content:** Ask Babynou uses Claude (Anthropic) for personal answers. Every AI answer has a Report button (reasons: wrong or unsafe, not helpful, offensive); reports are saved to the ask_reports table for review. Emergencies (trouble breathing, turning blue, seizure, hard to wake) skip the AI and show "Call 911 now".

**Account deletion:** In-app at Settings → Account → Delete my account; web at the account deletion URL above.

**Testing:** If the app is published from the Lexcellent Solutions LLC organization account (like Haiti Quiz Challenge and Paskle), the 12-tester, 14-day closed test for new personal accounts doesn't apply. Still start with Internal testing.
