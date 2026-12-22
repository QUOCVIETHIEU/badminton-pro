# Rally Court

Play best-of-three singles against a computer opponent. Win two sets to win the match. The top center shows your sets in blue, the current set, and the opponent’s sets in red. FINAL is played only at 1–1. The winner of a set serves first in the next set after a 2.5-second break.

In each set, the first player to 15 wins unless the score reaches 14–14. From there, win by two points or win the deciding rally at 20–20. Pause to choose Normal, Hard (default), Pro or Expert. Higher levels react sooner, cover more ground and place shots closer to the lines.

The opponent learns your preferred side, return depth and tendency to smash clears throughout a match. Expert shifts its recovery position toward likely returns, keeps the shuttle low against frequent smashers and follows a short drop with a deep push when you step forward. Short lifts and off-balance recoveries invite faster finishes. The opponent reads completed shots and visible movement. A new match resets its memory.

[Eight-second rally](models/rally.mp4) · [Full court](models/game.png) · [Shuttle in flight](models/flight.png) · [Racket and shuttle at different magnifications](models/equipment.png)

## Match controls

[Serving](models/mobile-serve.png) · [Returning](models/mobile-controls.png) · [Small screen](models/mobile-small.png) · [Desktop](models/desktop-controls.png) · [Deep return](models/mobile-rear.png)

Shots go down the middle by default. Tap left or right to place one return off center, or hold to aim closer to that sideline. The direction and shot rings charge independently. Release either to lock it until contact. Pressing the same direction again starts a fresh charge. Serves stay diagonal and use the direction charge for width.

[Compare both diagonals and a center shot](models/cross-court.mp4). A full direction charge takes 720 ms. From the center or down the line, singles uses the inner line at 90% (648 ms). Switch Sidelines to Doubles in Pause for the outer line at 95% (684 ms). This setting changes only the width for one-on-one play.

For a diagonal return the safe limit rises as the hitter moves from 0.35 m to 0.85 m off center. Beyond that, full direction charge targets the opposite sideline. The white tick and red warning follow the player's stance until contact. On supported phones, a light pulse is requested about 340 ms before the direction limit. Full-range diagonals do not trigger it. The separate clear power limit still applies at the baseline. The smash button aligns with the right edge of Clear and is 1.5 times their diameter.

| Row | Left button | Right button |
| --- | --- | --- |
| Top | Trickshot when available (above Smash on narrow layouts) | Jump smash |
| Bottom | Drop | Clear |

Hold a shot button or its keyboard key to build power. Release to lock the power shown around the button. If you keep holding, contact locks the power automatically. The ring fills around the selected shot. Clear slows from 80% to 90% so you can release near the baseline. It takes about 0.7 seconds to reach 90%. Red warns of a net or out fault. Serving uses separate Short and Long controls.

| Shot | Quick tap | Longer hold |
| --- | --- | --- |
| Drop | Only releasing in under 40 ms before contact hits the net | A normal tap clears the tape. Hold longer for more height and depth |
| Clear | Shallow arc to midcourt | Deep clear. Above 90% lands out |
| Smash | Below 32% disguises a drop | Faster, harder smash |
| Drive (keyboard only) | Short and slower | Fast and deep |
| Backhand clear or drive | Below 30% plays a net shot | Longer reach, with the usual clear limit |

[Trickshot and slow-motion replay](models/trick-shot.mp4). Tap **Trickshot** or press **T** to show a jump smash and slice a drop just over the net. Without an arrow the shot goes cross-court. The button appears briefly on reachable high feeds with at least 12 stamina. After an offer, even if skipped, there is an 18-second cooldown. Tapping commits the stroke and hides the button while aim remains adjustable. A trick costs extra stamina and briefly delays the opponent’s reaction. The opponent can still retrieve it.

When **SMASH NOW** appears, press early for a full jump. A later press can trigger a quicker, lower jump. The racket may pass over a low shuttle.

[Compare shot power](models/shot-power.mp4) · [Power ring](models/mobile-power.png)

[Straight and cross-court clears](models/deep-clear.mp4) use a fixed camera. A low pickup close to the tape can rise earlier to keep the whole shuttle in view while preserving the intended landing spot.

[Quick smash](models/quick-smash.mp4) · [High and low feeds](models/smash.mp4) · [Slow-motion jump](models/jump-slow.mp4) · [Slow-motion miss](models/miss-slow.mp4) · [Shuttle trail](models/smash-trail.png)

## Stamina

Both players start each match with 100 stamina. The bars beneath the names turn amber at 50 and red at 25. Sprinting, braking and turning cost more than covering the same distance at a steady jog. Stroke effort depends on power, clear distance, reach, low lunges and backhand rotation. Jumping and landing cost energy even on a feint or missed smash.

Short-term strain builds during intense exchanges. Slowing down after a high clear gives you time to recover. Rest between points relieves strain faster and restores up to 18% of the previous rally's stamina cost, capped at 0.42 points. Between sets both players also recover half their missing stamina. Pausing freezes both systems.

Match fatigue and short-term strain both reduce acceleration, running speed, jump height and shot strength. Below 5 stamina the maximum movement speed drops to about 19% of fresh pace. Smash effort increases quadratically with charge. The visible bar drains more slowly below 55 to keep long games playable. The timing for net faults and overcharged clears stays the same.

Tap the bottle below the score or press E to restore 30 stamina, up to 100. Each drink uses one bottle, even if less than 30 stamina is missing. You cannot drink at full stamina. The initial 1,000 bottles are shared across matches and saved locally on this device.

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

When you serve, choose Short or Long to start each rally. The bot serves automatically about 1.7 seconds after winning a point. Pause freezes its countdown.

The ring shifts from cyan to lime as power builds and stays visible until contact. The white tick on Clear marks 90%, the last safe power level.

Your player moves automatically. Choose one shot per incoming shuttle. You can change your choice before contact. You can press up to 150 ms before the opponent hits or serves. Earlier shot presses are ignored. You lose the point if you miss or let the shuttle land. The service side changes with the server's score.

## Court and defense

The net shadow marks the boundary between the two halves. A white ring marks first contact on the far side. Points are decided at first contact, before the cork bounces and slides to rest. The scoreboard updates without a popup. The shuttle is rendered at 1.29 times its physical size with up to 1.28 times additional magnification on small screens.

[Far-side landing](models/landing-far.png) · [Near-side landing](models/landing-near.png) · [Defending three smash directions](models/defense.mp4)

[Slow-motion smash and defense](models/smash-impact.mp4)

The opponent uses your position and movement to pick between a body smash and the open court. A short lift invites a steeper attack. On a block, incoming speed affects the racket recoil, shuttle turnover, return speed and depth.

To defend a smash, press Drop for a soft block or Clear to lift as the opponent strikes. Your player moves into position automatically, but you must choose a shot. The defender needs 60 ms to prepare the racket and must meet the shuttle in front before it falls too low. Before launching a smash, the bot checks for a reachable interception using the defender's position, momentum and stamina. The flight stays fixed after launch.

After a lift or long serve, the opponent recovers toward the line of attack. Reaction time, movement speed and shuttle position determine the interception point. A stretched defender may block short or lift. A balanced defender can counter with a drive.

The opponent tracks how often you lift after defending a smash and adjusts its recovery depth during the match. A return beyond 5.45 m after a smash prompts a change of pace. Shorter lifts can invite another jump if the opponent can get behind the shuttle, brake and prepare in time. The opponent weighs drops, drives and clears using your position, momentum and its own stamina.

## Venues and supporters

[Preview the four courts and crowd reactions](models/venues.mp4). A new match picks one of 100 seating layouts and a red court with navy, violet, teal or graphite surrounds. Both remain fixed between sets. The opponent wears gold for contrast.

The crowd uses 100 character designs with five poses each. Supporters applaud a won point or react quietly to a lost point. The game sound toggle covers both reactions.

Applause uses excerpts from [BigSoundBank #3518](https://bigsoundbank.com/applause-from-40-people-2-s3518.html) (CC0). The shorter reaction adapts [awww 01.wav by tim.kahn](https://freesound.org/people/tim.kahn/sounds/336998/) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), with trimming, pitch changes, filtering and reflections. [Credits](assets/CREDITS.txt) are bundled with the game.

## Court audio

[Listen to eight shots](models/court-sounds.wav). Each pair goes from soft to strong, starting with backhand flicks, then scoops, smashes and finally short and deep clears.

The 20 stroke clips use four real racket contacts recorded by Joseph Sardin for [BigSoundBank #0537](https://bigsoundbank.com/badminton-volant-sur-raquette-s0537.html) (CC0). The sound design adds string resonance, racket air movement and stereo hall reflections with a diffuse tail. To regenerate the bank and preview, install NumPy and SciPy and run `python3 tool/court_audio.py /path/to/0537.wav` with the original [48 kHz WAV](https://bigsoundbank.com/UPLOAD/bwf-en/0537.wav).

`lib/court_audio.dart` preloads the clips and alternates two takes per sound. It selects a sound at contact using the resolved shot, contact height, backhand stance, effort and landing depth.

## Implementation

- `lib/match.dart` handles movement in meters, opponent decisions and scoring. `lib/flight.dart` approximates gravity and speed-dependent drag. After contact, the cork turns toward the new velocity.
- `lib/camera.dart` projects world coordinates onto the screen. The camera stays fixed throughout rallies. The singles court measures 5.18 m by 13.4 m inside the doubles sidelines. `lib/arena.dart` paints the scene on a Flutter canvas.
- `lib/main.dart` handles frame updates, keyboard input and sound. `lib/match_controls.dart` provides shared touch and mouse controls.
- `lib/equipment.dart` defines grip distance, shuttle release and contact. Both players serve right-handed and aim diagonally across the court.

The current version uses continuous lateral aim and adjusts trajectories to clear the net. Underpowered drops hit the net and overcharged clears land out. Service faults are not simulated. The clips from `tool/render_match.dart` use scripted shot choices and omit the score overlay. The 60 fps export does not measure performance on a phone.

## 3D players

Open **Pause → View players in 3D**. Choose Minh or Khoa, drag sideways to rotate and tap the magnifier to switch between full-body and close-up views.

Both fictional players use `lib/model.dart`. The viewer uses a detailed mesh. Matches use a lighter mesh with articulated limbs. `lib/mesh_view.dart` projects vertices, computes lighting and sorts triangles by depth using reusable buffers. Intersecting surfaces may show jagged edges.

![Minh and Khoa](models/preview.png)

The face, ears, neck and limbs use adapted MakeHuman geometry. See [sources and regeneration instructions](models/SOURCES.md). The GLB files in `models/` are static meshes with vertex colors and no skeleton or animation clips. Run `dart tool/export.dart` to regenerate them. On macOS, run `dart tool/preview.dart` followed by `sips -s format png /tmp/rally-model.bmp --out models/preview.png` to render multiple angles.

## Stroke animation

[Backhand in a rally](models/backhand-match.mp4) · [Slow motion from three angles](models/backhand.mp4)

The upper row shows a deep backhand clear. The lower row shows a low backhand pickup. Use `dart tool/sequence.dart video backhand` as the frame source to render this comparison.

`lib/motion.dart` computes poses relative to the moment of contact. Two-bone inverse kinematics positions the elbows and knees. The hips, shoulders, balancing arm and jump height change throughout each stroke. The animation is procedural.

[Slow-motion smashes and drops from three angles](models/strokes.mp4) · [Key poses](models/motion.png) · [Court scale](models/scale.png) · [Service stance](models/serve.png) · [Slow-motion serve](models/serve.mp4)

The pose clips use illustrative shuttle paths and the same pose functions as the game. Add `court` to the arguments of `tool/sequence.dart` to use the lighter match mesh. The full-court scale image omits controls, spectators and shadows.

```sh
dart tool/sequence.dart video | ffmpeg -y -f rawvideo -pix_fmt rgb24 -s 1200x800 -r 30 -i - -c:v libx264 -pix_fmt yuv420p -crf 16 -movflags +faststart models/strokes.mp4
```
