# iOS search rank: free plan (2026-12-03)

reviewed: false. Written by Claude Code after the owner asked for top-5 search
ranks with no ad budget. 

## Where we stand (India store, 2026-12-03)
Top 5 today: "one scroll gita" #1, "gita as it is" #3, "yatharth geeta" #5.
Close: "bhagavad gita as it is" #9, "bhagavad gita audio" #10, "bhagavad gita" #12.
Lost since 1 Dec: "gita", "geeta", "shloka", "sanskrit shloka", "gita audio",
"bhagavad gita hindi" (all now below 12). 1 rating on the India store.

Order is decided mostly by installs that come from a search, ratings and how
many people keep the app. Free levers only move this with real people, so the
plan is: (1) be a match for more searches, (2) send our existing readers to the
iOS app, (3) catch the Gita Jayanti week.

## 1. Code change already made (ships with the next build)
`ios/Runner/en.lproj` and `ios/Runner/hi.lproj` (InfoPlist.strings, same
display name "One Scroll Gita"). Apple builds the store's language list from
these folders; today the page shows only "EN". With them it shows
"English, Hindi", which helps people searching in Hindi trust the listing.

## 2. Keywords for 1.1.4, English (U.K.) listing (100/100)
Saved in App Store Connect on 2026-12-03 (owner asked in chat) on the new
1.1.4 version (Prepare for Submission). Live only once 1.1.4 is approved.
What's New for 1.1.4, saved in App Store Connect 2026-12-03 (reviewed: false):

English:
> Get ready for Gita Jayanti on 20 December: read Chapter 2, where Krishna's
> teaching to Arjuna begins, one verse at a time.
>
> The App Store now lists Hindi as one of the app's languages, so it is easier
> to find in Hindi. All 700 verses, with Sanskrit, Hindi and English
> translations and purports, stay free with no ads.
>
> If the app helps you, an honest rating helps others find the Gita too.

Hindi:
> गीता जयंती (20 दिसंबर) की तैयारी: अध्याय 2 पढ़ें, जहाँ से श्रीकृष्ण का अर्जुन
> को उपदेश शुरू होता है, एक-एक श्लोक।
>
> अब App Store पर हिंदी भी ऐप की भाषा के रूप में दिखती है, जिससे हिंदी में ऐप
> ढूँढना आसान है। सभी 700 श्लोक, संस्कृत, हिंदी और अंग्रेज़ी अनुवाद और तात्पर्य के
> साथ, मुफ़्त और बिना विज्ञापन।
>
> अगर ऐप आपके काम आए, तो एक सच्ची रेटिंग दें, इससे दूसरों को भी गीता तक पहुँचने
> में मदद मिलती है।
Today (98/100):
`geeta,shrimad,prabhupada,bhagwat,krishna,arjuna,sanskrit,purport,yatharth,daily,verse,hindu,mantra`

Proposed (100/100):
`geeta,shrimad,bhagwat,hindi,prabhupada,yatharth,sanskrit,path,saar,jayanti,geetha,shlok,arjuna,daily`

- Added "hindi": the English listing has no "hindi", and "bhagavad gita hindi"
  and "gita in hindi" are big searches the app fully covers.
- Added "path" (geeta path), "saar" (gita saar), "jayanti" (gita jayanti, peak
  19–21 Dec), "geetha" (South Indian spelling), "shlok" (Hindi spelling).
- Dropped "krishna" (results are mostly non-Gita apps; we are below 12),
  "mantra" and "hindu" (mantra/calendar apps win those), "purport" and "verse"
  (few searches; "verse" is matched by the description anyway).
- Name and subtitle stay as they are (owner decision).

Hindi listing: unchanged (already 99/100 and covers हिंदी words).

Custom product pages: after 1.1.4 is live, re-tick keywords on the three
pages (Apple only offers words from the live keyword field).

## 3. Send existing readers to the iOS app (free, biggest lever)
Rules: real people only, never offer anything for a rating or a review, never
ask for 5 stars. Asking people to search (rather than tap a link) helps the
rank for that search.

**WhatsApp / Instagram story (English)**
> One Scroll Gita is now on iPhone. All 700 verses of the Bhagavad Gita with
> Sanskrit, Hindi and English and the full purports, free with no ads.
> Open the App Store and search "bhagavad gita as it is" to find it.
> If it helps you, an honest rating on the App Store helps others find it too.

**WhatsApp (Hindi)**
> One Scroll Gita अब iPhone पर भी है। भगवद गीता के सभी 700 श्लोक, संस्कृत,
> हिंदी और अंग्रेज़ी में, पूरे तात्पर्य के साथ, मुफ़्त और बिना विज्ञापन।
> App Store में "bhagavad gita as it is" खोजें।
> अगर ऐप अच्छा लगे, तो App Store पर अपनी सच्ची रेटिंग ज़रूर दें।

**Gita Jayanti post (send 18–20 Dec)**
> Gita Jayanti is on 20 December. Read Chapter 2, where Krishna's teaching to
> Arjuna begins, one verse at a time, free in One Scroll Gita (iPhone and
> Android). Search "one scroll gita" on the App Store or Play Store.

Where to share (owner's own accounts and groups only): family and satsang
WhatsApp groups, Instagram/LinkedIn of the team, college groups, temple study
circles who already read the Gita. Replies to every App Store review the same
day (no "Hare Krishna"/"Srila Prabhupada" in public replies).

## 4. Already in place
- Gita Jayanti In-App Event submitted 2026-12-03 (shows from 5 Dec).
- Review prompt: second reading day, 10 verses, at most 3 asks.
- Three custom product pages (Hindi, audio, As It Is).

## 5. Re-check
Rank the same terms on 15 Dec and 22 Dec (after Gita Jayanti).
