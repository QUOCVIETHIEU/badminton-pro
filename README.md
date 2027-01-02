# Badminton Career

On macOS, iOS and Android, create your player on first launch to start an offline singles career at #500 with $100. Use **Continue** to return to the same player on later launches. Enter **Lantern Hall** and choose **Play match**. Pause and select **Save & exit** to return to the same profile and **Continue match**. After the match, select **Back to competition** to settle the result. Saves live in the application's local SQLite database. Removing app data deletes local careers.

### Career

**Home** shows your athlete, equipment, fitness and next match. Drag the player to rotate. **Road** contains the 22 milestones in five acts, Calendar and tournament results. Open a past event to review its draw. **Store** groups equipment by category. Select a product to preview it or open the locker for owned items.

### Training

Choose **Train** between tournaments. Completing five feeds spends one week and 8 Fitness and earns 60 XP. You can pause and resume a partial drill within that week. Completing a different weekly activity ends the opportunity to resume that week's training.

### Quick Match

Choose **Quick Match** for standalone singles and doubles. Web opens Quick Match directly. See [implementation status](career/PROGRESS.md) and [career design](career/README.md). Open [career/index.html](career/index.html) locally to browse the design catalog.

Select a bot difficulty and match type, then press **Start Match**. When serving, choose **Short** (S) or **Long** (A or Space). Quick Match supplies a tier 7 Solstice outfit with maximum power, accuracy, speed and stamina bonuses independent of your career. You start every rally with 100 energy and tire normally during play at the maximum training level.

Play best-of-three offline singles or doubles. Win two sets to win the match. The top center shows your sets in blue, the current set, and the opponent’s sets in red. FINAL is played only at 1–1. The winner of a set serves first in the next set after a 2.5-second break.

In each set, the first player to 15 wins unless the score reaches 14–14. From there, win by two points or win the deciding rally at 20–20. Choose Normal, Hard (default), Pro or Expert before starting. Higher levels react sooner, cover more ground and place shots closer to the lines.

In singles, the opponent learns your preferred side, return depth and tendency to smash clears throughout a match. Expert shifts its recovery position toward likely returns, keeps the shuttle low against frequent smashers and follows a short drop with a deep push when you step forward. Short lifts and off-balance recoveries invite faster finishes. The opponent reads completed shots and visible movement. A new match resets its memory.

## Offline doubles

On the Quick Match setup choose doubles and select **Men’s**, **Women’s** or **Mixed**. For Mixed choose **Man** or **Woman** for your own player. To change the lineup or difficulty, leave the match from Pause and start a new one.

You control one blue player. The other blue player and both yellow players are bots. The lime triangle marks the near-side server or receiver. A white triangle identifies your player when your partner takes the shot. Watch for **YOUR SHOT** or **PARTNER**. Your partner handles their own shots and serves automatically. Your own returns still require a button press.

Service goes diagonally from the right on even scores and the left on odd scores. Only the serving pair swaps courts after winning a rally. Long serves target the shorter doubles service box. All four players have individual energy bars.

## Match controls

Shots go down the middle by default. Tap left or right to place one return off center, or hold to aim closer to that sideline. The direction and shot rings charge independently. Release either to lock it until contact. Pressing the same direction again starts a fresh charge. Serves stay diagonal and use the direction charge for width.

Against a smash, drive or fast drop (under 720 ms to the planned contact), tap either direction to target 8 cm inside that sideline immediately. Holding the direction cannot send this defense wide. Shot power still controls depth. With no direction selected, the return stays central.

For other shots a full direction charge takes 720 ms. From the center or down the line, singles uses the inner line at 90% (648 ms). Doubles uses the outer line at 95% (684 ms).

For a diagonal return the safe limit rises as the hitter moves from 0.35 m to 0.85 m off center. Beyond that, full direction charge targets the opposite sideline. The white tick and red warning follow the player's stance until contact. On supported phones, a light pulse is requested about 340 ms before the direction limit. Full-range diagonals do not trigger it. The separate clear power limit still applies at the baseline. The smash button aligns with the right edge of Clear and is 1.5 times their diameter.

| Row | Left button | Right button |
| --- | --- | --- |
| Top | Trickshot when available (above Smash on narrow layouts) | Smash / Net Kill |
| Bottom | Drop / Drive | Clear |

Hold a shot button or its keyboard key to build power. Release to lock the power shown around the button. If you keep holding, contact locks the power automatically. The ring fills around the selected shot. Clear slows from 80% to 90% so you can release near the baseline. It takes about 0.7 seconds to reach 90%. Red warns of a net or out fault. Serving uses separate Short and Long controls.

| Shot | Quick tap | Longer hold |
| --- | --- | --- |
| Drop | Only releasing in under 40 ms before contact hits the net | Up to 85% plays Drop. Above the white mark the button changes to Drive |
| Clear | Fast clear to the front of the rear court | High clear close to the baseline. Above 90% lands out |
| Smash | Below 32% disguises a drop | Faster, harder smash |
| Drive (F shortcut) | Short and slower | Fast, up to midcourt |
| Backhand clear or drive | Below 30% plays a net shot | Goes deeper, with the usual clear limit |

For a regular smash, high contact near the net gives a steeper, shorter finish. Contact farther back or lower down sends the shuttle deeper. More power adds depth, and a cross-court angle takes a little depth off for the extra lateral travel. Left and right still set the landing lane. Net Kill and double-tap finishes use their own targets.

When **Net Kill** replaces Smash, tap it once (D on keyboard) to put a high, reachable shuttle down at the net. Aim left or right as usual. A high contact close to the tape gives a steeper finish. The target shifts deeper as the defender approaches the net. The kill uses a short standing swing at full power. No hold is needed.

Hold **Drop** (S) past 85% to play a **Drive**. The target ranges from 2.75 m to midcourt (3.35 m from the net). High contacts near the net and cross-court drives land shorter at the same power. Use Clear to reach the back court. Releasing locks the stroke and its power. If you keep holding, the power at contact decides the stroke. The separate F shortcut and double-tap feints still work.

Double-tap **Drop** (S twice) to show a powerful clear and soften the racket for a tight drop. Double-tap **Clear** (A twice) to show a net shot and flick the shuttle deep. Release the first tap within 190 ms and start the second within 320 ms of the first, before contact. The **2×** badge confirms the move. Power is preset for that shot. You can still aim or change shots.

Both players can use these feints during rallies. The preparation costs a little extra stamina and delays contact by up to 95 ms while the shuttle keeps moving. A low feed shortens the hold. A late second tap leaves less time to fool the defender. A successful disguise draws a step in the wrong direction before recovery.

On a high return, double-tap **Smash** with the same tap timing to fake a jump smash. Release the second press before 180 ms for **2× Drop**, or hold it for at least 180 ms before contact for **2× Clear**. The first press sets the jump and contact timing. If the racket reaches the shuttle before the hold threshold, the shot stays short. A single press and hold still plays a regular smash.

Tap **Trickshot** or press **T** to disguise an overhead return. The game reads the opponents’ positions and momentum, skipping your last two tricks. Jump Slice cuts short across court, Reverse Slice brushes the opposite way for a faster straight drop, Punch Clear shows a drop before sending the shuttle deep, and No-look Drive attacks a gap while looking away. Either arrow overrides the automatic direction. The button appears briefly on reachable high feeds with at least 12 points of rally energy. After an offer, even if skipped, there is an 18-second cooldown. One tap locks the stroke for this return. The button stays selected and you can still adjust your aim. A late step gets up to 80 ms to reach the shuttle while it is still overhead. A trick costs extra stamina. The receiving bot takes a false step before chasing the shuttle and can still retrieve it.

When **SMASH NOW** appears, press early for a full jump. A later press can trigger a quicker, lower jump. The racket may pass over a low shuttle.

Straight and cross-court clears use a fixed camera. At contact, the game solves for a launch velocity under gravity and quadratic air resistance along the full 3D path. The net crossing, flight trail and racket contact use that same path. A low pickup too close to the tape to reach the intended depth within the camera view can land shorter.

## Stamina

The scoreboard shows each set’s score and highlights the server. The bar above each athlete shows their only energy reserve. It turns amber at 50 and red at 25.

Both players start at 100%. Each completed point lowers the next rally’s starting energy by one percentage point, down to 80% from rally 21 onward. This carries across sets. During a rally, energy can fall to zero. A saved rally keeps its original starting energy until the next point.

After match point the players meet at the net, thank the umpire and salute the crowd. The result strip lets you return to competition in Career or start a rematch in Quick Match. The result is final before the ceremony begins.

A full reserve lasts about 200 combined hits at reference effort. Each contact costs every athlete 0.22 points plus individual work. See the [rally energy formulas and examples](career/RALLY_ENERGY.md). Movement and stroke effort determine the rest. Sprinting, braking and changing direction use more energy than jogging.

At similar reach, a soft block uses less arm effort than a drive or a deep clear. A jump smash adds takeoff and landing costs, and its explosive swing cost grows with the square of power. A disguised drop still costs preparation and any jump. The model also accounts for flight distance, backhand rotation and low pickups. These are relative gameplay weights.

Energy affects acceleration, running speed, jump height and shot strength. Exhausted players can still return reachable shots. Pausing freezes energy.

In Quick Match, tap the bottle below the score or press E during a rally to restore up to 50 energy points, capped at 100. Drinking uses one bottle and affects only the current rally. The initial 1,000 bottles are shared across matches and saved locally on this device.

## Running the game

Run `flutter pub get`, then `flutter run -d macos --release`. For a connected phone, use `flutter devices` and `flutter run -d <device-id>`. For iOS, open `ios/Runner.xcworkspace` and select a signing team in Xcode. The minimum versions are macOS 12 and iOS 15.

| Action | Keys |
| --- | --- |
| Long serve | A or Space |
| Short serve | S |
| Aim left or right for one shot | ← → |
| Reset aim to center | ↑ |
| Clear, drop, smash or drive | A S D F |
| Trickshot when available | T |
| Drink energy bottle | E |
| Pause | Esc |

When you serve, choose Short or Long to start each rally. The bot serves automatically about 1.7 seconds after winning a point. Pause freezes its countdown. **Resume** counts down from three in Career and Quick Match. Leaving a Quick Match does not save it.

The ring shifts from cyan to lime as power builds and stays visible until contact. The white tick on Clear marks 90%, the last safe power level.

Your player moves automatically. Choose one shot per incoming shuttle. You can change your choice before contact. Shot and direction presses count only after the opponent hits or serves; earlier presses are ignored. On your own serve you can choose the direction first. You lose the point if you miss or let the shuttle land. The service side changes with the server's score.

## Court and defense

Four line judges follow the shuttle. The pair behind the far court watches the active singles or doubles sidelines. The pair along the right side watches the two baselines. At first landing, a judge spreads both arms for an out call or points down for an in call within 25 cm of the line. A landing on the line counts as in. The chair umpire handles net faults and signals the side awarded the point and next serve.

A shuttle attendant sits opposite the chair umpire beside a tray of spare shuttles. This seated figure is part of the court scenery.

The net shadow marks the boundary between the two halves. A white ring marks first contact on the far side. Points are decided at first contact, before the cork bounces and slides to rest. The scoreboard updates without a popup. The shuttle is rendered at 1.29 times its physical size with up to 1.28 times additional magnification on small screens.

The opponent uses your position and movement to pick between a body smash and the open court. A short lift invites a steeper attack. On a block, incoming speed affects the racket recoil, shuttle turnover, return speed and depth.

To defend a smash, press Drop for a soft block or Clear to lift as the opponent strikes. Your player moves into position automatically, but you must choose a shot. The defender needs 60 ms to prepare the racket and must meet the shuttle in front before it falls too low. Before launching a smash, the bot checks for a reachable interception using the defender's position, momentum and stamina. The flight stays fixed after launch.

After a lift or long serve, the opponent recovers toward the line of attack. Reaction time, movement speed and shuttle position determine the interception point. A stretched defender may block short or lift. A balanced defender can counter with a drive.

Rally tempo scales the speed along the solved path by 1.02 for clears and drives, 1.04 for near-side smashes and 1.06 for far-side smashes. Serves, drops and shots into the mesh keep their original timing. A singles smash still has to pass the defensive reach check.

The opponent tracks how often you lift after defending a smash and adjusts its recovery depth. Even a deep lift can invite another jump if the opponent has enough energy and time to plant. A loose return within 2.55 m of the net can invite a standing kill at 1.86–2.26 m above the court. The opponent weighs drops, drives and clears using your momentum and the landing depth of its last three shots.

## Venues and supporters

A new match picks one of 100 seating layouts and one of four fictional arenas. Ignite has a red court and amber lightning, Crown pairs emerald with gold, Pacific uses blue wave panels, and Aurora has violet prism lighting. Each arena has a fixed broadcast camera, its own seating blocks and illuminated aisles. Rematches use a different venue. The seating and court stay fixed between sets. The opponent wears gold for contrast.

A single block of six static spectator rows lines each sideline. Crowd reactions play through audio and can be muted in settings.

Applause uses excerpts from [BigSoundBank #3518](https://bigsoundbank.com/applause-from-40-people-2-s3518.html) (CC0). The shorter reaction adapts [awww 01.wav by tim.kahn](https://freesound.org/people/tim.kahn/sounds/336998/) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), with trimming, pitch changes, filtering and reflections. [Credits](assets/CREDITS.txt) are bundled with the game.

## Court audio

The indoor mix combines *Hard Badminton Smash Hit* with *Indoor Badminton Game Ambience* from [FreeSFX](http://www.freesfx.co.uk). The [license](https://freesfx.co.uk/Page/4/End-User-License-Agreement) requires attribution and permits use in the game. Keep the source recordings and isolated edits out of public repositories and sound packs.

To rebuild locally, obtain both recordings from the [badminton collection](https://freesfx.co.uk/Category/Badminton/157) as `19188_Badminton_DIGIH07-49.mp3` and `19187_Badminton_DIGIFX4-54.mp3`. With FFmpeg, NumPy and SciPy installed, run `python3 tool/indoor_audio.py /path/to/recordings` before building Flutter. The game selects all 20 local indoor edits when present and otherwise loads the CC0 fallback.

[Listen to the ten fallback stroke sounds](models/court-sounds.wav). The sequence is a soft touch, two scoops, two backhand flicks, a drive, two clears and two smashes.

The 20 fallback stereo clips use seven contacts from [Badminton.wav by 13FPanska_Marval_Lukas](https://freesound.org/people/13FPanska_Marval_Lukas/sounds/379325/) (CC0). The mix keeps the recorded reflections, attenuates frame knocks and brings out the short string attack. To rebuild the clips and preview, install FFmpeg, NumPy and SciPy, download the [HQ MP3](https://cdn.freesound.org/previews/379/379325_7020229-hq.mp3) and run `python3 tool/court_audio.py /path/to/379325_7020229-hq.mp3`.

`lib/court_audio.dart` preloads the clips and alternates two takes per sound. On Android, `CourtSounds.kt` plays them away from the main thread; other systems use audioplayers. It selects a sound at contact using the resolved shot, contact height, backhand stance, effort and landing depth.

## Implementation

- `lib/match.dart` handles movement in meters, opponent decisions and scoring. `lib/flight.dart` approximates gravity and speed-dependent drag. After contact, the cork turns toward the new velocity.
- `lib/camera.dart` projects world coordinates onto the screen. The camera stays fixed throughout rallies. The singles court measures 5.18 m by 13.4 m inside the doubles sidelines. `lib/arena.dart` paints the scene on a Flutter canvas.
- `lib/main.dart` handles frame updates, keyboard input and sound. `lib/match_controls.dart` provides shared touch and mouse controls.
- `lib/equipment.dart` defines grip distance, shuttle release and contact. Both players serve right-handed and aim diagonally across the court.

The current version uses continuous lateral aim and adjusts trajectories to clear the net. Underpowered drops hit the net and overcharged clears land out. Service faults are not simulated. The clips from `tool/render_match.dart` use scripted shot choices and omit the score overlay. The 60 fps export does not measure performance on a phone.

## 3D players

The players use `lib/model.dart`. The menus show a detailed mesh. Matches use a lighter mesh with articulated limbs. `lib/mesh_view.dart` projects vertices, computes lighting and sorts triangles by depth using reusable buffers. Intersecting surfaces may show jagged edges.

The face, ears, neck and limbs use adapted MakeHuman geometry. See [sources and regeneration instructions](models/SOURCES.md). The GLB files in `models/` are static meshes with vertex colors and no skeleton or animation clips. Run `dart tool/export.dart` to regenerate them. On macOS, run `dart tool/preview.dart` followed by `sips -s format png /tmp/rally-model.bmp --out models/preview.png` to render multiple angles.

## Stroke animation

PNG and MP4 previews in `models/` are generated locally and ignored by Git. Use `dart tool/sequence.dart video backhand` as the frame source to compare a deep backhand clear (upper row) with a low backhand pickup (lower row).

`lib/motion.dart` computes poses relative to the moment of contact. Two-bone inverse kinematics positions the elbows and knees. The hips, shoulders, balancing arm and jump height change throughout each stroke. The animation is procedural.

The pose clips use illustrative shuttle paths and the same pose functions as the game. Add `court` to the arguments of `tool/sequence.dart` to use the lighter match mesh. The full-court scale image omits controls, spectators and shadows.

```sh
dart tool/sequence.dart video | ffmpeg -y -f rawvideo -pix_fmt rgb24 -s 1200x800 -r 30 -i - -c:v libx264 -pix_fmt yuv420p -crf 16 -movflags +faststart models/strokes.mp4
```
