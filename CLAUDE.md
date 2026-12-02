# Underdog Fight Club (working title)

Rules for every session in this project.

## The game
- 2D management/tycoon game inspired by Domina (gladiator school manager), with dogs in an underground fight club.
- **Theme:** anthropomorphic dog fighters. The dogs are boxers and wrestlers who choose to fight. Cartoon pixel art. **No blood, no gore, no animal cruelty** — injuries are sprains, bruises, black eyes, bandages.
- **View:** side-view arena, like Domina.
- **Premise (shown in the intro, `scenes/intro.tscn`):** the year is 2040. The player is **Lova**, who runs a kennel in the underground fight scene. Goal: build the best kennel and win the **Annual Championship** by winning battles, breeding fighters, buying upgrades and earning experience.
- **Core loop:** kennel management → weekly timer with 1x/2x/4x speed → training, food and vet costs → fight card every 7 days → auto-resolved fights with betting and a crowd-hype meter → random events (bookies, rivals, police heat). Autosave.

## Art rules
- 32 px sprites. Base resolution 640x360, `viewport` stretch, integer scaling.
- Nearest-neighbour filtering everywhere (project default is set; never enable filtering or mipmaps on pixel art).
- Snap to whole pixels. No rotation or non-integer scaling of sprites.
- Fonts: m5x7 is the project default; use it only at 16, 32 or 48. Pixelify Sans and Kenney Future are available for titles. No antialiasing.
- UI: everything uses the project theme `assets/ui/game_theme.tres` (Kenney Pixel UI Pack 9-slices). Add new control styles to the theme, not per-node overrides.

## Folder layout
```
addons/                 third-party plugins (do not edit)
assets/sprites/         characters, portraits
assets/tiles/           tilesets, backgrounds
assets/ui/              UI art and themes
assets/audio/sfx/       sound effects
assets/audio/music/     music
assets/fonts/           fonts and their licence files
assets/inbox/           raw downloaded zips (git-ignored)
assets/DOWNLOAD_CHECKLIST.md
data/                   custom Resource classes (*.gd)
data/dogs/              DogData .tres files
data/breeds/            BreedData .tres files (15 breeds, 3 weight classes)
data/events/            EventData .tres files (random events; choices and outcomes are sub-resources)
scenes/                 .tscn files
scripts/                node scripts, autoloads, pure logic classes (week_clock.gd, economy.gd, dog_progress.gd)
scripts/fight/          pure fight code: fight_sim.gd, fight_rewards.gd, fight_event.gd, fight_result.gd, bout.gd
scripts/events/         event code: event_picker.gd (pure), event_catalog.gd, active_event.gd
scripts/ui/             reusable UI scripts (dog_card.gd, stat_bar.gd, event_popup.gd); scenes in scenes/ui/
shaders/                .gdshader files
tools/                  art and balance pipelines run from the command line (see "Tools")
docs/                   BREEDS.md (breed research and balance method), screenshots (ignored by Godot)
tests/                  GUT tests (test_*.gd) and smoke scripts
CREDITS.md              every addon and asset
```

## Code rules
- **Use static typing everywhere**: every variable, parameter, return type, and typed `Array[T]` / `Dictionary[K, V]`. `untyped_declaration` is a warning in this project; leave none.
- **Game data lives in custom Resource classes in `data/`** (like `DogData`), with instances as `.tres` files. No JSON for game data. Duplicate a resource before mutating it at runtime.
- **Economy and fight math go in pure GDScript classes** (`extends RefCounted`, no nodes, no autoload access, RNG passed in) **with GUT tests in `tests/`. Run the tests after changing them.**
- **Use the godot MCP to run the project and check for errors after every change.** Fix every error and warning before moving on.
- **Every new asset goes in `CREDITS.md`** with author, link, licence, and whether attribution is required.
- Global state goes through the `GameState` autoload and its signals; UI listens to signals instead of polling.
- Build scenes as `.tscn` files, not in code. Use `%UniqueName` for node references.
- Check for a built-in node or setting before writing a system (the `godot-skills` plugin skills cover this).

## Commands
Godot is not on PATH. Executable: `C:\Users\ASUS\OneDrive\Desktop\Godot_v4.7.1-stable_win64.exe` (4.7.1 stable). Below, `godot` means that path.
- After adding a `class_name`, asset, autoload or input action: `godot --headless --path . --import`
- Unit tests: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gexit` (config in `.gutconfig.json`)
- Smoke test: `godot --headless --path . -s tests/smoke_kennel.gd`
- Screenshots for a visual check (opens a window briefly): `godot --path . -s tests/screenshot_screens.gd -- <output_dir>`, then look at the PNGs.
- The first `--import` after adding assets prints "No loader found" errors for files not imported yet; run it twice and judge the second run.
- A run only passes if the exit code is 0 **and** the output has no `ERROR`, `SCRIPT ERROR` or `Parse Error` lines.

## "sort inbox"
When the user says **sort inbox**: unzip everything in `assets/inbox/` (each archive into its own temp folder), move files into the right asset folders with clean lowercase snake_case names, run `--import` and confirm pixel-art import settings (no filter, no mipmaps, lossless), tick the item in `assets/DOWNLOAD_CHECKLIST.md`, and update `CREDITS.md` (status and licence read from the files in the zip).

## Dogs and breeds
- Combat stats are **HP, Damage, Stamina, Speed** (`DogData.max_hp/damage/stamina/speed`). `health` is condition in percent, not HP.
- Every dog has a `breed: BreedData`. Breeds carry real-world reference figures, a weight class (Middleweight / Heavyweight / Super Heavyweight) and balanced base stats. Dogs only fight inside their weight class.
- Make new dogs with `DogFactory.create(breed, name, rng)`; look breeds up with `BreedCatalog`.
- Before changing breed numbers, read `docs/BREEDS.md`; keep it in step with the `.tres` files and keep `tests/test_breeds.gd` passing.

## Screens and flow
main_menu -> intro -> kennel <-> market / breed_guide (random events pop up over the kennel during the week); on day 7: kennel -> fight_card <-> arena -> kennel (next week). Credits from the main menu.
- `GameState.resolve_bout()` decides and applies a fight (money, record, XP, condition, injuries, heat). `scenes/arena.tscn` only replays the `FightResult` event log; never put game rules in the arena.
- Show a dog anywhere with the `DogCard` scene (`show_dog` / `show_breed`); get animations from `DogSprites.frames_for(breed)`.
- Sound goes through the `Audio` autoload (`play`, `play_music`, `play_ambience`). Every button clicks automatically.

## Random events
- An event is an `EventData` resource in `data/events/` with two or three `EventChoice`s, each leading to an `EventOutcome` (and a `fail_outcome` when it is a gamble). To add one: write the `.tres`, add its path to `EventCatalog.EVENT_PATHS`, run the tests.
- Text can use `{dog}`, `{breed}`, `{rival}` and `{amount}`. Set `needs_dog` / `needs_rival` / `needs_kennel_space` to match.
- `EventPicker` (pure) decides which event fits: heat, week, money, kennel size, no repeats within 6 events. Police events get likelier as heat rises. At most 2 events a week, never on fight day.
- `GameState` owns the flow: `event_triggered` pauses the clock, `choose_event_option(i)` applies the outcome, `close_event()` resumes. The popup (`scenes/ui/event_popup.tscn`) only shows it.
- Outcomes that last the week (`odds_boost`, `benched_dogs`, `grudges`, `fight_night_cancelled`) reset in `finish_fight_card()`. Heat of 90 or more forces the `police_shutdown` event.
- Tests switch events off with `GameState.events_enabled = false` and call `GameState.trigger_event(id)` when they want one.
- Tone: cartoon and dry. Bribes, fines, grudges and vet visits; nobody gets hurt on purpose.

## Tools
Run with `godot --headless --path . -s tools/<name>.gd`, then `--import`:
- `generate_breed_sprites.gd` builds the 15 breed sprite sheets and head icons from the Pixel Dogs pack by Benvictus. Edit its `BREEDS` table to change a breed's look.
- `generate_arena_art.gd` draws the arena, crowd and sewer-wall backdrops. All backdrop art is procedural; change it there, not by hand.
- `balance_breeds.gd` (add `-- --apply` to save) levels win rates inside each weight class. Run it after any change to `FightSim` or to breed stats.
- `fight_stats.gd` reports knockout share, fight length and hype.
- `generate_ui_icons.gd` draws the event icons in `assets/ui/icons/`.

## Art direction
- Palette: near-black purple walls (#191720 to #332f3f), steel-grey panels, gold (#fac84b) for titles and anything important, red/white/blue for the ring, green for money.
- Dogs are always shown at 2x (3x on the main menu) with paws on a floor line; never float a dog sprite.
- New backdrops come from `generate_arena_art.gd` so everything stays in one palette. Third-party tilesets in `assets/tiles/` are top-down and are not used in the side-view screens.

## Build order
data → kennel UI → week loop → fight sim → fight visuals → events → save/load.

Done so far: `DogData`, `GameState`, main menu, kennel table, week loop (`WeekClock`, `Economy`, pause/1x/2x/4x, daily food and weekly upkeep, placeholder fight-card popup on day 7). Intro screen (menu → intro → kennel). 15 breeds with weight classes, per-breed sprites and a breed guide. Fight sim with styles, balanced by simulation. Fight night (card, betting, animated arena, hype, purses, XP and levels, injuries). Market (buy and sell, weekly stock, kennel capacity 6). Music and sound. Credits screen. Random events (14 events: police, bookie, rival kennels, kennel life; heat now matters). Next: save/load with autosave. Still to design: kennel upgrades, breeding, training choices, the Annual Championship.
