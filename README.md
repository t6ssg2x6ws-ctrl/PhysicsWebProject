# Wizarding Castle 3D

A realistic 3D Harry Potter-inspired castle prototype built with **Godot 4.7** (Forward+ renderer). Explore two connected chambers, find a way through the enchanted locking door, and complete a Reparo restoration mission.

## Features

- Two connected, fully decorated chambers: the Antechamber and the Relic Chamber
- First-person player controller with mouse look, sprinting, and jumping
- Enchanted door that unlocks when you interact with the mission lectern
- Reparo repair mission at a workbench, tracked by an in-game HUD
- Lumos-style handheld light with flickering candle and sconce lighting
- Hand-authored PBR materials and textures for stone, wood, iron, brass, carpet, and parchment
- Pause menu and mouse-capture handling

## Requirements

- [Godot 4.7](https://godotengine.org/) or newer with the Forward+ renderer
- No external dependencies or build step

## Run it

```bash
git clone https://github.com/t6ssg2x6ws-ctrl/PhysicsWebProject.git
cd PhysicsWebProject
```

Open `project.godot` in the Godot editor, then press <kbd>F5</kbd> (or click **Run Project**).

## Controls

| Action | Input |
| --- | --- |
| Move | <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> / arrow keys |
| Look | Mouse |
| Jump | <kbd>Space</kbd> |
| Sprint | <kbd>Shift</kbd> |
| Interact | <kbd>E</kbd> |
| Lumos | <kbd>F</kbd> |
| Pause | <kbd>Esc</kbd> |
| Show or hide the exploration controls | <kbd>H</kbd> |

The exploration controls scroll opens for the first 10 seconds. After it collapses, press **H** or click **Show Controls** when the cursor is available. A manually reopened guide stays open until you close it.

## Game 1 · Dumbledore's Triple Wand Trial

Run the project with **F5**. In the Gryffindor Chamber, read all three voltage cores before pressing **E** at the wand console. Press **Begin Trial** to start the clock. Drag a physical knob left or right, scroll over it, or select it with **1–3** and adjust it with the arrow keys. When all three wands glow at once, the time and score are recorded for the playthrough. Press **Continue** to return to first-person view and open the door toward Snape's Memory Trial. Use **E** at the console later to view the record.

The common room starts dim. Press **F** to use Lumos while exploring the wallpapered lounge and reading the obelisks. Calibrating all three wands lights the hearth, sconces, chandelier, and floating candles for the rest of the playthrough. Once Game 1 is complete, finish sorting and accept your house before selecting **Restart Full Game** in the pause menu to play again.

The room rolls three different targets between 0.5 V and 4.5 V in 0.1 V increments. Two voltage cores show the value directly. The remaining core shows an addition, subtraction, division, or percentage to solve. Match each core's **Moon**, **Star**, or **Diamond** symbol to the same symbol on the console. The targets and clues stay fixed throughout the playthrough, including after completion. In the Godot Inspector, select **StationWandTrial** in `scenes/props/station_wand_trial.tscn` to edit **Tolerance Volts** (default ±0.15 V) or the provisional **Score Benchmarks** (20 s fast, 90 s slow). The slow value must exceed the fast value, or scoring uses those defaults. An optional **Calibration Sound** accepts a local `AudioStream`.

The trial uses Godot's monotonic clock, including time paused during an attempt. The HUD shows whole seconds, while scoring uses the full elapsed time. Scores decrease linearly from 100 at the fast benchmark to 0 at the slow benchmark. Time beyond the slow benchmark does not end the trial.

Other gameplay systems can listen to `GameManager.wand_trial_result_accepted(result)` when the player presses **Continue** for the first time, or retrieve a copy from `GameManager.get_wand_trial_result()` as soon as the trial finishes. The result stores `game_id` (`triple_wand_trial`), `completed`, `completion_time_seconds`, `performance_score`, and the four `*_points` fields. Its contributions are 40% Gryffindor, 20% Slytherin, 15% Ravenclaw, and 25% Hufflepuff. The record lives in the current playthrough and clears on a full game restart.

Run the Game 1 integration checks from the project root with Godot on your path:

```bash
godot --headless --path . res://tests/triple_wand_test.tscn
```

## Audio

| File in `assets/audio/` | Used for |
| --- | --- |
| `bgm_echoes_of_time.mp3` | Background music. Loops for the whole game through the `MusicManager` autoload (`scripts/autoload/music_manager.gd`), so it survives scene changes and restarts and keeps playing in the pause menu. It ducks under the Sorting Hat's voice. |
| `hat_welcome.mp3` | The Sorting Hat's welcome in the briefing tunnel. It plays once, after the Serpent Gate seals and the player reaches the hat, before Game 1 starts (`scripts/tunnel_sorting_hat.gd`). |
| `door_open.mp3` | Every door opening (Serpent Gate, chamber doors, Sorting Chamber doors). `SoundFX` in `scripts/audio/sound_fx.gd` serves it under the `door_open` key and falls back to the synthesized creak if the file is missing. |
| `hat_<house>.mp3` | The Sorting Hat's house announcement. |

Tune the music level with `MUSIC_VOLUME_DB` and `DUCKED_VOLUME_DB` in `music_manager.gd`. After adding new audio files, open the project in the Godot editor once so it imports them.

## UI typography and popups

New Godot UI controls inherit the shared readable serif from `assets/materials/wizard_ui_theme.tres`. Give popup warnings and titles the largest type, make the next action prominent, and keep supporting copy smaller but readable. Use high-contrast colors as a second cue alongside size, with burgundy for critical headings and dark ink for details on parchment. For new 3D signs, assign `assets/materials/wizard_serif.tres` to the `Label3D` font. Use `assets/materials/scroll_frame.tres` as the panel style for new prompts, notices, and dialogs.

## Project layout

```text
project.godot          Project configuration, input map, autoloads
scenes/main.tscn       Main scene
scenes/player/         First-person player
scenes/rooms/          Antechamber and Relic Chamber
scenes/props/          Door, lectern, workbench, quest item, candles, sconces
scenes/ui/             HUD and menus
scripts/               Game manager, player, interaction, and mission logic
assets/materials/      PBR materials
assets/textures/       Albedo, normal, and roughness maps
```

## Certificate email

**Save ID Card** asks for an email address and sends the personalized ID card as a PNG certificate. The confirmation and **Enter Hogwarts** appear after the mailer reports success. The card portrait opens the character customizer.

1. In Google Apps Script, open **Wizard ID Mailer** while signed in as `chamberofsecretcodes.id@gmail.com`. Add a script file with the contents of [WizardIdMailer.gs](mailer/WizardIdMailer.gs). The existing `sendTestEmail` function can stay in its own file.
2. Deploy the script as a **Web app** that executes as the project account and allows **Anyone** to access it so players can submit without a Google login. Authorize the app to send email and see the project account's email address, which the mailer checks before sending. See [Google's web app deployment guide](https://developers.google.com/apps-script/guides/web).
3. Set `certificate_mailer/endpoint` in [project.godot](project.godot) to the deployment URL ending in `/exec`. Test from the exported web game in a signed-out browser and check the attachment in the recipient's inbox.

The deployment is subject to the project account's [Apps Script email quota](https://developers.google.com/apps-script/guides/services/quotas). The game sends the entered email address and the rendered card to the mailer.
