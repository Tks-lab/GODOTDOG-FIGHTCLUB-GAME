# Underdog Fight Club (working title)

Rules for every session in this project.

## The game
- 2D management/tycoon game inspired by Domina (gladiator school manager), with dogs in an underground fight club.
- **Theme:** anthropomorphic dog fighters. The dogs are boxers and wrestlers who choose to fight. Cartoon pixel art. **No blood, no gore, no animal cruelty** — injuries are sprains, bruises, black eyes, bandages.
- **View:** side-view arena, like Domina. The arena is a **round pit** (an ellipse in side view) with a low padded wall, a gate and a runway at each end (blue corner on the left, red on the right), two tiers of crowd and the bookie's box above. Borrow Domina's structure, never its art.
- **Premise (shown in the intro, `scenes/intro.tscn`):** the year is 2040. The player is **Lova**, who runs a kennel in the underground fight scene. Goal: build the best kennel and win the **Annual Championship** by winning battles, breeding fighters, buying upgrades and earning experience.
- **Core loop:** kennel management → weekly timer with 1x/2x/4x speed → training, food and vet costs → fight card every 7 days → real-time fights you watch and shout orders into, with betting and a crowd-hype meter → random events (bookies, rivals, kennel life). Autosave.

## Art rules
- 32 px sprites. Base resolution 640x360, `viewport` stretch, integer scaling.
- Nearest-neighbour filtering everywhere (project default is set; never enable filtering or mipmaps on pixel art).
- Snap to whole pixels. No rotation or non-integer scaling of sprites.
- Fonts: m5x7 is the project default; use it only at 16, 32 or 48. Pixelify Sans and Kenney Future are available for titles. No antialiasing.
- UI: everything uses the project theme `assets/ui/game_theme.tres` (our own 9-slices in `assets/ui/club/`). Add new control styles to the theme, not per-node overrides. Use its variations instead of colour overrides: panels `HeaderPanel` / `InsetPanel` / `Chip`; buttons `DarkButton` (secondary and toggles) / `TileButton` / `GhostButton` (invisible click area over a sprite); labels `GoldLabel` / `DimLabel` / `GoodLabel` / `BadLabel` / `BlueLabel` / `RedLabel` / `TitleLabel` / `ChipLabel` / `TagLabel` and `GoldTagLabel` (outlined, for name tags over the scenery); bars `GreenBar` / `OrangeBar` / `RedBar` / `BlueBar` / `DayPip` / `FightPip`.

## Folder layout
```
addons/                 third-party plugins (do not edit)
assets/sprites/         characters, portraits; staff/ = generated staff strips
assets/tiles/           tilesets, backgrounds
assets/ui/              the theme; club/ = generated frames, stalls and stages; icons/ = generated icons
assets/audio/sfx/       sound effects
assets/audio/music/     music
assets/fonts/           fonts and their licence files
assets/inbox/           raw downloaded zips (git-ignored)
assets/DOWNLOAD_CHECKLIST.md
data/                   custom Resource classes (*.gd)
data/dogs/              DogData .tres files
data/breeds/            BreedData .tres files (15 breeds, 3 weight classes)
data/events/            EventData .tres files (random events; choices and outcomes are sub-resources)
data/staff/             StaffData .tres files (the vet, the coach and the cook in the yard)
scenes/                 .tscn files
scripts/                node scripts, autoloads, pure logic classes (week_clock.gd, economy.gd, dog_progress.gd, kennel_care.gd)
scripts/fight/          pure fight code: fight_sim.gd, fight_rewards.gd, fight_event.gd, fight_result.gd, bout.gd, matchmaker.gd
scripts/events/         event code: event_picker.gd (pure), event_catalog.gd, active_event.gd
scripts/ui/             reusable UI scripts (top_bar.gd, dog_tile.gd, dog_card.gd, tape_row.gd, stat_bar.gd, event_popup.gd, yard_actor.gd, staff_popup.gd); scenes in scenes/ui/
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
main_menu -> (New Game) intro -> kennel, or (Continue) straight to the kennel; kennel <-> market / breed_guide (random events pop up over the kennel during the week); on day 7: kennel -> fight_card <-> arena -> kennel (next week). Credits from the main menu.
- Fights are live. `GameState.start_bout(bout)` returns a running `FightSim`; `scenes/arena.tscn` steps it every frame and draws it; `GameState.finish_bout(bout, result)` applies the outcome (money, record, XP, condition, injuries) when it ends. `resolve_bout()` does all of it at once without the arena (tests, skipped bouts). Never put game rules in the arena. See "Fights".
- Every management screen starts with the `TopBar` scene (set `title`); it shows dogs, cash, the date and the week tracker by itself.
- Show a dog in full with the `DogCard` scene (`show_dog` / `show_breed`) and in a list with `DogTile` (`show_dog(dog, status, price, affordable)` / `show_empty(text)`; it is a toggle button, the screen decides which one is pressed). Get animations from `DogSprites.frames_for(breed)`.
- **The kennel is a live yard, not a list.** `scenes/kennel.tscn` shows `kennel_yard.png` with one `YardActor` (`scenes/ui/yard_actor.tscn`) per owned dog, wandering three floor lanes, and one per member of staff at their station. `scripts/kennel.gd` adds and removes actors on `dogs_changed`; never go back to pens or a table. Clicking a dog opens its `DogCard` with Pet and Treat; clicking staff opens `StaffPopup` (`scenes/ui/staff_popup.tscn`).
- Sound goes through the `Audio` autoload (`play`, `play_music`, `play_ambience`). Every button clicks automatically.

## Fights
- `FightSim` (pure, `scripts/fight/fight_sim.gd`) is a **real-time** sim in fixed 0.05 s ticks: two dogs on the floor of the round pit close in, circle each other, wind up, bite, dodge, block, get knocked back, back off to breathe, go down and get up.
- **The floor is 2D.** `pos[i]` is a `Vector2`: x across the pit (0 to `FLOOR_WIDTH`), y in depth (`-FLOOR_DEPTH` at the far wall to `FLOOR_DEPTH` at the near one), kept inside an ellipse by `FightSim.on_floor()`. Distances are measured on the ground (`gap()`; one pixel of depth counts as `DEPTH_SCALE`). A dog circles to a `bearing` round the other one and can only bite from within `BITE_CONE` of head on. `facing[i]` is 1.0 (right) or -1.0 (left): the dogs can swap sides, so never assume fighter 0 is on the left after the bell. One fight lasts until a knockout or the 60-second bell (then the judges decide). There are no rounds.
- The same seed gives the same fight at any frame rate: `advance(delta)` runs whole ticks and returns each `FightEvent` once; `run_to_end()` finishes it; `FightSim.simulate(a, b, rng)` is the instant version the bookie and the balance tool use.
- The arena reads `pos` / `drawn_pos(i)`, `facing`, `state`, `stance`, `hp`, `energy`, `hype`, `seconds_left()` to draw, and plays sounds, numbers and commentary from the events. A dog's paws are at `FLOOR_ORIGIN + sim pos`; the dog nearer the front is drawn over the other (`z_index`), and both go under `PitFront`.
- **Corner shouts:** `sim.order(index, stance)` with `Stance.PRESS` / `STEADY` / `GUARD` (`AUTO` = the dog decides). A dog obeys after a delay set by its loyalty (`OBEY_SLOWEST` to `OBEY_FASTEST`). Only the player's dog (index 0, the blue corner; it starts on the left) gets orders.
- A fight in the arena goes: walk in through the gates → bark → bell → fight → winner cheers → result panel. Skip ends it at once with the same rules. The Pause toggle (P) freezes the arena without touching the sim; shouts given while paused are obeyed when it carries on.
- **Declining:** `GameState.decline_bout(bout)` turns one bout down (nothing won or lost, the dog is free again; the card shows it as OFF) and `decline_fight_night()` turns the whole night down from the day-7 popup and starts the next week. Use `bout.is_open()` (not fought, not declined) to ask whether a bout can still be fought.
- After any change to `FightSim`: run `tools/fight_stats.gd` (aim for fights of about 30 seconds, roughly three bites in four landing), then `tools/balance_breeds.gd -- --apply`, then the tests.

## Saving
- One save, a `SaveGame` resource (`data/save_game.gd`) written to `user://savegame.tres` by `GameState.save_game()` and read by `load_game()`. Dogs are saved whole; lists that point at kennel dogs (benched, petted, grudges...) are saved as positions in `owned_dogs`. Add a field to `SaveGame`, `save_game()` and `load_game()` together, with a test in `tests/test_save_game.gd`; bump `SaveGame.VERSION` if old saves would load wrongly.
- **Autosave** (`GameState.autosave()`) runs at the end of every day, when a week starts, when an event is closed, after buying or selling, when the kennel screen is left and when the window closes. It only writes when `autosave_enabled` is true, and only the main menu switches that on (New Game, Continue), so tests and tools never touch the player's save. Scripts that walk through the menu set `GameState.save_path` to their own file first.
- Nothing is saved in the middle of an event or a fight card (`can_save()`). The save taken as day 7 begins is from before the card is drawn up: loading it draws the same card again, so closing the game during fight night brings the run back at the start of that night.
- The main menu shows **Continue** (with `save_summary()`) when there is a save; New Game then asks before replacing it. The kennel's Menu button saves and goes back to the menu; it does not end the run.

## Money, matchmaking and debt
- Costs are in `Economy`, purses in `FightRewards`, who you are matched against in `Matchmaker` (all pure, all tested). After changing any of them run `tools/economy_stats.gd`: with its plain strategy (no bets, no care, no shopping) the median run should grow slowly and almost no run should go into the red.
- **Rivals are matched to your dogs, not to the calendar.** Each bout on the card is made for one of your dogs in that class (best first) and its rival is that dog's level, give or take one (`Matchmaker.rival_level`). The first weeks (`Matchmaker.ROOKIE_SCALE`) are against level 1 rookies with slightly lower stats. A tougher rival pays more (`FightRewards.PURSE_PER_LEVEL`); show a bout's purse with `GameState.listed_purse(bout)`.
- Dogs recover `DAILY_RECOVERY` condition a day, which covers the worst a fight can cost in a week. Do not lower it without checking `economy_stats.gd`: tired dogs losing more and more is the spiral that used to end runs.
- **Debt never blocks the game.** Money may go below zero. A choice in an event only needs money if it costs money (`GameState.can_choose`). While the kennel is in debt the scripted event `in_the_red` starts once a week: fight for the house (`EventOutcome.Special.BAILOUT`: debt cleared, a little cash, the house keeps half of that week's purses through `purse_share`; at most once every `BAILOUT_GAP_WEEKS`), sell a dog, or carry on. There is no game over.

## Care and staff
- Rules and prices are in the pure class `KennelCare` (tests in `tests/test_kennel_care.gd`): pat (free, loyalty), treat, vet check-up (injuries and condition), coach drill (one stat up, condition down), steak night (all dogs).
- `GameState` rations them: `pet_dog` / `give_treat` once a dog a day (reset in `_pay_for_day()`), `checkup_dog` / `train_dog(dog, stat)` once a dog a week and `serve_feast` once a week (reset in `_reset_week_effects()`). Each has a `can_*` twin; UI greys buttons with those. `dog_cared(dog, care)` drives the emotes in the yard.
- Staff are `StaffData` resources in `data/staff/` (role, station, greeting), listed in `StaffCatalog.STAFF_PATHS`. They are dogs in hats: `tools/generate_staff_sprites.gd` builds their strips from breed sheets. To add one: a row in that tool's `STAFF` table, a `.tres`, a path in the catalog, and a role branch in `staff_popup.gd`.
- Scripts run with `-s` (smoke test, screenshots) load before the autoloads exist, so they cannot name `StaffPopup` as a type (its script connects to `GameState` signals and fails to compile there). Type that node as `Control` and reach its parts with `get_node`.

## Random events
- Events with `scripted = true` are never drawn at random; the game starts them itself (`in_the_red`, see "Money, matchmaking and debt").
- An event is an `EventData` resource in `data/events/` with two or three `EventChoice`s, each leading to an `EventOutcome` (and a `fail_outcome` when it is a gamble). To add one: write the `.tres`, add its path to `EventCatalog.EVENT_PATHS`, run the tests.
- Text can use `{dog}`, `{breed}`, `{rival}` and `{amount}`. Set `needs_dog` / `needs_rival` / `needs_kennel_space` to match.
- `EventPicker` (pure) decides which event fits: week, money, kennel size, no repeats within 6 events. At most 2 events a week, never on fight day.
- `GameState` owns the flow: `event_triggered` pauses the clock, `choose_event_option(i)` applies the outcome, `close_event()` resumes. The popup (`scenes/ui/event_popup.tscn`) only shows it.
- Outcomes that last the week (`odds_boost`, `benched_dogs`, `grudges`) reset in `finish_fight_card()`.
- Tests switch events off with `GameState.events_enabled = false` and call `GameState.trigger_event(id)` when they want one.
- Tone: cartoon and dry. Tips, loans, grudges and vet visits; nobody gets hurt on purpose.
- There is **no police or heat system**. It was removed on request (2 Dec 2026); do not add police events, a heat meter or arena shutdowns back.

## Tools
Run with `godot --headless --path . -s tools/<name>.gd`, then `--import`:
- `generate_breed_sprites.gd` builds the 15 breed sprite sheets and head icons from the Pixel Dogs pack by Benvictus. Edit its `BREEDS` table to change a breed's look.
- `generate_arena_art.gd` draws the arena (the wall with the bookie's box and corner banners, two crowd rows and the tier between them, the round pit with its gates and runways, and the front half of the pit wall that goes over the fighters), the sewer-wall and club-wall (menu and intro) backdrops, and the kennel yard with its vet corner, pens, kitchen and gym. All backdrop art is procedural; change it there, not by hand. The pit is sized around the fighters' floor in `scripts/arena.gd` (`FLOOR_ORIGIN`) and `FightSim.FLOOR_WIDTH` / `FLOOR_DEPTH`; keep them in step (the whole sim floor has to sit on the part of the pit floor the front wall does not cover).
- `generate_staff_sprites.gd` puts hats on three breed sheets to make the staff. Run it after `generate_breed_sprites.gd`.
- `balance_breeds.gd` (add `-- --apply` to save) levels win rates inside each weight class. Run it after any change to `FightSim` or to breed stats.
- `fight_stats.gd` reports knockout share, fight length in seconds, bites per fight and how many land, knockdowns and hype.
- `economy_stats.gd` (options `-- --runs=N --weeks=N`) plays whole runs with a plain strategy and reports money by week, how many runs are in the red and the share of fights won.
- `generate_ui_art.gd` draws the whole interface: theme 9-slices, dog stalls and the face-off stage (a round pit, like the arena) in `assets/ui/club/`, event and HUD icons in `assets/ui/icons/`.

## Art direction
- Palette: near-black purple walls (#191720 to #332f3f), dark panels (#23212d) with a bevelled edge and gold rivets, gold (#fac84b) for titles and anything important, blue and red for the two corners of the pit, green for money.
- No screen should look like a spreadsheet. Show dogs as animated sprites in a scene (the yard, a stall, the pit), not as table rows; give every number an icon or a bar; fill spare space with scenery, not blank panel.
- The gold button is for the one main action on a screen (New Game, Market, Buy, FIGHT!); everything else is a `DarkButton`.
- Dogs are always shown at 2x (3x on the main menu and in the intro) with paws on a floor line; never float a dog sprite.
- New backdrops come from `generate_arena_art.gd` so everything stays in one palette. Third-party tilesets in `assets/tiles/` are top-down and are not used in the side-view screens.

## Build order
data → kennel UI → week loop → fight sim → fight visuals → events → save/load.

Done so far: `DogData`, `GameState`, main menu, kennel table, week loop (`WeekClock`, `Economy`, pause/1x/2x/4x, daily food and weekly upkeep, placeholder fight-card popup on day 7). Intro screen (menu → intro → kennel). 15 breeds with weight classes, per-breed sprites and a breed guide. Fight sim with styles, balanced by simulation. Fight night (card, betting, animated arena, hype, purses, XP and levels, injuries). Market (buy and sell, weekly stock, kennel capacity 6). Music and sound. Credits screen. Random events (11 random events: bookie, rival kennels, kennel life; plus the scripted `in_the_red`). Interface redesign (dark club theme, generated art). Round arena pit. Live kennel yard with staff (vet, coach, cook) and care (pat, treat, check-up, drills, steak night). Real-time fights (live `FightSim`, walk-in through the gates, corner shouts, 60-second bell). Declining bouts and pausing fights. 2D movement in the pit (dogs circle, bite from angles, swap sides). Save and autosave with Continue on the main menu. Level-matched rivals, rookie weeks, cheaper upkeep and the "in the red" bailout. Still to design: kennel upgrades, breeding, hiring and levelling staff, the Annual Championship.
