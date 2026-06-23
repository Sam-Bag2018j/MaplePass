# MaplePass — Publishing Guide

Everything in this file is what *you* need to do in App Store Connect / Xcode to
ship. The app itself is feature-complete and builds clean.

---

## 1. Privacy policy (host this text at a public URL)

> **MaplePass — Privacy Policy**
>
> MaplePass does not collect, transmit, or share any personal data.
> The app works entirely offline. All of your progress — quiz results,
> flashcards, streaks, checklists, and settings — is stored only on your device
> and is never sent anywhere. We use no analytics, no advertising, and no
> third-party tracking.
>
> Subscriptions are processed by Apple. We never see your payment information.
> If you delete the app, your local data is removed with it.
>
> Contact: info@softinsights.au

A privacy-policy **URL is required** by App Store Connect. A free GitHub Pages or
Notion page is fine. The in-app `PrivacyInfo.xcprivacy` already declares
"no tracking / no data collected."

---

## 2. App Store listing copy (suggested)

- **Name (App Store, 30 max):** `MaplePass: Citizenship Test`
- **Home-screen label:** MaplePass  (already set via `INFOPLIST_KEY_CFBundleDisplayName`)
- **Subtitle (30):** `Pass the Canadian test, fast`
- **Promotional text:** Practice sets, timed mock exams, flashcards, and a maple-leaf
  matching game — everything you need to pass, fully offline.
- **Keywords:** `canada,citizenship,test,prep,discover canada,mock exam,flashcards,IRCC,study,quiz`
- **Description (draft):**
  > Get ready to pass the Canadian citizenship test with confidence.
  >
  > • 159+ practice questions, each with a plain-English “Good to know” explanation
  > • Practice by parts — work through small sets and track your mastery
  > • Timed mock exams using the real 20-question / 15-to-pass format
  > • Flashcards with spaced repetition, plus save any question as a card
  > • A fast Matching game for capitals, dates, and famous firsts
  > • Memory hooks, “Don’t confuse these,” a 1-hour cram, and a last-10-minutes review
  > • Your province’s current facts (PM, premier, mayor…) built in and kept up to date — no internet needed
  > • The official guide bundled in, with deep links from every answer
  > • Beautiful light & dark themes, full VoiceOver and Dynamic Type support
  >
  > MaplePass is an independent study aid and is not affiliated with the
  > Government of Canada or IRCC.

---

## 3. Subscriptions (App Store Connect → In-App Purchases)

The local `Configuration/Products.storekit` is for **testing only**. Before release:

1. Create an **auto-renewable subscription group** ("MaplePass Pro").
2. Create the three products with the **same product IDs** used in the app
   (`com.hackerbank.DiscoverCanadaPrep.weekly` / `.monthly` / `.annual` — verify
   against `Products.storekit`).
3. Add the **1-day free trial** as an introductory offer on monthly/annual.
4. Fill in localized display names, prices, and the subscription review screenshot.
5. Add the required **Terms (EULA)** and the **privacy-policy URL** above; the
   paywall already links to them — point those links at your hosted pages.

## 4. App review notes (paste into "Notes")

> MaplePass is an independent study aid (not affiliated with IRCC).
> A small free sample is available without subscription: Mixed practice, the first
> practice part, the Matching game, the Last-10-Minutes deck, and one Study chapter.
> Everything else unlocks with a 1-day free trial. To test premium features without
> paying, use the StoreKit sandbox or approve the introductory offer.

## 5. Pre-submit checklist

- [ ] Set a real **support URL** and **marketing URL**.
- [ ] Add **App Privacy** answers (Data Not Collected) — matches `PrivacyInfo.xcprivacy`.
- [ ] **Age rating** questionnaire (this app → 4+).
- [ ] Provide **screenshots** (6.7" + 6.1" iPhone, and iPad if you keep iPad support).
      Capture: Home dashboard, a question with explanation, Practice-by-parts, the
      Matching game, a mock-exam result, and a Study chapter.
- [ ] Bump `MARKETING_VERSION` / build number per release (currently 1.0 / 1).
- [ ] **Archive** with a Distribution signing certificate (Team `PY5CLUSTQ7`) and upload.
- [ ] Confirm the subscription **product IDs** match between the app and App Store Connect.
- [ ] (Optional) Remove iPad from `TARGETED_DEVICE_FAMILY` if you only want iPhone.

---

## Tests

Ready-to-enable unit tests live in `DiscoverCanadaPrepTests/` (logic + content
integrity). Turn them on with a one-click **Unit Testing Bundle** target — see
`DiscoverCanadaPrepTests/README.md`. Content is also validated on every
`build_questions.py` run.

## Regenerating content / assets

- Questions:  `python3 tools/build_questions.py`  (validates + reports balance)
- Current facts (build-time refresh):  `python3 tools/update_current_facts.py`
- App icon:  `python3 tools/make_icon.py`
