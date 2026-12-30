# UI design rules

Rules for every screen in Rally Court. Follow them when you add or change UI.

## Layout

- **A card is the thing it stands for.** Before drawing a card or panel, ask what real object from the sport or from games carries that meaning, and give the card its outline, material and parts: tasks on a coach's clipboard, mini games in an arcade machine, ads on a courtside screen (`lib/gift_cards.dart`), each online room its own emblem card. One shared frame in several colours is not a design. This is the standard for every new or redrawn card, from the first version:
  - The outline alone tells what it is, with the text covered.
  - Its parts do a job: the heading is on the clip or the lit sign, the main button on the control desk, the picture inside the screen. No part is only decoration.
  - Few parts, drawn cleanly: a light edge, a material gradient, one soft shadow. No lines behind text, nothing overlapping words, buttons or pictures.
  - Cards side by side differ in outline but share the light, the edge weight, the spacing and the `_sport` type.
  - A new look keeps the content, amounts and behaviour unless a change is asked for.
  - Look at it rendered on a small phone, a large phone and a tablet, in Vietnamese and English, before calling it done.
- **One screen, no scrolling.** Menu pages (the Career hub, its tabs and Settings) must fit in a single landscape screen. Do not add vertical scrolling. If a page does not fit:
  1. tighten spacing, padding and copy;
  2. split it into tabs or sections;
  3. as a last resort, wrap the body in `FittedBox(fit: BoxFit.scaleDown)`.
- **Long lists go sideways.** When a list of cards cannot fit, show it as a horizontal rail of full-height cards (the Calendar is the model: the next milestone is the rail's first card and the locked ones follow; won milestones move to Completed). Do not pin a card beside the rail. Milestones unlock in order, so their cards show no weeks or dates, only the unlock requirements. Milestone cards grow richer with the act (`_Finish`): Act I plain bronze, II engraved, III adds filigree corners, IV a sheen and inner frame, V gem glow and sparkles, and the Super Grand Slam (16–22) gold trim. Above the rail, a connected track of hex badges I–V lights up the acts while their cards are in view and jump to them on tap. Size cards to fill the row at about 210 px each. Show lime arrow buttons at the edges only while more cards sit off screen, and turn the rail by whole cards so none is left cut off.
- **The Store is a rail of four.** Gear shows exactly four full-height cards on screen, on the same rail as the Calendar. Above it, one row of filters (`_filters`): rarity tabs with a count each on the left, in the colours of the rarity badges (All gear, Basic for the three plain rarities, then Rare to Immortal), except accessories, which have one design per kind and so are grouped by use (`_GearUse`: On the body, Bags, Courtside), each tab with its own icon and colour; on the right the racket's style, Affordable and the order. A chosen tab is a lit slanted plate, an empty rarity is dimmed, and an empty shelf offers Clear filters. The kinds of gear sit in the header. Owned gear is also in the player's profile, to change clothes; in the Store its cards say Equip or Equipped. A buy button keeps its price on one line. Gear can be bought and changed at any time, also during an event. The Buy button is always shown, always filled with the colours of its class (`_classButton`) and can always be pressed, also when money is short. Pressing it opens the purchase dialog (`_PurchaseDialog`): the item in its case on the left; on the right, in the game's heavy slanted type (`_sport`), the name, each gain as a bar of slanted blocks (`_GainBar`: white for the worn item, lime for what is added), the price on a raised 3D block (`_PriceBlock`) and the money left or missing. Apart from that block the colours are flat: no dials, gradient text or pinstripes. No tables, no rows of boxes, no warning stripes. When money is short it says how much is missing and has one closing button. The rarity is a slanted lacquered plate (`_RarityBadge`) growing from the left edge of the case, one colour per rarity: Rare blue, Epic purple, Elite orange, Legendary gold, Mythic crimson, Immortal black edged in white gold; higher ranks have more blades, and the top three glow. No notice sits above the rail.
- **The racket viewer is a display case.** A panel smaller than the screen (about 80% wide, 84% tall) over the dimmed store: a near-black room with one soft lamp, small type and one slim bar of controls. No stripes or bright panels behind the product. Its frame (`lib/case_frame.dart`) wears the metal of the racket's class: a thin edge, a heavy brace with blades at the two cut corners, and a stepped edge that carries the close button, a slanted plate in the class's button colours with a heavy leaning cross. Quick views (Full, Front, Side, Head, Throat, Grip) glide the racket there; the figures top left never touch the racket at 1.0× and leave in close views. Figures shown must be real effects from the match engine.
- **The button that buys asks to be pressed.** In the viewers and the purchase dialog it is a `_PrimeButton` (`lib/prime_button.dart`): a leaning bar of the class's metal that stands out on a thick side, its words inside a fine cut line, a dark end plate with two arrows. Every few seconds light runs over it and on through the arrows; under the finger it goes down, with a light tap of the phone. One to a screen, never on the cards of the rail and never where it does not lead on (short of money the button is a plain `_classButton`). It keeps still when the system asks for less motion.
- **One main colour, chosen by the player.** The last row of the plate in every viewer (`_DyeRow`, handed its item by `_Dyer`) is a run of slanted blocks: the item's own colours first, then the main colours of `dyes` (`lib/dye.dart`). The player picks only that one; `Dye` works out all others from the design, keeping light light, dark dark and the hues as far apart as they were. White and black designs take a tint of it, and no green ever stands beside a red or a pink. An item's own colours come at its price; any other main colour costs 8% of that price more (`Season.dyeShare`), shown in lime beside the colour's name and counted in the price above. Trying a colour on is always free and lasts as long as the viewer; it is paid for with the item, or later through a Change colour button and the purchase dialog. A colour once paid for stays the player's, so going back to it, or to the item's own, is free. The colour is kept for each item (`Season.chooseDye`) and shown on cards, in the purchase dialog, on the player and in matches. So never paint gear with a fixed colour: pass every colour through `Finish.dyed`. Only the QH mark, the flag, stones and the metal of a class keep their own. White is not offered: the mark would vanish on it.
- **One brand mark.** The mark is QH: six blades spin into a ring round an H, and the lime blade strikes out as the tail of the Q (`_BrandMark`, with the name `_BrandLogo`, in `lib/brand.dart`; SVGs in `design/`). Use it wherever the app or its gear shows a brand. The tail of the Q reaches 1.31 times as far as the blades: size every plate or ring round the mark by the tail, so nothing touches it. No gemstones on gear, with one exception: Eclipse has three tiny diamonds (little over 1 mm) sunk into the collar at the throat, level with the metal, on both faces. Never larger, never proud of the surface, never more. The H of its mark on throat and butt is cut diamond, small leaning facets of hard white beside deep ice blue that glitter softly: the mark keeps its own colours, so never set it in a coloured stone. On the strings it stays plain white.
- **Gear keeps real proportions.** Rackets: frame about 7 mm across and 10 mm deep, 7 mm shaft, and a slim throat that flares to about 21 mm toward the head. Shaft and throat are one solid, continuous rod with no step or seam (never an open, split throat: that is a tennis racket), and the throat mark stays clear of the frame when the racket tilts. The viewer keeps all its figures on one airy plate at the top left, in the style of the purchase dialog: rarity badge and price, the name, Power and Accuracy as `_GainBar`s, then one quiet line with what they do in a match. No figure appears twice. At 1.0× the racket stands whole in the room right of the plate (`_RacketStage.beside`) and nothing covers it. Right under the plate a leaning button in the class's colours buys the racket (through the purchase dialog, over the viewer) or equips one already owned; there is none while it is in use, and it leaves with the plate in close views. The viewer has a single control bar at the bottom right, on a solid dark track cut like the frame and edged in its metal: the quick views in heavy italic, each as wide as its word, with a slanted plate in the class's button colours that glides to the one on show; then turning, zoom and reset, parted by slanted blades.
- **The store sells only premium rackets.** Prices run from $750 to $7,750 in seven series, each racket at least $350 dearer than the one before it, in two classes: Premium (tiers 1-4) and Ultra premium (5-7). Above them stands one single racket, Eclipse Noir (tier 8, Immortal, $12,000): never add a second one, and never let an event require it. Never add a budget racket; the tier 0 Yard is given to every player at the start. It stands first on the shelf like the Yard kit and shoes, with Equipped or Equip and never a price. Every one for sale has names on the frame and the full QH mark on throat and butt.
- **Money has its thousands parted.** Write every amount with `usd()` or `parted()`: $1,234, never $1234.
- **Every racket is recognisable from afar.** Each series tells one story in material, build, strings, metal and grip, never just another tint of the same racket. `_Look` in `racket_makes.dart` holds it.
  - Mica: white jade, pearl and deep green.
  - Kite: two faces, navy and orange, front against back or left against right.
  - Gale: a blade, with sloped frame, polished ridge and dark strings.
  - Fjord: melting ice, one long fade from deep blue to white.
  - Comet: lava, forged carbon with gold in the cracks.
  - Vesper: night sky with stars and rose gold.
  - Solstice: the high sun, a mirror finish with a ring of lime light inside the frame, round the strings.
  - Eclipse: a total eclipse, matte black that gives no light back, with one line of fire on the outer edge that runs from the grip up the shaft and burns from ember to white at the tip. Told from Solstice by where the light is: outside, never inside, and never lime.
  - Within a series Force is dark and thick, Line light and slim with hairlines, Endure two-toned.
  - Take principles from real makers, never their designs. Base, trim and shape in `catalog.py` must match `_Make._range`.
- **Kits and shoes climb in even steps too.** Kits run from $250 to $3,850, each $180 dearer than the one before it; shoes from $360 to $4,760 in steps of $220. A series ends with its Endure, the best of the three. Eclipse Noir stands apart above them: kit $6,000, shoes $7,400.
- **The grip matches the class.** Each series has its own handle (`_Wrap`), with more work in it as the price rises. Never tell grips apart by colour alone.
  - Mica: smooth tape in wide turns.
  - Kite: two tapes side by side.
  - Gale: punched tape with a raised rib.
  - Fjord: moulded cut diamonds that fade.
  - Comet: leather, saddle stitched.
  - Vesper: silk crossed as on a sword hilt over a starry base, with rose gold studs.
  - Solstice: ray skin bound in gold wire with gold collars.
  - Eclipse: cut black stones with fire in the seams between them, and a ring of jade tiles inlaid round the mark on the butt.
- **Kits are printed, never tinted.** A kit is a drawing on one sheet (`KitSheet` in `model.dart`, painted by `_KitPainter` in `kit_print.dart`) laid over shirt, sleeves and shorts, so lines stay sharp up close and on court. Its base and trim are those of the racket of the same series and variant (`_Make._range`); `_KitLook.range` holds the rest of its colours.
  - **The flag is always on the chest**, over the heart (right on screen), on every shirt anyone wears: the player, rivals, partners, the national shirt. Nothing may cover it. The QH mark sits across from it (left on screen), level, as far from the middle and clearly smaller, both high on the chest, the player's name across the back with the nation's smaller below it, as in tournaments (the nation alone for a guest or a partner without a name). The back is set in Kanit Black Italic (bundled, OFL, has every Vietnamese accent), with the QH mark on the small of the back, just above the shorts, on every shirt, one place and one size. Flags are cut from the system's emoji (`_FlagArt`). A left-hander is drawn as in a mirror, but flag and letters still read.
  - Each series tells its racket's story: Mica marble veins, Kite two faces, Gale blade cuts, Fjord facets of ice, Comet gold in cracks, Vesper a constellation, Solstice one razor line of light round the body with its glow below it, never a sun, disc or rays. Eclipse Noir (tier 8, Immortal, $6,000) goes with its racket and is just as single: black cloth that gives no light back, a line of fire from the hem of the shorts up both sides to the collar, ember to white, its glow falling outward only on black cut stone; a fine ring of jade tiles round the collar, three tiny diamonds at the throat, the mark in amber with a white H. The shape in the name is the cut: Raglan sleeves, a Chevron on the chest, side Panels, a Fade from the hem.
  - Sleeves are sewn to the shirt: they start at its armhole and never push through it, the collar lies outside the neck, the hem hangs over the shorts, and the legs of the shorts close in a seam down to the crotch (`_Fit`, `_join`, `Body.lifts`). No teeth or holes where two pieces of cloth meet, in any pose.
  - Nothing runs through the name or the mark on the back: patterns fade away round them (`_spare`), lines and chevrons pass above the mark. Metal thread from tier 3; the mark on the back is in metal from 6, except on light cloth. It answers the light only close up (`shine`), never on court.
  - The national shirt takes the two leading colours of its flag. A rival wears gold, or crimson when the player's own kit is a warm one.
  - Kits share the racket's card, purchase dialog and viewer (`_ViewerCase`), with their own quick views. On a card the shirt hangs alone below the badge; the dialog shows the shorts too.
- **Shoes are built, then printed.** One real badminton shoe (`ShoeLast` in `shoe.dart`: sole with toe spring, foam wall, upper, padded ankle, tongue, tied laces) is worked out once for each shape and only turned and moved after that. `_ShoePainter` (`shoe_print.dart`) prints it on a `ShoeSheet` of its own, or on the free corner of the kit's sheet when worn, so a player is still drawn in one go.
  - Base and trim are those of the racket of the same series and variant, and the upper tells the same story as the kit. Solstice wears its razor line of light from toe to heel; Eclipse Noir (tier 8, Immortal, $7,400) is black cut stone with one line of fire, ember at the toe and white at the heel, a jade lining, a jade inlay and tiny diamonds on the heel.
  - **It must read as a badminton shoe, never as a fashion sneaker.** Heel high and foam thin under the ball, an arch that clears the floor with a plate in it, a wide forefoot on a narrow waist, rubber that wraps up over a rounded toe, laces that run far forward, a shell round the heel. No flat slab of a sole, no lip standing out round the shoe, no long flat toe. Panels have straight edges and sharp corners: a brace from arch to laces, a toe guard, webbing loops to the eyelets.
  - The shape in the name shows in the form as well as the print: Dash is low with three leaning blades, Pivot has a higher ankle, an outrigger and an open cage, Glide a sweeping blade, Flex scales that slide over each other. Solstice and Eclipse wear the same parts tone on tone so that their line of light still leads.
  - Metal thread from tier 3, a carbon plate in the arch from tier 4. The QH mark is on both sides of the heel, the tongue and the sole, always readable on either foot and for left-handers, and no stripe touches it.
  - **Laces or dials, the player's choice.** Every pair can close with laces or with two dials, a strap over the instep and a steel cable. The choice is free, made with the pair's own dial, small and without a box, in the corner of a card (lit while on, dimmed while laced) or in the viewer under the plate, and kept for each pair (`Season.chooseDials`). Cards, the purchase dialog and matches show it. Dials sit on the outside of each foot; the cable runs tight and thin from guide to guide. The QH mark is on the strap and the caps, never the mark of a real maker.
  - The sock follows the calf, its cuff lies over the skin, and the shoe lies over the sock. Players without shoes of their own wear white ones with a touch of their kit.
  - A card shows the pair hanging, one from its side and one from above. The viewer (`_ShoeViewer`) tilts as well as turns, down to the sole.
- **Accessories: one premium design to each kind.** Thirteen kinds, one of each, never recolours or cheap ones: overgrip, hand chalk (an open tin of powder with a chalk ball, its lid leaning on it), wristbands, headband, towel, flask, arm sleeves, ankle brace, knee brace, shoe bag, smart band, backpack, tour bag (long and carried level). A bag must show how things get into it: the backpack has a mouth on top, bound in cloth (no zip teeth on it), under a hood that shuts over the grips against rain and dust (`_Flap`; its close look has Lid open / Lid closed), foam pads for the back, with two rackets standing in it head down, grips out, and a zip that lets its whole front fold open; the shoe bag stands open on a real pair of shoes, heel to toe on a quilted cushion, and closes by lid and zip: two sliders meet in front, and part to the hinge before the lid lifts. They are not ranked: their badge says what they are for, in the colour of its filter tab (`_badgeOf`), and all share the metal and buttons of one class (`_classOf`). They cost from $120 to $1,330 in steps of $110 (the chalk, which came later, $180), are style only and say so: `Shows on your player` or `For your collection`, never a number.
  - Each is a form of its own (`_Kind` in `prop.dart`) with its own printed material (`_PropPainter` in `prop_print.dart`): terry, knit, leather, carbon twill, gel, metal. Small true parts, such as stitches, zips, vents, hems and clasps, and metal that answers the light. The QH mark is on every one in its own colours, on a dark ground, readable and touched by nothing.
  - The case is a photo booth in the item's own colour crossed by slanted blades of light (`_booth`), with nothing round behind it. A card names the kind in the player's language and gives two short facts, the material and what it is good for.
  - They are worn together, each in its place: bands on both wrists with the smart band on the free arm instead, the sleeve on the racket arm, braces on both legs. Buying one puts it on; the card and the viewer take it off and put it back (`Season.chooseWorn`). Straps are fitted to the limb in every pose, with clean edges and no gap.
  - Close looks that turn and zoom share `_Orbit`.
- **Drinks: one pack to each taste** (`lib/drink.dart`), made and shown like the accessories and not ranked: Citrus a slim can, Mint a squeeze bottle, Berry a pouch with a spout, Ginger an amber shot, Polar an aluminium bottle, Ember a bottle of eight winding faces. The taste stands on it in Kanit with the QH mark, both narrow enough to be read whole from the front.
  - They give energy and nothing else, and that is the one figure shown. The badge and the filter tabs say how strong they are (Light, Strong, Top boost). A card says how many the player has.
  - They have no main colour to choose. Buying one keeps the viewer open, so several can be bought in a row.
- **Metalwork grows with the tier.** From tier 3 a polished collar cradles the mark on the throat and a fine metal thread winds up the shaft (two crossing ones from tier 5). From tier 4 the strings are dyed in a fade. Tiers 6 to 8 have a metal braid engraved in the frame, and the QH mark painted on the strings, about two thirds of the face wide: white H, blades in rose gold on Vesper, lime on Solstice and amber on Eclipse. Polished metal sparkles as the racket turns, more often on higher tiers. The spots are spread over metal, stones, the lacquer round the head and the carbon of the shaft, about three alight at a time on the top racket. Every sparkle belongs to one fixed spot and moves with it, swelling and fading with the angle to the light (`_drawSparkles`): small, thin, never jumping, blinking or covering the diamonds. While a racket turns, the lamps on it are soft as well, and a clear flash runs across each piece of metal and stone three times a turn, the middle one strongest: calm, but never dull.
- **A racket's card is its display case.** `_RacketCard` shows the class before a word is read. The scene behind the racket tells its series' story (marble, two skies, blade cuts, glacier, lava, and obsidian for the top two).
  - **The two top series are quiet.** Vesper and Solstice are shown like fine watches: broad facets of blue-black obsidian (midnight blue, dark teal) with a thread of the class metal on a few edges, a slim frame with a hairline inside. Nothing round behind the head, no rays, stars, sparkles, pips or corner steps. Upright, widely spaced type; nothing written may touch the racket, so the price during an event sits beside the model name.
  - **Eclipse is the only light in its case.** Black silk folds behind it, and the racket's own glow spills into the dark. Quiet like the two series below it.
  - Frame: silver for tiers 1-4, gold for 5 and 7, rose gold for 6, white gold for 8. It gets thicker up to 5, with a second rule from 3 and a stepped corner at 5.
  - Seven pips show the tier, up to 5. From tier 5 the name is in metal and a gleam crosses the card now and then (off with reduced motion).
  - A price out of reach stands on dark glass edged in the class metal, never on a grey button.
  - Cards are painted once and kept as pictures, so the shelf slides smoothly. Only the viewer draws live 3D. The page opens at once and each item fades into its case when its picture is ready (`_Case`, lib/shelf.dart); the rest of the shelf is painted in small steps while nothing moves.
  - Never paint a mesh, a print or a backdrop inside a frame the player waits for. What stands still (the stadium behind the menus, the gear tiles) is one kept picture (`_Stills`): anything moving on the page makes the whole screen draw again. Check changes here on a real, modest Android phone.
  - In a match, nothing slow may run on the main thread: Flutter draws there. On Android the court sounds start on their own thread (`CourtSounds.kt`). In the code that builds the players each frame (`lib/model.dart`, `drawBody`), use plain numbers and kept lists instead of new objects, and check that the picture stays the same.
- **Strings go through the frame.** Every string enters its own grommet: a slim nylon barrel about 1.5 mm wide, in line with the string, in a darker shade of the frame there, never plain black dots on a light frame. Outside, the string runs from hole to hole sunk in a groove, which stops at the throat. The outline of the frame stays smooth.
- **Carbon shows its grain.** Shaft and throat of every racket for sale are woven carbon, dyed to suit (`_carbon`, `_dyed`). Frames may be painted, forged or starred through `_Grain`. On a light throat the mark sits on a dark enamel plate. Never fake carbon with a flat dark colour.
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
- **Buttons.** Use `_cta` for actions. A primary button is lime with navy text and an arrow on the same line as its label. On the Career home and Calendar (`_hubButton`) its words stand in the middle behind a navy icon (crossed rackets with a shuttle for a match) and the double arrow sits out at the right edge. Selected chips are lime and the others are dark navy with a border.
- **Buttons over the player's head.** The Career home has one row of leaning plates (`_headButtons`): Quick Match green, Online violet, Profile blue. Training is not repeated there: its card on the right opens it. The header keeps only the tabs, the money, the gifts and Settings; a new way to play goes in this row, not up there. On a phone the row reaches left past the stage, so keep it short enough to stay clear of the line above the name.
- **Depth.** Give primary elements a soft shadow or glow, such as the active tab, the main button and the serving cell. Keep it subtle.

## Match screen

- **English only.** The match screen and every dialog opened from it are always in English, whatever language the menus use (see `_English` and `_sameLanguage`).
  - Exception: the Quick Match setup is a menu shown over the court. It follows the menu language (`_English(on: false)`), so its text needs Vietnamese lexicon lines.
- **Keep the court visible.**
  - Overlays are small, compact and elegant.
  - Use dark navy panels at 75–80 % opacity, not clear glass or mirror effects.
  - Keep the top centre narrow so it does not cover the umpires.
  - The event sign sits between the top of the screen and the far edge of the mat, never on the court, whatever the device's top inset.
- **Fit names.** Panels with player names, such as the scoreboard, size themselves to the text instead of cutting it off.

## Dialogs

- **One frame for all.** Every dialog is a `_GameCase` (lib/case_frame.dart), opened with `_showCase`: a near-black room, a metal frame with a brace at two cut corners, a stepped edge and the slanted close button that rides on it. Never a plain `Dialog` box or `AlertDialog`.
- **The colour tells what it is about** (`_Tone`); the shape stays the same and only the size follows the content. Lime: entering, training and starting a match. Blue: pause, information, your own profile. Red: withdrawing, deleting, a rival. Orange: a partial reset. Gold: a title won. Gear takes the metal of its class (`_Tone.tier`). Keep the room itself dark; the tone belongs on frame, tag, main button and light.
- **The head** is `_CaseHead`: a tag that grows out of the left edge, then the title in heavy italic capitals. Keep about 92 px free at the top right for the close button.
- **Buttons lean** (`_ConfirmButton`, `_QuietButton`, `_HoldButton`, rows in `_CaseRow`) and stand side by side, the main one on the right and wider. No rounded or square boxes round figures or lists.
- Closing a paused match or drill plays on. A finished match has no close button: it has to go somewhere.

## Player profile

- **Like a television board** (`lib/profile.dart`): the player large in slanted light on the left, the name in heavy capitals, and the world rank as the largest figure on a broad leaning plate. Then a row of facts parted by blades, the abilities as leaning bars and the latest results. No tables, no disc under the player. Your own page is blue, a rival's red with their style and the match plan.
- Your own has three tabs. **General info**; **Owned gear**, a rail of four where a touch puts a thing on and the player, shown whole, wears it at once (what was worn stands first; the 3D icon opens the viewer); **Friends**, which says that there are none until online play exists (`_Friend`, `_friends`).
- During a match it shows only the facts, in English.

## Online singles

- `lib/online.dart`, opened by the violet button left of Profile over the player's head. Five rooms by world rank (`_OnlineLevel`): Expert 1-10, Pro 11-20, Skilled 21-40, Intermediate 41-100, Novice beyond. A player can enter only the room of their own rank: it is edged in lime under a YOUR LEVEL band. The others say whether they are passed (check) or how many places are still to climb (lock).
- **Three rooms at a time**, swiped by hand, never on their own; the one looked at is the largest. They must read as one climb: they stand like steps from left to right, a gate (TOP 100, 40, 20, 10) joins each to the next (lime once passed, lime edge for the next one), and the road below shows all five with the player's place. Each level's card has its own make (`_LevelPainter`), richer from step to step: bolted steel, jade armour with corner guards, cut sapphire with fins, a violet storm with horns, black stone veined with gold under a crown. Emblems grow from step to step: more stripes and blades, a crown for Expert.
- The button below looks for an opponent in the player's own room, and in any other leads back to it.
- There is no online play yet: Find opponent says so and takes nothing. Never show made-up opponents there.

## Daily gifts

- `lib/gifts.dart`, opened by the gold gift button beside the money on the Career home; a red count on it says how many gifts are ready, the free spin included, and nothing opens by itself. One page: seven days in a row as a route on a map (`_GiftRoute`: round signs joined by one thin winding line, whole and lime as far as the player has come and broken after that, never a drawn road; taken days dimmed with a tick, the seventh larger and in gold; keep it low so the tasks and the game get the room), today's three tasks, the way to the mini games, and one button that takes everything ready at once.
- The rules are in `lib/rewards.dart`. Amounts are measured in `giftUnit`, 5% of the prize of the next milestone, so gifts help along the whole road without replacing prizes. A missed day starts the week again. Every claim is a journal row named after its date and is carried over when the road starts again.
- **Mini games** (`lib/mini_games.dart`, `mini_rounds.dart`, `serve_game.dart`) stand on one page: the lucky wheel and four games of skill (Serve to the circle, Smash power, Six corners, Gear pairs). The wheel turns once a day for nothing, never for money or ads, and every slice has the chance its width shows. In a game of skill the best round of the day pays, a better one only the difference (`gamePrize`), so a player can always try again. A new game uses `_MiniRound` for its points, its end page and its pay, is about badminton, and is understood from one line.
- The three cards (`lib/gift_cards.dart`) are the things they stand for, not plates in three colours: tasks on the coach's clipboard with the heading on its steel clip, mini games in an arcade machine (lit sign, wheel on the screen, Play on the control desk), the ad on a screen beside the court. No lines are drawn behind the tasks: they read as a table. The claim button is the gift (`_GiftBox`): a small lime box, its bow in the middle and its words on a deep green gift tag (white and lime, never a white tag: it falls out of the dark page), standing well apart from the screen above it, whose lid hops while something waits, sinks when pressed and stands open once taken. The lime dialog button (`_ConfirmButton`) is for dialogs; the main action of a special page gets its own object.
- Every gift that is a thing is one the Store sells, named on the page with a thin muted info icon beside the name (never a badge over the picture); a tap opens the Store's own view of it, which says what it does and how to use it.
- Watch an ad says Coming soon until an ad network is built in. It must never pay without an ad, nor show a figure it cannot pay.

## Confirmations

- Use `_gameConfirm` (lib/game_dialog.dart) for any choice that spends money, costs progress or deletes data, never a plain `AlertDialog`. It shows the event's cup or an icon plate, the figures in a row parted by blades (no boxes), what will be deleted and what will be kept, and a warning line.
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
