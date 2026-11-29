# One Scroll Gita: growth plan toward 1M Play installs

Written 2026-11-28 by Claude Code from Play Console data. reviewed: false.

## Where we are (Play Console, 29 Oct – 25 Nov 2026)

| Step | Number | Rate |
| --- | --- | --- |
| Store impressions | 3,040 | |
| Store page visitors | 105 | 3.5% of impressions |
| Installs | 38–40 | 36% of visitors (healthy) |
| First opens | 24 | 60% of installs |
| 7-day retained devices | 1 | the biggest leak |
| Total | 10+ downloads, 7 reviews, 5.0★ | |

1M in 12 months is about 2,700 installs a day. Today is about 1.4 a day.
Gita apps that reach 1M+ get there from search ranking (installs, ratings
volume, retention) plus word of mouth. A better store page alone will not.

## What changed today (28 Nov)

- New English listing text, keyword-led, with honest claims (`store/listing.md`).
- New Hindi (hi-IN) listing, so Hindi-language Play users get a Hindi page.
- 8 new phone screenshots (`store/screenshots/play-osg/`).
- Data safety updated to declare the optional Google sign-in (name, email,
  user ID, purchase record) with the delete-account URL. The old "No data
  collected" answer was wrong for 1.2.0.

## The plan, in order of impact

### 1. Fix retention (product; needs owner decisions)
Search ranking rewards apps people keep. 1 of 24 devices stayed a week.
- Keep sign-in optional at first launch. The unreleased no-skip build (owner
  decision 2026-11-22) adds a wall before the first verse; ship it only after
  measuring 1.2.0 retention. It also makes the "read without an account"
  lines in the privacy policy untrue.
- Show the first verse within 10 seconds of first open.
- Make the daily reminder an explicit opt-in on day 1 (local notification,
  already allowed by v2).
- Watch Play Console > Retention weekly after each release.

### 2. Get reviews (product; needs a spec)
7 reviews will not rank. Top competitors have thousands.
- Add Google Play's in-app review prompt after a happy moment (7-day streak,
  finished chapter). Needs the `in_app_review` package and a PRD entry.
- Reply to every review in Play Console.

### 3. Store page (done today; keep iterating)
- Run a Store listing experiment (Grow users > Store listing experiments):
  short description A/B first, then screenshot order (Listen first vs verse first).
- Add a 30-second promo video (YouTube link in the listing).
- Add foldable screenshots before April 2027 (Play's adaptive quality rule).
- Localize more listings only for languages the app supports (en, hi).

### 4. Word of mouth (free, no code)
- Verse share images already link to the Play page. Post one verse image a
  day on Instagram, WhatsApp Channel and YouTube Shorts from the app's own
  accounts, with the Play link.
- Short videos: a shloka recited (Shravan audio) over the chapter art, 15–30 s.
- Ask happy users (the 7 reviewers) to share with their satsang groups.

### 5. Community and timing
- Gita Jayanti (Mokshada Ekadashi, December; confirm the date) is the
  biggest search spike of the year for Gita apps. Prepare a post, a share
  card and a "read chapter 2 today" push from your channels a week ahead.
- Temples, Bhakti Vriksha and Gita study groups that read Prabhupāda's text:
  offer the app as a free study companion. Do not imply ISKCON or BBT
  endorsement in any material.
- Ekadashi and Janmashtami are smaller yearly spikes.

### 6. Paid installs (optional, budget decision)
- Google App campaigns (Google Ads) target Play search for "bhagavad gita".
  No SDK or in-app analytics is needed; Play Console counts the installs.
  Start small (₹500–1,000/day) only after retention is fixed, otherwise paid
  users leave like organic ones.

## Weekly numbers to watch
Impressions, store visitor → install rate, first opens, day-1 and day-7
retention, rating count, and installs from search vs explore.
