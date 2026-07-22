# Handoff: Travel Life Book — full app UI (iOS + Android, Flutter)

## Overview
Complete screen-by-screen UI design for **Travel Life Book**, a two-mode travel app: plan a trip, then record and relive it. The emotional core is "the Book" — a full-bleed, chrome-hidden reading mode where a trip's diary and photos are bound into pages turned with a direct-manipulation drag gesture. Everything else is quiet infrastructure.

Every screen is provided in **both light (paper) and dark (ink) modes**, presented inside iPhone frames (402×874 pt canvas).

## About the Design Files
The files in this bundle are **design references created in HTML** — prototypes showing intended look and behavior, not production code. Your task is to **recreate these designs in Flutter** (single codebase, iOS + Android) using your project's established patterns. The HTML is only the spec; measurements, colors and copy in this README are authoritative.

## Fidelity
**High-fidelity.** Colors, typography, spacing, copy and interactions are final. Recreate pixel-perfectly, with two exceptions: (1) striped tiles labeled in monospace (e.g. "torii gates", "hero photo") are **photo placeholders** — real user photos render there; (2) the iOS status bar / keyboard / home indicator are OS chrome, not app UI.

## Design Language — one language, both platforms
Do **not** split into iOS-HIG and Material variants. Use platform-native behavior only where it costs nothing to ignore: back gesture, system text-scaling (all type must reflow, especially diary/book serif), safe-area insets. Buttons, lists, tabs, and the Book look identical on both platforms.

## Design Tokens

### Color — light mode
| Token | Value | Use |
|---|---|---|
| paper (bg) | `#FAF9F6` | all screen backgrounds |
| primary text | `#2B2A27` | body, titles, ink buttons |
| secondary/muted | `#8C8A83` | secondary text, muted UI, placeholders |
| hairline | `#B0AEA8` | 1px borders/separators only |
| surface | `#F1EFE9` | placeholder stripes, subtle panels |
| accent (umber) | `#7A6A52` | **ONLY**: active-tab underline + book covers/spine glyphs |

### Color — dark mode
| Token | Value |
|---|---|
| ink (bg) | `#171614` |
| primary text | `#EDEBE6` |
| secondary/muted | `#8C8A83` (unchanged) |
| hairline | `#3D3B35` |
| surface | `#211F1B` |
| accent (umber, lightened for contrast) | `#A08D6C` |

Rules: no semantic color system, no status pills, no gradients (except the page-turn shadow), max one accent. Sync state is **text before color**. Book pages stay paper (`#FAF9F6`) in both modes — only the surround goes ink-black. If umber fails contrast at body sizes, restrict it to large elements (buttons, underlines) — never body text.

### Typography — two roles
- **Serif (diary + book pages only):** Newsreader (Google Fonts), fallback Georgia. Weights 400 (+italic). Diary body 18/1.6; book body 17/1.65; book cover title 46 (prototype 46, static cover 46); diary previews 15/1.55.
- **Sans (all UI chrome):** platform system font (SF Pro / Roboto via Flutter default). Screen titles 24–28/700; row text 16–17; secondary 13–14; tab labels 13/600 active, 13/500 muted inactive.
- **Monospace (micro-labels):** system mono. Day-group headers, field labels, times: 10–12px, letter-spacing 0.1–0.14em, uppercase, muted.
- One scale; line-height 1.5–1.6 on reading text; respect OS text-scaling.

### Spacing & shape
- Screen horizontal padding: 24 (planning/lists), 28 (book pages), 32 (auth/onboarding).
- Row padding: 13–17 vertical; hairline separators 1px.
- Corners: square by default. Book button 3px radius; avatar circle; food-check circles. No drop shadows except the device-level page-turn shade.
- Safe areas: content clears status bar (~62pt) and home indicator (~34pt) everywhere.
- Hit targets ≥ 44pt on recording-mode screens.

## Navigation Model
- **Trip list is home.** No global tab bar. Monogram circle (top right) → Settings. "+ New trip" text button in header.
- **The trip list is a bookshelf** — a 2-column grid of book covers, each auto-colored, with city name and dates on the cover. Tapping a book opens the Book directly; trips still in planning — no book yet — open the Plan tab instead.
- **"Edit" under each book** opens the trip workspace (Plan · Diary · Photos) and trip details (name, destination, dates).
- **Inside the trip workspace:** bottom bar with three labeled text tabs — Plan · Diary · Photos — active tab gets a 20×2 umber underline; plus an ink **"Done"** text button (14/600) on the right that returns to the trips shelf. The Book is reached only from the shelf, never from the workspace bar.
- **Plan tab** contains text segments: Itinerary · Places · Food (active = 2px umber underline, 600 weight).
- **The Book** opens full-bleed and hides all chrome.

## Screens

### 01 Sign in
Centered: umber book-spine glyph (34×46, radius 2/5, inset darker left edge), serif wordmark 30, tagline 15 muted. Bottom stack (32 side padding): "Continue with Apple" (ink bg, paper text, 16/600, 15 vertical padding, square), "Continue with Google" (1px hairline border), "Use email instead" (14, muted). Terms line 11 muted. Primary buttons are **ink, never umber**.

### 02–03 Onboarding (2 screens, skippable)
Mono step marker ("1 OF 2"), serif headline 32/1.25 ("Plan it in plain lists." / "Then turn the pages."), muted body 15/1.6. Screen 1: mini itinerary list mock (surface panel, hairline rows, mono times). Screen 2: stacked-page book mock with umber cover. Bottom: ink button (Next/Start) + muted Skip.

### 04 Trip list (home)
Header: "Trips" 28/700 + "+ New trip" (15/500 muted) + 30px monogram circle. **A shelf, not a list**: 2-column grid (24 side padding, gap 26×18) of physical-feeling books, aspect ratio 3:4.1, radius 2/6/6/2. Each book: diagonal cloth-sheen gradient at 128° (base color ±12% lightness: lighter top-left → base → darker bottom-right), spine groove (2px rgba(0,0,0,.24) at x=9) + spine highlight (1px rgba(250,249,246,.16) at x=11), blind-stamped hairline frame (1px rgba(250,249,246,.4), inset 12 / 18 on spine side), lift shadow (0 16px 26px -14px rgba(23,22,20,.5)) + top-edge highlight (inset 0 1px 0 rgba(250,249,246,.2)), deckled page edge on the right (3px striped sliver, #F5F1E8/#CFC9BB), and a dark ribbon bookmark (9×30, notched tail, rgba(0,0,0,.34→.5)) at bottom right. On each cover: city name serif 26 in #F7F2E7 with 1px dark text-shadow, 26×1 hairline rule, dates 8px letter-spacing .24em. **Cover color is auto-generated by the system** — deterministic from trip id, from a fixed muted palette (umber #7A6A52, moss #5A6357, slate #566270, clay #7C5A50; extend by hue-rotating in oklch at same lightness/chroma). Distinct per trip; never user-picked. Below each book: status 12 muted left ("Book ready", "Planning · 9 items") + "Edit" 13/500 muted right (≥44pt hit target). Book tap → the Book (Plan if none yet); Edit → trip workspace + details. Sample data: Kyoto Apr 6–11 2026; Seoul Nov 12–18 2026 (planning, no cover); Lisbon Oct 3–9 2025; Hanoi Mar 2–8 2025.

### 05 Trip list, empty
Same header (no "+ New trip"). Centered stacked-pages glyph, "No trips yet" 17/600, "Plan your first trip, and this shelf starts to fill." 14 muted, ink "New trip" button.

### 06 New trip
Plain sheet: Cancel (muted) / "New trip" 17/600 / Create (600). Three fields as hairline-underlined text lines (not boxes): mono uppercase label 10 + value 18. Dates placeholder "Add dates" muted. Keyboard up; blinking 2px ink caret.

### 07 Itinerary (Plan tab)
Trip header: "‹ Trips" 13 muted, trip name 24/700, "Apr 6 – 11, 2026 · 6 days" 13 muted. Segments row. Day groups: mono header "DAY 1 · MON, APR 6" (10/600, muted). Items one line each: mono time 12 muted (40pt column) + text 16, hairline separators. "+ Add" row 15 muted at each day end. Bottom tab bar (Plan active). Planning screens are used seated — density is fine; no thumb-zone constraint.

### 08 Itinerary, adding item
**"+ Add" is a single tap straight into an inline text row** — never a modal. New row shows "—" in the time column, active text with caret, ink underline on that row, keyboard up. Return commits.

### 09 Places
Same chrome, Places segment active. Rows: name 16 left, area 13 muted right ("Kinkaku-ji — north Kyoto", etc). "+ Add place" muted row.

### 10 Food wishlist
Rows with leading 18px circle (1.5px hairline border). Done items: circle filled ink, text struck-through and muted. No color, no pills. "+ Add" row.

### 11 Diary (tab)
Entry rows: title 15/600 ("Day 2 · Fushimi Inari") + date 12 muted right; 2-line **serif** preview 15/1.55 muted; "3 photos" 12 muted. "+ Write about a day" muted row.

### 12 Diary writing
Header: "‹ Diary" + sync label right (see Sync), title 20/700, date 13 muted. Body: **full-width serif 18/1.6, no visible border, no Save button — autosave only.** Generous margins, calm; recording happens post-trip, seated.

### 13 First entry, empty
Serif italic muted placeholder: "Write what you want to remember…". Footer note (12 muted): "Everything saves as you type. No Save button. This page becomes a page of the book."

### 14 Photos
Header + count ("32 photos"). "Add photos" = 1px ink-border button, 15/600 — **opens the system photo picker; no custom picker UI.** Grid: 3 columns, square thumbnails, 2px gutters.

### 15 Settings
From monogram on Trips. Plain hairline rows, no icons: Account (email), Backup & sync ("Everything saved"), Text size (System), Appearance (System), About (v1.0), Sign out (muted ink — no red; confirm dialog does that work).

### 16 The Book — cover
Full-bleed umber `#7A6A52` cloth with inset dark spine shadow (inset 7px 0 14px rgba(0,0,0,.24)); blind-stamped hairline frame inset 18 (1px rgba(250,249,246,.35)); hero photo plate 180×130; serif "Kyoto" 46 in `#F5F1E8`; "APRIL 6 – 11, 2026" 11, letter-spacing .3em; "TRAVEL LIFE BOOK" mono 9 near foot.

### 17 The Book — page
Paper page with inset spine shadow (inset 6px 0 12px rgba(43,42,39,.08)). Running head: mono 10 "DAY 2 · APRIL 7" left, "KYOTO" right (64 top padding). Photo block ~300 high, 28 side margins. Serif body 17/1.65 `#2B2A27`. Centered mono page number at foot.

### 18 The Book — page-turn (THE interaction; see prototype)
- Direct-manipulation drag: the page tracks the finger **1:1**, rotating around the left spine (rotateY 0→−180°, transform origin left-center, perspective ~2600). Not a swipe-triggered auto-animation.
- Forward: drag from right region. Back: drag from left ~28% of the width (page returns from −180°→0).
- Release past ~35% progress completes the turn (~320ms, cubic-bezier(.25,.8,.3,1)); otherwise the page settles back.
- Moving shade on the turning page: left-pointing dark gradient, opacity = sin(progress·π)·0.32. Page backs are blank paper (`#EFECE4→#F6F3EC`).
- All system chrome recedes/hides. Tap once → quiet "‹ Kyoto" close affordance, fades after ~2s.
- **This is the only motion in the entire app.** First-open hint: "drag the page from its right edge →" mono 11.

## Sync Indicator (Firestore offline queue)
One small text label near the diary/trip header. Three states:
1. **Synced** — show *nothing*. Silence is success.
2. **Saving…** — while a write is in flight. Plain muted text, no spinner, no badge.
3. **Still saving — changes are safe on this device** — only after a write pending unusually long (~30s).

No other sync UI anywhere.

## State Management (suggested)
- Trips list (id, name, destination, dateRange, coverPhoto?, status derived).
- Per trip: itinerary items (day, time?, text, order), places (name, area), food items (text, done), diary entries (day, text, photos, updatedAt), photos.
- Sync status per pending write → the three-state label above.
- Book reader: pageIndex, dragProgress (0–1), direction, animating flag.
- Autosave diary on debounce; Firestore queues offline writes automatically.

## Explicitly avoid
Card-grid dashboards; colored status pills; icon-only nav without labels; >1 accent; gradients; rounded-everything + drop shadows; hero banner on trip list; any motion except the page-turn drag; half-iOS/half-Material styling; auto page-turn animations that don't track the finger.

## Assets
- Newsreader font: https://fonts.google.com/specimen/Newsreader (400/500/600 + italics).
- No icons or images shipped — striped tiles are placeholders for user photos.

## Files
- `Travel Life Book.dc.html` — full spec: every screen, light + dark, annotations, and the **working page-turn prototype** (open in a browser; drag the third Book frame's page edge).
- `ios-frame.jsx` — iPhone presentation frame only; not part of the app UI.
