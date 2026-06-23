# Go-to-market kit — MaplePass

Files in this folder:

- **SCREENSHOTS.md** — exact screens, order, and caption copy for the App Store.
- **frames.html** + **export-frames.js** — drop your raw screenshots in `images/`,
  get polished, captioned 1290×2796 App Store images out.
- **support.html** — hostable support page (App Store Connect requires a support URL).
- **privacy.html** — hostable privacy policy (required; matches the app's privacy manifest).

Host `support.html` + `privacy.html` free on **GitHub Pages** (or Netlify/Cloudflare
Pages), then paste their URLs into App Store Connect. (Support email is already set to
`info@softinsights.au`.)

---

## The listing (copy/paste)

- **App name (App Store):** `MaplePass: Citizenship Test`  ·  **Home-screen label:** MaplePass
- **Subtitle (30):** `Pass the Canadian test, fast`
- **Keywords (100):** `canada,citizenship,test,prep,discover canada,mock exam,flashcards,IRCC,study,quiz,2026,oath`
- **Promo text:** Practice sets, timed mock exams, flashcards, and a maple-leaf matching game — everything to pass, fully offline.
- Full description is in `../PUBLISHING.md`.

ASO notes: the **subtitle + keyword field** drive 80% of search ranking — don't waste
words repeating "MaplePass". Don't add spaces after commas in the keyword field
(wastes characters). "discover canada" and "IRCC" are high-intent terms competitors rank for.

---

## Pricing that converts

Anchor on the **annual** plan; make weekly look expensive so monthly/annual feel smart.

| Plan | Suggested price (CAD) | Role |
|---|---|---|
| Weekly | $4.99 | Decoy / urgency ("test is soon") |
| Monthly | $9.99 | Default |
| Annual | $29.99 | **Best value — highlight this** |

- Keep the **1-day free trial** on monthly + annual (already configured).
- Most citizenship-test buyers have one deadline, so weekly + monthly capture the
  "cramming next week" crowd; annual catches the planners. Test prices after launch.

## Paywall best practices (already built — tune the copy)
- Show the **outcome** first ("Pass on your first try"), then a tight benefit list.
- Pre-select **Annual** with a "Best value" badge; show price-per-week math.
- One primary CTA ("Start free trial"), visible Restore + Terms + Privacy links.
- Trigger the paywall on **intent** (tapping a locked part/mock), not on launch.

## Get reviews (huge for ranking) — ✅ built in
The app asks for a rating **once, right after the first passed mock exam** (peak
happiness), using the system `requestReview` prompt and a persisted flag so it never
repeats. Apple additionally rate-limits this to ~3 prompts/year. Nothing to configure.

## Where the buyers are (launch channels)
- **Reddit:** r/ImmigrationCanada, r/citizenship, r/NewToCanada — answer questions, mention the app honestly.
- **Facebook groups** for newcomers / PR-to-citizen, by city.
- **Settlement agencies & public libraries** — they hand out study help; offer promo codes.
- **Google/TikTok:** short "how to pass the citizenship test" clips → link in bio.
- **App Store search ads** on `citizenship test` — cheap, extremely high intent.

## Optional growth levers (ask me to build)
- One-time **rate-us** prompt after a passing mock.
- **French localization** — doubles the addressable market (you've deferred this).
- Shareable **"I passed" image card** (text share already ships).
