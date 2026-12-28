# UI design rules

Rules for every screen in Rally Court. Follow them when you add or change UI.

## Layout

- **One screen, no scrolling.** Menu pages (the Career hub, its tabs and Settings) must fit in a single landscape screen. Do not add vertical scrolling. If a page does not fit:
  1. tighten spacing, padding and copy;
  2. split it into tabs or sections;
  3. as a last resort, wrap the body in `FittedBox(fit: BoxFit.scaleDown)`.
- **Long lists go sideways.** When a list of cards cannot fit, show it as a horizontal rail of full-height cards (the Calendar is the model: the next milestone is the rail's first card and the locked ones follow; won milestones move to Completed). Do not pin a card beside the rail. Milestones unlock in order, so their cards show no weeks or dates, only the unlock requirements. Milestone cards grow richer with the act (`_Finish`): Act I plain bronze, II engraved, III adds filigree corners, IV a sheen and inner frame, V gem glow and sparkles, and the Super Grand Slam (16–22) gold trim. Above the rail, a connected track of hex badges I–V lights up the acts while their cards are in view and jump to them on tap. Size cards to fill the row at about 210 px each. Show lime arrow buttons at the edges only while more cards sit off screen, and turn the rail by whole cards so none is left cut off.
- **The Store is a rail of four.** Gear and the locker show exactly four full-height cards on screen, on the same rail as the Calendar. Above it, filter tabs group the tiers into classes with a count each: All gear, Basic (T0–T2), Advanced (T3–T4) and Premium (T5–T7). An empty class is dimmed. Kinds of gear and the locker icon sit in the header. A buy button keeps its price on one line. During an event each card's own button shows the lock; no notice sits above the rail.
- **The racket viewer is a display case.** A panel smaller than the screen (about 80% wide, 84% tall) over the dimmed store: a near-black room with one soft lamp, a silver hairline frame, small type and one slim pill of controls. No stripes or bright panels behind the product. Quick views (Full, Front, Side, Head, Throat, Grip) glide the racket there; the figures top left never touch the racket at 1.0× and leave in close views. Figures shown must be real effects from the match engine.
- **One brand mark.** The mark is QH: six blades spin into a ring round an H, and the lime blade strikes out as the tail of the Q (`_BrandMark`, with the name `_BrandLogo`, in `lib/brand.dart`; SVGs in `design/`). Use it wherever the app or its gear shows a brand. No gemstones on gear.
- **Gear keeps real proportions.** Rackets: frame about 7 mm across and 10 mm deep, 7 mm shaft, and a slim throat that flares to about 21 mm toward the head. Shaft and throat are one continuous rod with no step or seam, and the throat mark stays clear of the frame when the racket tilts. The viewer keeps all its figures on one card at the top left: the player's figures before and after, the name, then rows that all read name, bar, amount, change. It has a single control bar at the bottom right, on a solid dark track: the quick views as a segmented control with a silver segment that glides, then turning, zoom and reset.
- **The store sells only premium rackets.** Prices run from $750 to $3,650 in seven series, in two classes: Premium (tiers 1-4) and Ultra premium (5-7). Never add a budget racket; the tier 0 Yard is the club's loan and is not for sale. `_Make` in `racket_makes.dart` decides each racket. Every one for sale is bare carbon with vivid lacquer, cut metal, names on the frame and the full QH mark on throat and butt. Tier adds to that: metal pins on the frame (2), tinted strings (3), paint that shifts colour as it turns and a two-tone grip (4), gold and the mark on the strings (5), rose gold (6), the black and lime Solstice (7). Play sets build and pattern: Force thick with colour at the head, Line slim with long fine lines, Endure even arcs. Shape sets the head and the frame's cross-section.
- **Carbon shows its weave.** Unpainted carbon always uses `_carbon(tint)`, which adds the shared two by two twill cloth: every racket for sale, whole. Only the club's loan racket is aluminium, with no weave. Paint, metal and grip stay plain. Never fake carbon with a flat dark colour.
- **Settings use tabs.** Group settings by feature: a rail of tabs on the left (Language, Display, Sound, Controls, Save data) and one panel on the right with the open group. Both fill the screen to the bottom: the tabs share the rail height and the credits sit at the foot of the panel. The Save data tab and panel are tinted red. Do not stack every group on one page.
- **Target sizes.** Check every page at 740×360 (the smallest phone), 844×390 and 1280×800.
- **Safe area.** Keep `SafeArea` so content clears the notch. Do not add more side margin on top of it. Notched devices get 0 extra side padding; other devices get 12 px. At the bottom, menus keep only 40% of the home-indicator inset, so pages reach lower while buttons stay clear of the swipe.
- **Spacing.** Use small fixed gaps between cards (6–10 px) and keep a page's gaps consistent. Make a card bigger by giving it more flex, not more margin.
- **Show only what matters.** Remove information that does not help the next decision, such as years, weeks or captions that repeat a heading.

## Style

- **Panels.**
  - Background: navy gradient, `_panel` / `0xf2163050` to `0xf209172b`.
  - Border: thin, `0x554ea8df`.
  - Shape: the bevelled `_cut` shape, or rounded 7–12 px for small chips.
  - Every panel must stand out from the stadium background. Never leave a panel the same colour as what is behind it.
- **Colours.**

  | Colour | Use |
  |---|---|
  | `lime` | Primary actions, current or selected states, positive numbers |
  | `_aqua` | Section captions and icons |
  | `_muted` | Secondary text |
  | `_gold` | Titles, finals, cleared milestones |
  | Blue (`Colors.blueAccent`) | The player's side |
  | Red (`Colors.redAccent`) | The opponent's side |

- **Type.**
  - Headings: italic, w900 (`_heading`).
  - Captions: uppercase, letter-spaced, w800 (`_caption`).
  - Numbers in scores: tabular figures.
- **Buttons.** Use `_cta` for actions. A primary button is lime with navy text and an arrow on the same line as its label. Selected chips are lime and the others are dark navy with a border.
- **Depth.** Give primary elements a soft shadow or glow, such as the active tab, the main button and the serving cell. Keep it subtle.

## Match screen

- **English only.** The match screen and every dialog opened from it are always in English, whatever language the menus use (see `_English` and `_sameLanguage`).
  - Exception: the Quick Match setup is a menu shown over the court. It follows the menu language (`_English(on: false)`), so its text needs Vietnamese lexicon lines.
- **Keep the court visible.**
  - Overlays are small, compact and elegant.
  - Use dark navy panels at 75–80 % opacity, not clear glass or mirror effects.
  - Keep the top centre narrow so it does not cover the umpires.
- **Fit names.** Panels with player names, such as the scoreboard, size themselves to the text instead of cutting it off.

## Confirmations

- Use `_gameConfirm` (lib/game_dialog.dart) for any choice that spends money, costs progress or deletes data, never a plain `AlertDialog`. It shows the event's cup or an icon badge, figure tiles for what it costs and pays, what will be deleted and what will be kept, and a warning line.
- Lime accent for entering, red (`_danger`) for withdrawing or deleting, orange for a partial reset.
- Anything that cannot be undone (withdrawing, resetting, deleting) confirms with a press-and-hold button, not a tap.

## Trophies

- **One cup per event.** Every event has its own trophy from `Trophy.of(id, tier)` in `lib/trophy.dart`. The tier picks the family (shape, metal, plinth); the event id picks the variant.
- **Same cup everywhere.** Menus, the road map and the future victory animation all draw that trophy. Do not stand in an icon for an event's cup. The profile is a lathe outline, so a 3D scene can revolve it.

## Language

- **Lexicon.** Menus translate through the lexicon in `lib/strings.dart` (`English|Tiếng Việt`). Add a line for every new English string shown in a menu.
- **No double translation.** Translate a string once. Text that is already translated goes in a plain `Text`, not `_T`.
- **Short labels.** Keep labels short enough to fit in both languages at 740 px wide.

## Checking

Before you finish UI work:

- **Render screenshots** in both languages at the target sizes and look at them.
- **Run the checks:** `flutter analyze` and `flutter test`.
