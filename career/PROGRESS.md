# Career implementation checkpoint · 2026-12-22

Read README.md and IMPLEMENTATION.md here, then check git status. Preserve Quick Match and use English in game. Native Flutter opens CareerMenu. Web still starts Quick Match.

## Playable slice

- lib/career_store.dart opens a local copy of catalog.sqlite, creates independent singles profiles, and handles season progression, purchases, rewards, ranking and checkpoint transactions. The welcome trigger supplies $100, four pieces of gear and two drinks. Never overwrite a played database with the seed.
- lib/career_ui.dart contains profile creation, Home, Calendar, Locker, Store, Rankings, Journal and draw views. Choose New Career, enter Lantern Hall and play the quarter-final. Continue career settles the match. During a tournament, use Save & exit to leave a match. Resume via the same profile.
- lib/career_draw.dart handles seeded draws, simulated results, groups and tie breaks. The season reads 24 chapters, 107 event definitions and 94 items. Weekly NPC points outside the active tournament use an approximate model.
- lib/main.dart and lib/career_match.dart bridge real matches, AI, gear and persistence. Replay the current rally at 8 ms steps from its seed and inputs. Keep two snapshots and a rally start fallback. Pause locks held inputs. Resume counts down from three. Future simulation changes must version the replay format.
- Equipment uses procedural color and shape variants. The 12 original look presets share the existing character mesh. Only the fictional seed is bundled.

## Checks and next steps

- Manually checked on macOS with a local Rally Demo save (VN MS, separate from catalog). Started #500 with $100, entered Lantern Hall, saved mid-serve, resumed, settled a loss, bought and equipped Mica Box Force, reopened and verified gear and balance. Work advanced to week 3. Later observed a saved 3–10 match. The demo received an extra $6 QF prize before first Club exit was adjusted to match the design.
- Latest countdown, corrupt snapshot fallback, outfit rotation, full draw progression and 24 chapters still need hands-on verification. Keep the existing running session undisturbed. Reopen the latest build to use the new countdown.
- No Android device was attached. ARTEMIS MCP and the local doctor executable were unavailable. Follow AGENTS.md and explore with ARTEMIS before writing tests.
- Next prioritize left-handed play, a complete winning run through chapters 1–5, save migration with backup and recovery after process termination. Then validate all regions, ranking expiry and qualification through #1 for MS and WS. Improve NPC season simulation, story scenes, gear detail and original portraits. Optional ads remain deferred.
- Final dart analyze lib tool and git diff --check passed. Debug builds passed for macOS, Android APK and iOS Simulator. Mobile runtime remains unverified.

## First Night and early career preparation

- lib/first_night.dart runs the existing court and input engine with alternating long serves. The feeder leaves the return alone. Score on landing, excluding faults, wrong strokes and smash feints. Home reopens free drills outside competition. Free mode awards one D0 after all three goals are met. Weekly Train uses separate attempts, spending the week after the fifth feed even if the target was missed.
- lib/career_store.dart reuses journal tokens for the most recent five-feed sequence in each drill and preserves mastery across retries. Free mastery and D0 are committed together. Weekly progress is scoped by week and drill. The fifth landing and the weekly advance share one transaction. No schema migration required. Leaving mid-flight restarts the unfinished feed.
- lib/career_ui.dart recommends equipment for the upcoming milestone, preferring owned items over the lowest-priced eligible purchase. Includes fees in budget shortfall. No automatic purchases.
- Manual macOS check in the separate com.rallycourt.firstNightPreview sandbox using Court Six (VN, WS). Opening First Night, smash 3/5, completion mark, clear at 4/5, Back to drills, resume for one feed, unsuccessful result and retry verified. Updated hit/goal labels, practice fatigue reset and inactive-input handling after this check. The preview app was closed. No real career was edited.
- Still verify all three goals, one-time reward after repeat, weekly training and actual progress through Trials. ARTEMIS unavailable and adb devices -l empty. No new test code authored.
- Expected no-ad route from catalog, assuming every match won, Rest in spare weeks and no spin. These values are calculations, not played results.

| Week | Event | Target | Preparation | Cash after win | XP |
| --- | --- | --- | --- | --- | --- |
| 1 | Lantern Hall | WIN | Starter | $185 | 300 |
| 3 | River District | SF | Equip R10 | $330 | 700 |
| 5 | Coastal Shield | F | Equip S10 | $550 | 1100 |
| 8 | National Spring | QF | Equip K20 | $935 | 1600 |
| 10 | First Call | SF | Equip A20 and buy R20 for $150 | $1305 | 2100 |

The Trials route assumes three group wins, a semifinal win and a final win. Check qualification on a runner-up finish as well.

## Handedness and chapters 1–5 · 2026-12-22

- Left-handed play shipped in 3b5693b. Player.lateral mirrors stance, footwork, contact and backhand sides. Court targets, aim input and score parity stay in court space. Studio and Arena mirror the mesh. Profiles without appearance.hand stay right-handed. Opponents use the hand column. Code review only. Left-handed play has not been played by hand.
- Chapters 1–5 audited against README. Gates, place factors, chapter bonus, first Club exit, the Province corner lesson and Trials pods (2×4, top two to semifinals) match the design.
- Fixed: the chapter rival's style used to go to a random entrant who might never be met. It now goes to the top seed in knockout draws, or to the last opponent in the player's Trials group. New draws only. Saved brackets keep their styles.
- Added the missed-goal consequences from README. Chapter 2 grants one Free court journal pass that makes one weekly Train cost no Fitness and is consumed when the fifth feed is saved. Only one pass can be unused at a time. Chapter 4 adds the next National draw and its week to the loss line. Chapter 5 writes a Counter-attack report from the last opponent with the three most recent lost points.
- flutter analyze lib and git diff --check passed. macOS debug build passed. Still need a played route through chapters 1–5, including a District loss followed by free training and a Trials group exit.

## Career road map · 2026-12-22

- lib/career_road.dart adds the Road tab (also opened from Home). Parent milestones are the four acts, each drawn as an island: Lights Out (1–5), Going Alone (6–10), The Calendar (11–16), The Last Light (17–24). Child milestones are the 24 chapters on a dashed route. The route runs east along the north islands, returns west and ends next to the home club.
- Whole road shows act plates with progress. Selecting an act zooms in and shows chapter labels with tier and target. Lime marks cleared stops, the flag marks the current chapter and later stops stay locked. Tapping a chapter opens its goal, bonus, rival style, scene and this year's tournaments for that tier with their gate status. Wide layouts show the panel on the side. Narrow layouts show it as a bottom sheet.
- Season.read now loads every chapter row. No schema change.
- Rendered offline with a temporary widget test at 900×410 for acts I and IV, Whole road and the detail panel. Labels in Act IV fit at that width. Not yet checked on a phone or at narrow widths.

## Chapters 6–24 route check · 2026-12-22

- test/career_route_test.dart drives the real CareerStore on SQLite FFI (dev dependency sqflite_common_ffi). A bot wins every player match, equips the cheapest eligible gear, trains for level gates, works for cash and rests when tired. Run `flutter test test/career_route_test.dart`. ROUTE_CASES=VN:AS:MS,DK:EU:MS,... selects profiles, ROUTE_WEEKS caps the run and ROUTE_PLANNER=1 uses Plan next cycle while waiting.
- All 24 chapters are reachable for VN/AS MS and WS, DK/EU MS, US/PA WS, AU/OC MS and NG/AF WS. A perfect run takes 253 weeks and about 1,120 matches. One NG/AF WS run took 461 weeks. Its Nations team lost before the semi-final, which delayed chapter 19 past the year 4 Games and forced a wait until year 8.
- Added Plan next cycle on Home when the next chapter event is more than two weeks away (chapters 1–22). Season.nextGoal searches eight seasons so four-yearly Games are found. Season.autoStep enters the best open non-chapter event, simulates the player's matches from self rating (journal kind Simulated match, no spin tickets), rests below 50 Fitness and otherwise works. It stops at the target week, below $100 cash, when a chapter changes or after Stop once the current event finishes. In the planner run it took 2,069 steps without clearing a chapter.
- Chapter rival styles now apply to international draws as well. The top seed, or the last opponent in the player's group, gets the chapter's style. Catalog rows are copied before styling.
- Balance findings, not changed. Level 60 is reached by week 40, so the Lv 38–42 gates never bind. Cash passes $600k by the end with nothing to spend it on. Chapters 1–5 award no ranking points, so after Trials the player sits at #500 and needs about 20 weeks of Future events to reach the top 400 for Series.
- Not built yet from README chapters 6–24: points and expiry summary after Future (6), Solo mode without set hints and the tape keepsake (7), quarter-final and match count summary after qualifying (9), team photo (10), string-break choice (11), 4-week planner with projected Fitness and expiring points (13), rival memory and film (14), cut-line event suggestions (15), video or +5 Fitness choice (16), crowd mute and World Crest (17), frame keepsake (18, 22), group qualification conditions before the last group match (19), defending the Games place (20), bus film (23) and the key handover (24).

## Balance and chapter 6–24 story · 2026-12-22

- Catalog version 2. career/tools/catalog.py is the source. Late prizes are lower (Crown 2,800, World 3,800, Games 5,500) and tier 4–7 prices are higher (racket R70 $14,000). Province has 8 events. Province, National and Trials award 150/500/400 points. Rank gates: Lift500 top 80, Lift750 top 48, Crown top 40, World top 64. Trials points no longer 0.
- CareerStore.open migrates version 1 saves. It writes rally-career.sqlite.v1.bak, attaches the bundled seed and refreshes item, event and chapter rows by id. Player tables are untouched. Covered by a test.
- Levels follow 25 × (Lv − 1) × (Lv + 6) XP. Season.xpFor drives the Level gate text.
- Nations rubbers for the player's side use a fixed squad rating of 82. Before this, teammates followed the player's level, so Nations ties became nearly impossible with slower levels.
- Route test with a perfect bot: chapter 24 in 253 weeks with $276k (was $631k). Lv 38 at chapter 16, Lv 47 at chapter 18. With 80% match wins one run finished in 27 years and another was still at chapter 22 after 30. With 65% the bot stalls at chapters 18 and 22, because World is annual and needs five or six wins in a row. Plan next cycle shortens these waits but cannot replace the wins. The bot uses a fixed win rate, so early rounds count as hard as finals.
- Story features: points drop week after each ranking result (6), empty Series stands and a tape keepsake for beating a Sculptor there (7), qualifying match count (9), crowd fill by tier and a Crowd noise switch (17), string-break choice before the chapter 11 draw (11), Next four weeks panel from chapter 6 (13), head-to-head with rival AI memory carried between real matches and a revenge keepsake (14), points in reach when a rank gate blocks the chapter event (15), late-train choice before the chapter 16 draw (video removes the chapter rival's style bonus, or +5 Fitness) (16), outcomes before the last group match (19), Games cut forecast in Plan next cycle (20), 24 keepsakes grouped by act with an Empty frame between chapters 18 and 22, and journal milestones for the rank chapters 23 and 24, which were missing before.
- Not done: story cutscenes, Solo mode (no set-break hints exist to hide), compatriot fans at Continental, the fixed lifelong rivals MS393/MS030/MS001 and the bus film. All of the above was checked with analyze, the route test and a macOS build only, not by hand.

## Skip to the next chapter event · 2026-12-22

- Home shows Skip to the next chapter event next to Plan next cycle whenever the next chapter event is more than two weeks away (chapters 1–22). The dialog lists anything that would still block entry: level, rank cut (Games top 16, Finals Race), gear and cash. Skip & play then runs Season.skipWeek once per week. Bots keep playing and the ranking updates. The player's results move forward one week each time, so no points expire, and race points only count inside the season they were earned in. Fitness recovers by 45 a week. No XP, money or points are earned. On arrival the player enters the event, including the chapter 11 and 16 choices, and goes straight to the first match. Play the weeks instead opens the planner.
- ROUTE_SKIP=1 in the route test checks that total points are unchanged and the chapter is untouched after every skip. Matches the player has to play to reach chapter 24: perfect 587 (was about 1,180), 80% wins about 790, 65% wins about 2,700 for VN MS. The 65% DK WS run was still on the 13 weeks at #1 chapter (24) after 3,981 matches. Chapters 23 and 24 depend on weekly rank and cannot be skipped.

## Pre-playtest check · 2026-12-23

- Home: the goal reads in words (Win the title at Series, not WIN/HOLD_13). From chapter 24 Home shows Endless Tour, with no goal or bonus. Chapter 24 shows weeks at #1 as N / 13. When no chapter event is left this season, Home says so and points to Skip. Rematch Night is disabled with the gate reason (for example low Fitness) instead of failing when pressed.
- Withdraw from the match card between matches (Season.withdraw). The fee is not refunded. After at least one played match the player keeps the last completed round, capped at the R32 share: prize 4%, points 25%. Club pays nothing, the same as a first-round exit there. Nations ties cannot be left. Withdrawing never completes a chapter and gives no setback reward. The entry is stored as withdrawn and the week advances with +16 Fitness.
- Foreign stand-ins borrowed into local draws get their own id (guest-…), so head-to-head and rival memory no longer mix with the real pro of the same id.
- Locker and Store cards overflowed by 13 px on narrow screens because the P/A/E line wrapped. That line now scales to one line and cards are 262 px high.
- New test/career_ui_test.dart opens a saved career and visits every tab and every Store category at 740×360, 844×390 and 1280×800 without layout errors. New withdraw test in career_route_test.dart. Checked: streak resets on any week off #1 and restarts at 1, rank ties break by best single result and then previous rank, and nextGoal finds Games four years ahead after a missed cut.
- Passing: flutter analyze, flutter test (6 tests), ROUTE_SKIP=1, ROUTE_PLANNER=1, ROUTE_SKIP=1 ROUTE_SKILL=.8 for VN MS and DK WS, and flutter build macos --debug. Not done: hand playtest, Android/iOS devices, story cutscenes, the 5 tickets per week cap, and step 4 (3D gear and portraits).

## BWF ranking replaces level and XP · 2026-12-23

- Level and XP are gone. Entry follows the world ranking as on the BWF tour; the catalog level column is 0 and kept for old saves. Home shows World #N with the points needed to pass the player above, and Form as stars.
- Tour events pay the BWF 2024–2026 points table by round (Season.bwf / Season.pointsFor): Super 100–1000, World Championships, World Tour Finals and Olympic Games, plus Future, International Series and International Challenge. Winner points changed: Lift500 9,200, Lift750 11,000, World 14,500, Finals 14,000. Olympic bronze 11,500. Finals group exits 7,700 and Continental (Super 300 table) are the game's own values, since the BWF table used gives none. Equal points rank the player with more tournaments higher.
- Form 0–5 stars (profile.form, catalog version 3; older saves gain the column on open). Weekly training +1, tournament weeks keep it, other weeks −1. Each star adds 3 to Power, Accuracy and Endurance in matches. Simulated strength is the median rating of athletes ranked within 6 places, plus Form.
- Tests: Form rise and fade, BWF points, migration of a save without the Form column. Route with a perfect bot: chapter 24 at week 253 as before. Skip mode at 80% wins: 667 matches for VN MS and 651 for DK WS (was about 790).

## Item stats and Resilience replace Fitness and Form · 2026-12-23

- Weekly Fitness, Rest and Form are gone. Every match starts with the same energy. The game has these stats only: Shoes → Speed, Racket → Power and Accuracy, Kit → Stamina, Drink → in-match energy for that match, Training → Resilience. Accessories are cosmetic: no stats and no entry gate.
- Catalog version 4: item.speed (shoes, base+variant by tier), profile.resilience 0–100, the loadout view sums speed. Events require only racket, shoes and kit tiers; the fitness and accessory gates are 0. Older saves gain the columns on open.
- Resilience: a finished weekly training adds 1+(100−R)/25 (5 at the start, 1 near the cap), doubled on a free court, and never fades. In rallies it scales effort by 1−0.0035×R. Simulated strength is the median rating near the player's rank plus R/20.
- Stamina raises the opening energy floor to min(97, 80+1.5×Stamina) and slows how it slides with points played. Speed scales movement by 1+0.007×Speed.
- Drinks are used inside the match from the Drink button: the bottle with the highest recovery goes first, adds its recovery to rally energy and half of it to opening energy for the rest of the set, is removed from the locker at once and is recorded in the replay. The chapter 16 rest choice now gives a Citrus Boost.
- Home: two separate meters, Stamina (orange, N / 100 = the least energy each rally starts with, 80 with starter kit up to 97; tap opens the Locker) and Resilience (lime, N / 100), and one Start training card that shows Resilience now → after the drill. The Store shows each item's stat line. The broadcast card shows Speed, Power, Accuracy, Stamina and Resilience.
- Tests: Resilience gain, cap and free-court bonus; migration of a save without Form/Resilience. The route bot trains in weeks without a tour event and reaches chapter 24 at week 253 (one run in four missed a Games cycle and took 461). ROUTE_SKIP=1: week 253, 298 matches.

## Event names say what the event is · 2026-12-23

- Catalog version 5 renames all 110 events; ids, weeks, prizes and gates are unchanged, and older saves pick up the names on open.
- Ladder: January–December Club Cup (Cúp CLB tháng N), District Cup Leg 1–5, North/South/Central/Coastal/Highland/Delta/Mountain Province Open and Capital City Open (Giải Tỉnh miền Bắc…), National Spring/Autumn Championships, National Cup, National Championships, National Team Trials Round 1–4, then world regions on the international tour (Southeast Asia Futures, Northern Europe International, Africa Challenge, East Asia Tour 100…Tour 1000), Asia/Europe/Africa/Americas/Oceania Championships, Games and Team Championships, World Mixed/Men's/Women's Team Cup, World Championships, World Tour Finals and World Games.
- career/tools/catalog.py writes every English name with its Vietnamese form to tools/event_names.txt; those lines go in the lib/strings.dart lexicon.
- Home: the milestone card reads NEXT MILESTONE, then one heading such as Win the January Club Cup (Vô địch Cúp CLB tháng 1), with the verb in lime. No year or week. Event facts are three labelled tiles: Event level, Entry fee, Prize. An open event shows Open now above Register now.

## Ladder: win the chapter event to move on · 2026-12-23

- Each chapter is won at one fixed event (Season.goalEvent): the chapter's tier, its events taken in catalog order when chapters share a tier. Every chapter target is now WIN; chapter 23 is the World Tour Finals and chapter 24 the World Games (catalog version 6, story lines for 23–24 rewritten).
- The chapter event is always open. Time still runs in the background (each event or activity is one week, the tour and rankings move on) but the player never waits for a week, and Home shows no year, week or opening countdown.
- Only the champion is paid. Any other finish or a withdrawal pays no prize, no ranking points and no item; the fee is not refunded. The event stays open: enter again and it starts from the first round. Withdrawing is allowed at every event, team ties included.
- No ranking gates: entry follows chapters, gear and money. World ranking is shown, not required.
- Home: when gear or money is missing, the main button fixes it (Buy a racket / shoes / kit opens the Store; Work at the club +$35). The result dialog says how to replay after a loss. Side events stay in the Calendar.
- Route bot: perfect play reaches chapter 24 in 25 entries (week 26). At 80% match wins: 78 entries for VN MS, 69 for DK WS; cash never ran out.

## One Stamina stat · 2026-12-23

- Stamina and Resilience are one stat again: Stamina 0–100 = 50 + 2 × kit endurance (up to +24) + training (up to +26, Season.trainingCap). A finished training week adds 1, or 2 on a free court; it never fades. The profile's resilience column now stores those training points.
- In a match the part above 50 raises the rally opening floor (80 + 0.34 × extra, 97 at 100) and scales effort by 1 − 0.007 × extra (0.65 at 100), the same limits the two stats had before.
- Home shows one Stamina meter; the training card reads Stamina 50 → 51. The Store shows a kit as Stamina +2 per kit point. The broadcast card lists Speed, Power, Accuracy and Stamina.


## 25/12/2026 · Road v7 from badminton_roadmap_spec.md

- Catalog version 7 (career/tools/catalog.py, chapters.csv, schema.sql). 22 milestones in five acts: I Local circuit (1–3), II Junior nationals (4–6), III National elite (7–8), IV Challenger (9–11), V Pro Tour (12–22). The spec's team events are left out, so 25 becomes 22.
- 130 events with generic international names: Club Cup, City Cup, Metro Cup, Club Nationals, Junior U17/U19, National Open, National Games, {Region} Rookie Cup / Challenger 100/200 / Open 100/300 / Masters 500/750, Royal Classic 1000 and three more 1000s, Tour Finals, {Continent} Crown and Games, Intercontinental Cup, World Crown, World Games. No real tournament names.
- Domestic events with their own names (scope N:XX) for GB, DK, FR, CN, JP, KR, IN, ID, MY, TH, VN. Other nations play the generic tier. Continental events follow the player's zone.
- Saves below v7 map their completed chapter onto the new road. Retired events get scope RETIRED and never reach the calendar.
- Journal has a trophy room for the Super Grand Slam (7 cups). career/README.md still describes the old 24-chapter road; badminton_roadmap_spec.md is the current source.
- flutter analyze clean, flutter test 9/9 (perfect bot reaches 22/22), macOS debug build OK.
- Road page is a level map (lib/career_road.dart) styled as a ranked ladder: each act is a metal tier (bronze, silver, gold, platinum, diamond) with a metallic rim, tier light and a faded crest; milestones are hexagon badges (lime next, tier metal once won, trophy at 22). Locked acts keep a dim version of their metal. The map carries no long text; the card beside it shows the full event name.
- Trophies (lib/trophy.dart): every event has its own cup from Trophy.of(id, tier), drawn from a lathe profile with handles, lid, finial and plinth. Eleven families by tier (bronze goblet for local events up to a gold winged cup with a globe for the World Crown); the event id varies proportions, handles, enamel and finial. The road labels every row of an act with the cup of its last milestone (label and faded watermark); Act V's second row (16–22) is named Super Grand Slam, and the selected event's cup on the card. The hub trophy room still uses icons.
- Catalog version 8: rackets are premium only, $750 to $3,650, with new palettes, rarities and stats (tiers 1 to 7 start at 3/3). The Yard is the club's loan, no longer in the Store, and is enough until the National Open. Racket gates: National to Future 1, Series and Challenge 2, Lift100/300 3, Lift500/750 4, Crown to Continental 5, Intercontinental to Games 6. Rackets are prizes only from Crown up; the World Games gives Solstice Aero Force.
- Catalog version 9: each of the 21 rackets for sale has its own colour pair, matching the seven series stories in DESIGN.md. Prices and stats are unchanged.
- Catalog version 10: racket prices climb in even steps of $350, from $750 (Mica Endure) to $7,750 (Solstice Force). Stats and gates are unchanged.
- Catalog version 11: adds Eclipse Noir (R80), the single tier 8 racket: Immortal, $12,000, Power 14 and Accuracy 14. No event asks for it or gives it.
- Catalog version 12: Eclipse Noir takes the slim Aero head of Solstice Force.
- Catalog version 16: kits climb in steps of $180 from $250 to $3,850, shoes in steps of $220 from $360 to $4,760; Eclipse Noir kit $6,000 and shoes $7,400. Stats, gates and rewards are unchanged, but a duplicate reward still pays back 25% of the price, so early kits and shoes now pay back more.
- Catalog version 17: the 22 accessories in four shapes give way to 12, one premium design of each kind (X01 to X12, Elite to Mythic, $120 to $1,330 in steps of $110). None is given at the start and none adds to a figure. Older saves get the price of every old accessory back once (ledger token accessories/17); the old item rows stay as category Retired for the events of old results. Several are worn at once: an owned one is on unless its id is in the profile's appearance 'off' list. Event rewards that were accessories now give one of the 12.
- Catalog version 18: no tube of shuttles any more; its row X05 is now Voyager, a long tour bag carried level, the dearest at $1,330. The upright racket bag is called a backpack. The seven kinds after the towel each cost $110 less, so the steps stay even, and the knee brace is Legendary.
- Catalog version 19: adds X13 Glacier, hand chalk, $180. Nothing else changes: other prices and the event rewards stay as they were.
