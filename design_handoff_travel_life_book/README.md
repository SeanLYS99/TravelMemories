# Handoff: Travel Life Book — full app UI (iOS + Android, Flutter)

## Overview
Complete screen-by-screen UI design for **Travel Life Book**. The concept: every trip IS a book. There is **no edit workspace and no forms** — the user lives inside the book itself, which is **always editable in place**: tap any text to change it, swipe (or drag a page edge) to turn pages. Plan pages come first, then one diary page + hand-arranged photo pages per trip day.

Chrome screens (shelf, auth, settings, sheets) are provided in **light (paper) and dark (ink)** modes. Book pages are paper (`#FAF9F6`) in **both** modes — only the surround and system chrome change. All frames: iPhone 402×874 pt.

## About the Design Files
The files here are **design references built in HTML** — prototypes showing intended look and behavior, not production code. Recreate them in Flutter (single codebase, iOS + Android). The HTML is the spec; measurements, colors, and copy in this README are authoritative.

## Fidelity
**High-fidelity.** Recreate pixel-perfectly, with two exceptions: (1) striped tiles with monospace labels ("torii gates", "hero photo") are **placeholders for real user photos**; (2) status bar / keyboard / home indicator are OS chrome.

## Design Language — one language, both platforms
No iOS-HIG vs Material split. Platform-native only where free: back gesture, system text scaling (all type reflows, especially the serif), safe-area insets.

## Design Tokens

### Color — light mode
| Token | Value | Use |
|---|---|---|
| paper (bg) | `#FAF9F6` | screens + all book pages |
| primary text | `#2B2A27` | body, titles, ink buttons |
| secondary/muted | `#8C8A83` | secondary text, placeholders |
| hairline | `#B0AEA8` | 1px borders/separators |
| surface | `#F1EFE9` | placeholder stripes, panels |
| accent (umber) | `#7A6A52` | **ONLY** book covers + small editing highlights (e.g. time underline) |

### Color — dark mode (chrome screens only)
ink bg `#171614` · text `#EDEBE6` · muted `#8C8A83` · hairline `#3D3B35` · surface `#211F1B` · umber lightened `#A08D6C`. Book pages stay paper in dark mode.

Rules: no semantic colors, no status pills, no gradients except book-cloth sheen and the page-turn shade. Sync state is **text, not color**.

### Cover colors — auto-generated
Deterministic from trip id, from a fixed muted palette: umber `#7A6A52`, moss `#5A6357`, slate `#566270`, clay `#7C5A50`; extend by hue-rotating in oklch at the same lightness/chroma. Distinct per trip; never user-picked. Cover cloth renders as a 128° gradient (base ±12% lightness: `#8E7D61 → #7A6A52 → #61533D` for umber).

### Typography
- **Serif (all book content):** Newsreader (Google Fonts), fallback Georgia, 400 + italic. Diary body 17/1.65; plan items 15/1.5; cover title 44–46; shelf cover title 26.
- **Sans (chrome):** system font. Shelf title 28/700; row text 16–17; secondary 13–14.
- **Mono (micro-labels):** running heads / day headers / times / page numbers, 9–12px, letter-spacing .10–.14em, uppercase, muted.
- Respect OS text scaling everywhere.

### Spacing & shape
Book pages: 28pt side margins, running head at top (~56pt clear of status bar + 16pt), centered mono page number at foot (42pt above bottom). Chrome: 24pt side padding. Corners square; hit targets ≥44pt; safe areas respected.

## Navigation Model
- **Shelf (trip list) is home.** No global tab bar. Monogram (top right) → Settings.
- **"+ New trip"** opens a **blank book at its cover** — name and dates are typed straight onto the cloth. **Save** (floating header, right) returns to the shelf. Everything else autosaves silently.
- **Tapping a book** opens it at the cover, already editable. **Long-pressing a book** opens the delete sheet.
- **Inside the book:** horizontal drag from a page edge (or swipe) turns pages; tapping text edits it. A **quiet floating header** — "‹ Trips" left, sync label right (Save on a brand-new book) — fades after a moment of stillness, returns on any touch.
- **Page order:** cover → itinerary (roman numerals: i, ii…) → places & food → then per trip day: diary page + photo page(s) (arabic numerals, continuous) → end page.
- **No motion anywhere except the page-turn.**

## Screens

### 01 Sign in
Centered: umber book-spine glyph (34×46), serif wordmark 30, tagline 15 muted. Bottom stack: "Continue with Apple" (ink bg, paper text, 16/600), "Continue with Google" (hairline border), "Use email instead" (muted). Primary buttons are **ink, never umber**.

### 02–03 Onboarding (2 screens, skippable)
Mono step marker, serif headline 32/1.25 ("Plan it in plain lists." / "Then turn the pages."), muted body. Screen 1: mini itinerary mock. Screen 2: stacked-book mock. Ink Next/Start + muted Skip.

### 04 Shelf (home)
Header: "Trips" 28/700 + "+ New trip" 15/500 muted + 30px monogram circle. **2-column grid of physical books** (gap 26×18, aspect 3:4.1, radius 2/6/6/2): cloth-sheen gradient at 128°, spine groove (2px rgba(0,0,0,.24) at x=9) + highlight (1px rgba(250,249,246,.16) at x=11), blind-stamped hairline frame (1px rgba(250,249,246,.4), inset 12/18 spine side), lift shadow (0 16px 26px −14px rgba(23,22,20,.5)), deckled page edge (3px striped sliver right), ribbon bookmark (9×30 notched, bottom right). Cover: city serif 26 `#F7F2E7` + 1px dark text-shadow, 26×1 rule, dates 8px ls .24em. Below: status 12 muted ("Book ready", "Planning · 9 items"). Tap → open book at cover. Long-press → delete sheet.

### 05 Shelf, empty
Stacked-pages glyph, "No trips yet" 17/600, "Plan your first trip, and this shelf starts to fill." muted, ink "New trip" button.

### 06 New trip = editable cover
Full-bleed cover cloth (auto color), spine groove left, blind-stamped frame. Floating header: "‹ Trips" (rgba(250,249,246,.8)) / **"Save"** 15/600 `#FAF9F6`. Center, editable in place: trip name serif 44 `#F7F2E7` with caret + cream hairline underline; "ADD DATES" 11 ls .28em placeholder (tap → system date-range picker); destination small caps 10 ls .22em. Bottom hint mono 11: "swipe left to plan the trip →". Save returns to shelf; the book keeps whatever was entered.

### 06b Delete trip (long-press on shelf)
Bottom sheet over dimmed shelf (light rgba(43,42,39,.32) / dark rgba(0,0,0,.45); sheet paper / `#211F1B`, hairline top, 36×4 grabber): mini book cover 44×58 (trip's cloth color, serif initial), "Delete "Kyoto"?" 18/600, body 14/1.6 muted: "This deletes the trip and its book — the plan, every diary page, and all photos — from all your devices. There is no undo." Actions: "Delete trip and book" (ink bg 16/600) + "Keep it" (hairline border 15/500). **No destructive red.**

### 07 Itinerary pages (book, roman numerals)
Running head mono 10 ls .14em: "THE PLAN · ITINERARY" / "KYOTO". Day groups (gap 16): mono 9/600 day header with hairline underline, then one item per line (gap 8): mono time 10 muted in fixed 34pt column + serif 15/1.5 item; untimed items flush left. Muted "+ Add" 13/500 ends each day. **Tap any line → inline edit** (caret, keyboard, Return commits). Swipe row left = delete; press-and-hold = drag-reorder within the day. Day groups generate from the cover's date range. Long content flows to more roman-numbered pages — **a page never scrolls**. Floating header shows "Saving…" while writes are in flight.

### 07b Time picker (sheet over the page)
Tap a time (or empty slot) → bottom sheet over dimmed page: header "Clear time" 14 muted / "Time" 15/600 / "Set" 15/600; two wheels (24h hours + minutes in 5-min steps), mono digits, selected row 28px ink in a 44px hairline band, neighbors 22px/60% and 20px/35%. Tapped time gets a 2px umber underline while open. Flutter: custom ListWheelScrollView, not stock Cupertino chrome.

### 08 Places & Food page
Same page chrome, head "THE PLAN · PLACES & FOOD". Groups "PLACES" (serif lines + "+ Add place") and "TO EAT" (16px hairline check circles; done = filled ink circle + struck muted text; "+ Add"). Same inline editing rules.

### 09 Diary pages (one per trip day)
Running head "DAY 2 · APRIL 7" / "KYOTO". Body: serif 17/1.65 `#2B2A27`, full width, no borders, no Save button — **autosaves as you type**; sync label in floating header. Empty day: italic serif prompt "Write what you want to remember…" + 12px muted "Saves as you type — this page is already part of the book." Page numbers arabic, continuous.

### 10 Photo pages (after each day's diary page)
**Arranged entirely by hand.** Canvas = page inside margins. Each photo: free position, size, and rotation (drag to move, pinch to resize, two-finger twist to tilt); persist as the page's layout — **no auto-layout**. Selected photo: 1.5px ink border, 4 corner handles (9px paper squares, 1.5px ink border), lift shadow 0 12px 26px rgba(43,42,39,.3). "+" button (46px circle, 1px ink border, bottom right) opens the **system picker**; new photos drop near it. Hint mono 10 bottom-left: "drag to move · pinch to resize · twist to tilt". Full page → "+" starts the day's next photo page. Empty: centered 54px "+" circle, "No photos on this page yet." 15/600, "Tap + and arrange them any way you like." 13 muted.

### 11 Settings
From monogram on shelf. Plain hairline rows, no icons: Account, Backup & sync ("Everything saved"), Text size, Appearance, About, Sign out (muted ink; confirm dialog does the destructive work).

### 12 The Book — cover (existing trip)
Same as §06 without carets: cloth, blind-stamped frame inset 18, hero photo plate 180×130, serif title 46 `#F5F1E8`, dates 11 ls .3em, "TRAVEL LIFE BOOK" mono 9 at foot. Tap title/dates to edit them in place.

### 13 Page-turn (THE interaction — working prototype in the HTML, drag it)
- Direct manipulation: the page tracks the finger **1:1**, rotating around the left spine (rotateY 0→−180°, origin left-center, perspective ~2600). Not a swipe-triggered animation.
- Forward: drag from the right region. Back: drag from the left ~28% (−180°→0).
- Release past ~35% progress completes (~320ms, cubic-bezier(.25,.8,.3,1)); otherwise settles back.
- Moving shade on the turning page: dark left-pointing gradient, opacity = sin(progress·π)·0.32. Page backs: blank paper `#EFECE4→#F6F3EC`.
- Gesture disambiguation: taps land on text (edit); horizontal drags from the page edge turn; vertical drags inside a photo page move the selected photo.
- **The only motion in the app.** First-open hint mono 11: "drag the page from its right edge →".

## Sync Indicator
Text label in the floating header, three states: **synced** = show nothing; **"Saving…"** while a write is in flight; **"Still saving — changes are safe on this device"** only after ~30s pending. No spinners, badges, or colors. (Firestore offline queue handles persistence.)

## State Management (suggested)
- Trip: id, name, destination, dateRange, coverColor (derived from id), createdAt.
- Plan: itinerary items (day, time?, text, order), places (name), food (text, done).
- Diary: one entry per day (text, updatedAt).
- Photo pages: per day, ordered pages; each photo placement = {photoId, x, y, scale, rotation} normalized to page coordinates.
- Book pagination derived: cover → plan (roman) → per-day diary + photo pages (arabic) → end.
- Reader/editor state: pageIndex, dragProgress 0–1, direction, animating; debounced autosave; sync status per pending write.

## Explicitly avoid
Edit workspaces, tab bars, or any second UI outside the book; modal forms (all editing is inline); auto photo layouts; card-grid dashboards; colored status pills; >1 accent; drop shadows outside the book/sheets; motion other than the page-turn; half-iOS/half-Material styling.

## Assets
- Newsreader: https://fonts.google.com/specimen/Newsreader (400/500/600 + italics).
- No shipped imagery — striped tiles are user-photo placeholders.

## Files
- `Travel Life Book.dc.html` — full spec: every screen, annotations, and the **working page-turn prototype** (open in a browser; drag the page edge in the last Book frame).
- `ios-frame.jsx` — iPhone presentation frame only; not app UI.
