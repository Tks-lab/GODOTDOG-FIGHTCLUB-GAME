# Setup progress

Resume rule: read this file first, continue at the first unchecked item, tick items as they are verified.

## Environment (found in step 1)
- Godot: `C:\Users\ASUS\OneDrive\Desktop\Godot_v4.7.1-stable_win64.exe` (4.7.1 stable, not on PATH — call it by full path)
- Node: v24.19.0 (18+ OK)
- Claude Code CLI: 2.1.318
- git: 2.56.0

## Step 1 – Claude Code tools
- [x] Find Godot executable
- [x] Check Node 18+
- [x] `claude mcp add godot --scope project ...` (godot MCP) — written to `.mcp.json`; reviewed: npm `@coding-solo/godot-mcp` 0.1.1, MIT
- [x] `claude plugin marketplace add MindsMaster/godot-claude-code-skills` — was already declared in user settings
- [x] `claude plugin install godot-skills@godot-claude-code-skills --scope project` — in `.claude/settings.json`; reviewed: Markdown skills only, no hooks/executables, MIT, covers Godot 4.4–4.7.2
- Note for step 2: if the godot MCP fails to start on Windows, change `.mcp.json` to `"command": "cmd", "args": ["/c", "npx", "@coding-solo/godot-mcp"]`
- [x] Restart not needed: MCP tools and plugin loaded in the same session

## Step 2 – Check after restart
- [x] godot MCP tools loaded
- [x] godot-skills plugin loaded
- [x] `godot --version` confirmed, addon versions chosen to match

## Step 3 – Project skeleton
- [x] project.godot (640x360, integer scaling, nearest filtering, 32 px sprites)
- [x] Folders: scenes/, scripts/, data/dogs/, assets/sprites/, assets/tiles/, assets/ui/, assets/audio/sfx/, assets/audio/music/, assets/fonts/, assets/inbox/, tests/
- [x] `git init` + Godot .gitignore

## Step 4 – Addons (res://addons/)
- [x] Dialogue Manager
- [x] LimboAI (GDExtension)
- [x] Aseprite Wizard
- [x] GUT
- [x] Kenney Interface Sounds
- [x] Kenney Impact Sounds (original repo 404; used Boyquotes fork, CC0)
- [x] Editor plugins enabled in project.godot
- [x] Headless run clean (no errors)

## Step 5 – Assets
- [x] Direct downloads attempted: OpenGameArt and Google Fonts done; Kenney packs need a browser click, so they are on the checklist
- [x] assets/DOWNLOAD_CHECKLIST.md written for browser-only downloads (itch.io)
- [x] 48-dogs portraits flagged as AI-generated

## Step 6 – CREDITS.md
- [x] Every addon and asset listed with author, link, license, attribution flag

## Step 7 – CLAUDE.md
- [x] Rules file written

## Step 8 – First playable slice
- [x] Autoload GameState
- [x] DogData Resource + 3 sample .tres dogs
- [x] Main menu → Kennel scene with dog table
- [x] Runs clean via godot MCP
- [x] Commit "Project setup"

## Finish
- [x] Summary + next prompt for the weekly loop

## After setup
- [x] All checklist assets downloaded and sorted (except SuloSounds 100 songs: unavailable)
- [x] Kennel uses the Kenney Pixel UI theme (`assets/ui/game_theme.tres`) and m5x7
- [x] Week loop: WeekClock + Economy (pure, tested), wired into GameState and the kennel
- [x] Screens checked visually (docs/screens_week_loop.png)
- [x] Intro (Lova, 2040, Annual Championship)
- [x] 15 breeds, three weight classes, HP/Damage/Stamina/Speed
- [x] Per-breed sprites and head icons (tools/generate_breed_sprites.gd)
- [x] Fight sim with Tank/Biter/Speedster rules; breeds balanced by simulation
- [x] Fight night: card, betting with bookie odds, animated arena, hype, purses, XP and levels, injuries
- [x] Market: buy and sell, weekly stock, kennel capacity
- [x] Arena and backdrop art (tools/generate_arena_art.gd), music, sound, credits screen
- [x] Interface redesign: own dark theme and icons (`tools/generate_ui_art.gd`), top bar with week tracker, dogs in stalls (`DogTile`), market listings with price tags, fight-night face-off with a tale of the tape, illustrated intro
- [x] Random events: 11 events (bookie, rivals, kennel), grudge matches, tips, loans, strays. The police and heat system was removed on request.
- [x] Round arena: the square ring is now a round pit (`arena_pit.png`, `arena_pit_front.png`), on the fight card too
- [x] Live kennel yard: dogs wander, staff (vet, coach, cook) stand at their stations, click to pet, treat, check up, drill and feed (`KennelCare`, `StaffData`, `YardActor`, `StaffPopup`)
- [x] Real-time fights: `FightSim` is a fixed-tick live sim (movement, wind-ups, dodges, blocks, knockdowns, 60-second bell); the arena runs it live with a walk-in through the gates, overhead health bars and corner shouts (Press / Steady / Cover up); `GameState.start_bout` / `finish_bout`; breeds rebalanced
- [x] Decline buttons (the fight-night invitation in the kennel, single bouts on the card) and a Pause toggle in the arena
- [x] 2D fights: dogs move across and up and down the round pit, circle each other, bite from angles and can swap sides (`FightSim.pos`, `facing`, `bearing`); the arena draws them by depth; breeds rebalanced
- [x] Save and autosave: `SaveGame` resource in `user://savegame.tres`, Continue on the main menu, New Game asks before replacing a save, the kennel's Menu button keeps the run
- [x] Debt no longer blocks the game: event choices that cost nothing stay open with no money, and the scripted `in_the_red` event offers a bailout from the house, a sale, or carrying on
- [x] Longer runs and even early fights: rivals matched to your dogs' levels (`Matchmaker`), rookie rivals in the first weeks, purses that grow with the rival's level, cheaper food and coaching, a bigger loser's share, faster recovery; measured with `tools/economy_stats.gd`
- [ ] Kennel upgrades, breeding, hiring and levelling staff, Annual Championship
