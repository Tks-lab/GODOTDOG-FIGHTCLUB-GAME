extends SceneTree
## Headless smoke test: menu -> New Game -> intro -> kennel -> play a full week.
## Run: godot --headless --path . -s tests/smoke_kennel.gd

const DAY: float = WeekClock.SECONDS_PER_DAY

var _failures: int = 0


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	create_timer(20.0).timeout.connect(quit.bind(2))
	_run()


func _run() -> void:
	await process_frame
	var game_state: Node = root.get_node("GameState")
	var dogs: Array[DogData] = game_state.get("owned_dogs")
	_check(dogs.size() == 3, "GameState starts with 3 dogs")
	_check(game_state.get("money") == 1000, "starting money is 1000")
	_check(game_state.get("paused") == true, "a new game starts paused")

	change_scene_to_file("res://scenes/main_menu.tscn")
	await process_frame
	await process_frame
	var new_game: Button = current_scene.get_node("%NewGameButton") as Button
	_check(new_game != null, "main menu has a New Game button")
	new_game.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "Intro", "New Game opens the intro")
	var intro_text: Label = current_scene.get_node("%IntroText") as Label
	_check(intro_text.text.contains("2040"), "intro page 1 names the year")
	var next_button: Button = current_scene.get_node("%NextButton") as Button
	next_button.pressed.emit()  # finish typing page 1
	next_button.pressed.emit()  # go to page 2
	_check(intro_text.text.contains("Lova") and intro_text.text.contains("$1000"), "intro page 2 names the player and money")
	next_button.pressed.emit()
	next_button.pressed.emit()  # page 3
	_check(intro_text.text.contains("Annual Championship"), "intro page 3 states the goal")
	_check(next_button.text == "Begin", "last page button says Begin")
	next_button.pressed.emit()
	next_button.pressed.emit()  # leave intro
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "Kennel", "intro leads to the kennel")
	_check(game_state.get("year") == 2040, "the game starts in 2040")
	var table: Tree = current_scene.get_node("%DogTable") as Tree
	_check(table != null and table.get_root().get_child_count() == 3, "kennel table lists 3 dogs")
	_check(table.columns == 13, "kennel table has 13 columns")
	_check(table.get_root().get_child(0).get_text(1) == "American Bully", "Brick is an American Bully")
	_check(table.get_root().get_child(0).get_text(0) == "Brick", "first row is Brick")

	# Paused: time must not move.
	game_state.call("advance_time", DAY * 3.0)
	_check(game_state.get("day") == 1, "paused clock stays on day 1")

	# Press 4x, then feed time by hand (no frames pass in between, so real time adds nothing).
	(current_scene.get_node("%Speed4Button") as Button).pressed.emit()
	_check(game_state.get("paused") == false and game_state.get("speed") == 4, "4x button unpauses at speed 4")
	var food: int = Economy.total_daily_food(dogs)
	var upkeep: int = Economy.total_weekly_upkeep(dogs)
	game_state.call("advance_time", DAY / 4.0)
	_check(game_state.get("day") == 2, "one day passes at 4x")
	_check(game_state.get("money") == 1000 - food, "one day of food is charged")
	game_state.call("advance_time", DAY * 5.0)
	_check(game_state.get("day") == 7, "clock stops on day 7")
	_check(game_state.get("money") == 1000 - food * 6, "six days of food are charged before fight day")
	var popup: Control = current_scene.get_node("%FightCardPopup") as Control
	_check(popup.visible, "fight card popup shows on day 7")

	(current_scene.get_node("%ContinueButton") as Button).pressed.emit()
	_check(not popup.visible, "popup closes on continue")
	_check(game_state.get("week") == 2 and game_state.get("day") == 1, "next week starts on day 1")
	_check(game_state.get("money") == 1000 - food * 7 - upkeep, "day 7 food and weekly upkeep are charged")

	game_state.set("paused", true)
	print("SMOKE %s" % ("FAILED" if _failures > 0 else "OK"))
	quit(1 if _failures > 0 else 0)
