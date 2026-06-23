# App Store screenshots — plan & caption copy

> **Already generated.** Eight captioned, upload-ready images are in this folder as
> `out-01.png … out-08.png` (1320×2868, 6.9"). Raw device captures are in `images/`.
> To regenerate after UI changes: **`bash marketing/capture.sh`** (boots the
> iPhone 16 Pro Max simulator, captures each screen via the DEBUG screenshot harness,
> then composites captions with `make_screenshots.py`). Edit captions in
> `make_screenshots.py`. The harness lives in `…/PreviewSupport/ScreenshotSupport.swift`
> and is DEBUG-only — it is never in the shipped app.



Screenshots are the #1 conversion lever on the App Store. ~60% of buyers decide
from the first 1–3 images without scrolling. So the first three must sell the
**outcome** (passing), not list features.

## Required sizes (2025)

You only need to upload **two** sizes; Apple scales them to the rest:

| Display | Pixels (portrait) | Devices |
|---|---|---|
| 6.9" | **1290 × 2796** | iPhone 15/16 Pro Max, 15/16 Plus |
| 6.5" | **1242 × 2688** | older Plus/Max (optional but nice) |

(If you keep iPad in the build, you also need 13" iPad: 2064 × 2752.)

Upload **6–8** images. Use the framing template in `frames.html` so each one has a
bold caption headline — captioned screenshots convert far better than raw ones.

## The 8 screens, in order (★ = the critical first three)

| # | Screen to capture | Caption headline (big) | Subtext (small) |
|---|---|---|---|
| 1 ★ | **Home** dashboard (readiness ring, streak, countdown) | **Pass on your first try** | Your readiness score, at a glance |
| 2 ★ | **Mock exam** mid-question with the timer running | **Real exam practice** | 20 questions · 15 to pass · timed |
| 3 ★ | A **question result** showing the green ✓ + "Good to know" note | **Every answer, explained** | Learn the why — in plain English |
| 4 | **Practice by parts** list with a mastery check + progress bar | **Small parts. Steady wins.** | Track mastery as you go |
| 5 | **Flashcards** (a card showing its answer + context) | **Flashcards that fight forgetting** | Spaced repetition built in |
| 6 | **Matching game** mid-play | **Make memorizing fun** | Capitals, dates & firsts |
| 7 | **Your current facts** (province personalized) | **Your province, kept current** | PM, premier, mayor — fully offline |
| 8 | A **Study chapter** summary screen | **The official guide, organized** | Skim, then dive into the source |

### Caption writing rules
- Lead with the benefit/outcome; keep headlines ≤ 4 words where possible.
- Same font, same position on every frame (the template handles this).
- Don't repeat the app name in captions — the name is already above.

## How to capture clean source screenshots

1. Run the app in the **iPhone 16 Pro Max** simulator (6.9").
2. Seed a *little* data so screens look alive (do a quick practice + save a couple
   flashcards) — empty states sell poorly.
3. `xcrun simctl io booted screenshot marketing/images/01.png` for each screen
   (or ⌘S in the Simulator). Name them `01.png … 08.png`.
4. Open `frames.html` in a browser to preview the captioned, framed result.
5. Export each frame at exactly 1290 × 2796 (see `frames.html` header for a
   one-line headless export command), then upload to App Store Connect.

## App preview video (optional, big conversion bump)
A 15–30s screen recording (Simulator ▸ ⌘R to record) walking: Home → start mock →
answer with explanation → pass + confetti → "Share". Captions optional. Even a
simple one lifts conversion noticeably.
