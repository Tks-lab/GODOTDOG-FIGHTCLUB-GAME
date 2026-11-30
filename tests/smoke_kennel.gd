extends SceneTree
## Headless smoke test: menu -> New Game -> kennel shows every owned dog.
## Run: godot --headless --path . -s tests/smoke_kennel.gd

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
	var dogs: Array = game_state.get("owned_dogs")
	_check(dogs.size() == 3, "GameState starts with 3 dogs")
	_check(game_state.get("money") == 1000, "starting money is 1000")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await process_frame
	await process_frame
	var button: Button = current_scene.get_node("%NewGameButton") as Button
	_check(button != null, "main menu has a New Game button")
	button.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.name == "Kennel", "New Game opens the kennel")
	var table: Tree = current_scene.get_node("%DogTable") as Tree
	_check(table != null and table.get_root().get_child_count() == 3, "kennel table lists 3 dogs")
	_check(table.columns == 11, "kennel table has 11 columns")
	_check(table.get_root().get_child(0).get_text(0) == "Brick", "first row is Brick")
	print("SMOKE %s" % ("FAILED" if _failures > 0 else "OK"))
	quit(1 if _failures > 0 else 0)
