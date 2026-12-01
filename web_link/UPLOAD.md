# Uploading the verse links to onescrollgita.asynk.in

Shared verses link to `https://onescrollgita.asynk.in/v/2.47` (docs/PRD_v16.md).
These files make that link open the app, or the store when the app isn't
installed. The site is on Hostinger; everything goes into **public_html**.

## 0. One thing to fill in first (Android)

Open Play Console → One Scroll Gita → **Test and release → App integrity →
App signing**. Copy **"SHA-256 certificate fingerprint"** under *App signing
key certificate* (not the upload key). Paste it into
`web_link/.well-known/assetlinks.json` in place of
`PASTE:THE:PLAY:APP:SIGNING:KEY:SHA256:HERE` (keep the quotes and colons).

## 1. Upload the files (Hostinger → Websites → File Manager → public_html)

| From this repo | To public_html |
| --- | --- |
| `web_link/.well-known/apple-app-site-association` | `.well-known/apple-app-site-association` (no file extension) |
| `web_link/.well-known/assetlinks.json` | `.well-known/assetlinks.json` |
| `web_link/.well-known/.htaccess` | `.well-known/.htaccess` |
| `web_link/v/index.html`, `og.jpg`, `icon.png` | `v/index.html`, `v/og.jpg`, `v/icon.png` |

Create the `.well-known` and `v` folders if they don't exist. In File Manager,
turn on "Show hidden files" to see names starting with a dot.

## 2. Add the rewrite lines

Open `public_html/.htaccess` (create it if missing) and paste the lines from
`web_link/htaccess-lines.txt` **above** the lines that are already there. The
site sends every address to its home page; these lines must come first so
`/v/...` and `/.well-known/...` are left alone.

## 3. Check (from your Mac)

```bash
curl -sI https://onescrollgita.asynk.in/.well-known/apple-app-site-association | grep -i content-type
```

```bash
curl -s https://onescrollgita.asynk.in/.well-known/assetlinks.json
```

```bash
curl -s https://onescrollgita.asynk.in/v/2.47 | grep -o "Open in One Scroll Gita"
```

The first should say `application/json`, the second shows your fingerprint,
the third prints `Open in One Scroll Gita`. Then:

- Google's checker: https://developers.google.com/digital-asset-links/tools/generator
  (site `onescrollgita.asynk.in`, package `com.onescrollgita.app`, your fingerprint).
- iPhone: install a build that has the Associated Domains change (owner build
  of 2026-11-29 or later), paste `https://onescrollgita.asynk.in/v/2.47` into
  Notes and tap it: the app should open on 2.47. Apple caches the file, so a
  fresh install may take a few minutes.
- Instagram: post a story with a link sticker to the same address and tap it
  from another account.

## Nothing else changes

The privacy page and the rest of the site stay as they are.

## App Clip update (docs/PRD_v17.md)

Upload only after the app version that contains the App Clip is live on the
App Store. Replace two files, same places as above:

- `web_link/.well-known/apple-app-site-association` (adds the `appclips` section)
- `web_link/v/index.html` (the banner tag names the App Clip)

Then, in App Store Connect, set up the App Clip experiences (PRD_v17
section 1). Apple's CDN may take up to a day to pick up the new Apple file.
