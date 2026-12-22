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
