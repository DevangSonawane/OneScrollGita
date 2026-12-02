# App Store search update (iOS, English India listing), 2026-11-30

reviewed: false. Written by Claude Code, agreed with the owner in chat.

## Why
On 2026-11-30 (India store, 2 days after launch, 0 ratings) the app did not
show in the top ~190 results for "bhagavad gita", "gita", "geeta", "krishna"
or "bhagavad gita as it is". It was #29 for "prabhupada", #91 for
"bhagavad gita hindi" and #101 for "shloka". The old subtitle repeated
"Bhagavad Gita", which is already in the name.

## Name (unchanged, owner decision)
One Scroll Gita: Bhagavad Gita

## Subtitle (30/30)
As It Is: English Shloka Audio

(Owner chose this over "As It Is: Hindi Shloka Audio" on 2026-11-30.)

## Keywords (98/100)
geeta,shrimad,prabhupada,bhagwat,krishna,arjuna,sanskrit,purport,yatharth,daily,verse,hindu,mantra

Rules: no spaces, no word that is already in the name or subtitle, no
"ISKCON" or other names that could imply endorsement.

## Languages line
The iOS build now declares English and Hindi (CFBundleLocalizations and
knownRegions), so the store page shows "English, Hindi" from the next build.
The scripture text is in Hindi; buttons and menus are still English.

## Re-check
Rank the same terms 2–3 weeks after the version with these changes is live.

## Status in App Store Connect (2026-11-30)
- New iOS version 1.1.1 created (Prepare for Submission, not submitted).
- Keywords saved on 1.1.1 (English U.K., the primary language).
- Subtitle saved in App Information. It goes live with 1.1.1.
- Still needed: a 1.1.1 build that includes the Hindi language change, then
  Add for Review.

## Hindi listing (also searched in the India store)
India's store shows English (U.K.) plus Hindi and other Indian languages, so
the Hindi listing is a second set of words people can find us by.
- Name (unchanged): भगवद गीता: One Scroll Gita
- Subtitle (unchanged): रोज़ एक श्लोक, हिंदी और ऑडियो
- Keywords, saved on 1.1.1 (99/100). Removed words already in the Hindi name
  or subtitle (गीता, भगवद गीता, gita, श्लोक, हिंदी) and added new ones:
  श्रीमद,भगवत,कृष्ण,संस्कृत,यथारूप,प्रभुपाद,अर्जुन,उपदेश,geeta,shrimad,bhagwat,hindi,saar,shlok,audio
- Promotional text already set in both languages (no change).
- Other Indian languages (Marathi, Gujarati...) only if the app ever supports
  them; a listing in a language the app does not have would mislead people.

## Screenshots (needs owner decision, visual)
The first 3 screenshots show in search results. Today they are three
similar dark text screens (Verse of the day, Reader, Hindi). The painted
Listen screens (5 "Listen to the Gita", 6 "Follow along as you listen") stand
out far more. Suggested order: 6, 2, 3, 4, 5, 1, 7, 8. Screenshot 1 also
shows "Hi, Devang"; a fresh capture without a personal name is better.
Can be changed on the 1.1.1 draft, or tested with Product Page Optimization
once there is enough traffic.

## In-App Event: Gita Jayanti (draft text, needs owner review and images)
Gita Jayanti 2026 is Sunday 20 December in India (19 December in the
Americas). Event cards appear in search results and on the product page.
Can go up to 14 days before the start, so submit by about 5 December.
- Badge: Special Event. Dates: 19–21 December 2026. Deep link: chapter 2.
- Name (28/30): Gita Jayanti: Read Chapter 2
- Short description (41/50): Mark the Gita's birthday with one chapter
- Long description (117/120): Gita Jayanti is on 20 December. Read Chapter 2,
  where Krishna's teaching to Arjuna begins, one verse at a time, free.
- Hindi name: गीता जयंती: अध्याय 2 पढ़ें
- Hindi short: गीता के जन्मदिन पर एक अध्याय पढ़ें
- Hindi long: गीता जयंती 20 दिसंबर को है। अध्याय 2 पढ़ें, जहाँ से श्रीकृष्ण का
  अर्जुन को उपदेश शुरू होता है, एक-एक श्लोक, मुफ़्त।
- Needs: event card image 1920×1080 and detail image 1080×1920 (chapter art).

## What actually decides top-5 ranks
Words only let Apple consider us. Order is decided mostly by installs per
day for that search, ratings count and score, and people keeping the app.
Top apps for "bhagavad gita" have 1,700–4,500 ratings; #3 for "gita" has 2.
1. Ship 1.1.1 so the new words go live (nothing above is live until then).
2. Ratings: the review prompt after the 3-day streak is in 1.1.0; reply to
   every review.
3. Apple Search Ads on "bhagavad gita", "gita", "geeta", "bhagavad gita hindi"
   (budget decision). Paid installs from a search are widely reported to help the organic rank
   for that search.
4. Gita Jayanti event and posts (above).
5. Re-check ranks on the same terms 2–3 weeks after 1.1.1 is live.

## Update later on 2026-11-30 (owner: screenshots stay, video, custom pages, rating prompt)

### Preview video
- Play: YouTube link https://www.youtube.com/watch?v=QZ2r4OnDo6E saved as a
  draft on the default listing (en-GB; hi-IN shows the same link). Goes live
  the next time Play changes are sent for review. Not sent: 1.2.1 is in review.
- App Store: Apple does not take YouTube links. Made an iPhone version of the
  Play promo with `store/video/make-preview-ios.sh` (886×1920, 27.7 s, 30 fps,
  stereo; App Store screenshots, no "Google Play" text) and uploaded it to
  the 1.1.1 English page. Goes live with 1.1.1.

### App Store custom product pages (submitted 2026-11-30 12:53 IST, up to 48 h review)
Each copies the live 1.1.0 page (same screenshots, owner decision), with its
own promotional text and keywords. Apple only offers keywords from the live
version's keyword field.
| Page | English keywords | Hindi keywords |
| --- | --- | --- |
| Search - Hindi Gita keywords | geeta, bhagwat, sanskrit, hindu | गीता, भगवद गीता, हिंदी, संस्कृत, geeta, gita, bhagwat, hindi |
| Search - Gita audio keywords | shloka, daily, verse, mantra | श्लोक |
| Search - As It Is Prabhupada keywords | krishna, prabhupada, arjuna, purport, spiritual | कृष्ण, यथारूप, प्रभुपाद, अर्जुन, krishna |
Promotional text (English):
- Hindi: Read all 700 Gita shlokas in Hindi and English, with the Sanskrit,
  transliteration and Prabhupada's full purports. Every verse free, no ads.
- Audio: Hear every Gita shloka recited in Sanskrit, then its meaning, and
  follow along on screen (Shravan plan). All 700 verses stay free to read,
  with no ads.
- As It Is: Srila Prabhupada's Bhagavad-gita As It Is: all 700 verses with
  Sanskrit, translation and every purport as published. Free to read, no ads.
Hindi versions of each are on the pages.
After 1.1.1 goes live, its keyword lists replace 1.1.0's: re-tick keywords
on these pages (shloka, spiritual and some Hindi words leave the lists).

### Rating prompt (in the app)
Now asked on the second reading day (days need not be in a row) once 10
verses are read, when the daily "Good work" pill closes. At most 3 asks,
90 days apart. See PRD_v12 section 1.

### Gita Jayanti In-App Event (draft saved, not submitted)
Created in App Store Connect with the English and Hindi text above, badge
Special Event, deep link gitaapp://open/verse?id=bg-02-001, no purchase
needed, runs 19 Dec 00:00 to 21 Dec 23:30 IST, shows from 5 Dec 00:00.
Images: store/events/gita-jayanti-2026/ (chapter 2 art; card 1920×1080,
detail 1080×1920). Owner reviews, then Add for Review before 5 Dec.

## Rank check 2026-12-01 (India store, apps.apple.com web search)
1.1.2 went live 2026-11-30 23:19 UTC with the new subtitle and keywords
(about 1 day live, 2 ratings). The web search shows only the top 12
results, so "below 12" means not on that list. iPhone search can order a
little differently.
| Search term | 2026-11-30 | 2026-12-01 |
| --- | --- | --- |
| gita | not in top ~190 | 7 |
| bhagavad gita as it is | not in top ~190 | 6 |
| bhagavad gita | not in top ~190 | 12 |
| geeta | not in top ~190 | 11 |
| krishna | not in top ~190 | 11 |
| bhagavad gita hindi | 91 | 11 |
| shloka | 101 | 10 |
| sanskrit shloka | not checked | 5 |
| gita audio | not checked | 10 |
| bhagwat geeta | not checked | 11 |
| one scroll gita | not checked | 1 |
| prabhupada | 29 | below 12 |
| shrimad bhagavad gita | not checked | below 12 |
| gita in hindi | not checked | below 12 |
Too early to judge (new apps often get a short boost after launch).
Re-check the same terms in mid-December.

## Rank check 2026-12-03 (India store, apps.apple.com web search)
Same method as 2026-12-01 (web search shows the top 12 only). Store page
shows 1 rating (5.0) on the India storefront, Language "EN" only.
| Search term | 2026-12-01 | 2026-12-03 |
| --- | --- | --- |
| one scroll gita | 1 | 1 |
| gita | 7 | below 12 |
| bhagavad gita as it is | 6 | 9 |
| bhagavad gita | 12 | 12 |
| geeta | 11 | below 12 |
| krishna | 11 | below 12 |
| bhagavad gita hindi | 11 | below 12 |
| shloka | 10 | below 12 |
| sanskrit shloka | 5 | below 12 |
| gita audio | 10 | below 12 |
| bhagwat geeta | 11 | below 12 |
| prabhupada | below 12 | below 12 |
| shrimad bhagavad gita | below 12 | below 12 |
| gita in hindi | below 12 | below 12 |
| gita as it is | not checked | 3 (of 5) |
| bhagavad gita audio | not checked | 10 |
| yatharth geeta | not checked | 5 (of 5) |
| daily gita | not checked | below 12 |
The new-app boost from 1.1.2 is fading, as expected. Ratings and installs
per search now decide the order.

### Gita Jayanti event submitted (2026-12-03)
Owner asked in chat to submit it. Added for Review and submitted on
2026-12-03 (status Waiting for Review, up to 48 h). Event ID 6840882038.
Shows from 5 Dec, runs 19–21 Dec IST.

### Why the store page shows only "EN"
1.1.3 is live, and Info.plist lists en and hi, but the app bundle only has
Base.lproj. Apple builds the store's language list from the .lproj folders
in the bundle, so Hindi does not show. Fix: add en.lproj and hi.lproj
(InfoPlist.strings) to the Runner target in the next build.

## Play Store rank check 2026-12-01 (India, play.google.com web search)
Package com.onescrollgita.app, rating 5.0. The web search lists 18–50 apps
per term (one flat list); "not listed" means below that list.
| Search term | Rank | Apps listed |
| --- | --- | --- |
| one scroll gita | 1 | 50 |
| gita | 21 | 29 |
| bhagavad gita | 25 | 30 |
| bhagwat geeta | 49 | 50 |
| geeta | not listed | 30 |
| krishna | not listed | 30 |
| bhagavad gita as it is | not listed | 18 |
| bhagavad gita hindi | not listed | 50 |
| gita in hindi | not listed | 50 |
| shrimad bhagavad gita | not listed | 30 |
| prabhupada | not listed | 30 |
| shloka | not listed | 29 |
| sanskrit shloka | not listed | 30 |
| gita audio | not listed | 29 |
No earlier Play rank check to compare with; this is the baseline.
