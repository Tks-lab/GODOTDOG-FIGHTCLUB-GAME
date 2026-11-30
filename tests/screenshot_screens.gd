extends SceneTree
## Renders the main screens to PNG files for a visual check (needs a real window, not --headless).
## Run: godot --path . -s tests/screenshot_screens.gd -- <output_dir>


func _initialize() -> void:
	create_timer(30.0).timeout.connect(quit.bind(2))
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://screenshots"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var game_state: Node = root.get_node("GameState")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _shoot(out_dir.path_join("main_menu.png"))
	(current_scene.get_node("%BreedsButton") as Button).pressed.emit()
	for i: int in 3:
		await process_frame
	var breed_table: Tree = current_scene.get_node("%BreedTable") as Tree
	breed_table.set_selected(breed_table.get_root().get_child(2).get_child(2), 0)
	await _shoot(out_dir.path_join("breed_guide.png"))
	(current_scene.get_node("%BackButton") as Button).pressed.emit()
	for i: int in 3:
		await process_frame
	(current_scene.get_node("%NewGameButton") as Button).pressed.emit()
	for i: int in 3:
		await process_frame
	var next_button: Button = current_scene.get_node("%NextButton") as Button
	next_button.pressed.emit()
	await _shoot(out_dir.path_join("intro_1.png"))
	next_button.pressed.emit()
	next_button.pressed.emit()
	await _shoot(out_dir.path_join("intro_2.png"))
	next_button.pressed.emit()
	next_button.pressed.emit()
	await _shoot(out_dir.path_join("intro_3.png"))
	(current_scene.get_node("%SkipButton") as Button).pressed.emit()
	await _shoot(out_dir.path_join("kennel.png"))
	(current_scene.get_node("%Speed2Button") as Button).pressed.emit()
	game_state.call("advance_time", WeekClock.SECONDS_PER_DAY * 3.0)
	game_state.set("paused", true)
	game_state.call("finish_fight_card")
	(current_scene.get_node("%Speed4Button") as Button).pressed.emit()
	game_state.call("advance_time", WeekClock.SECONDS_PER_DAY * 0.4)
	game_state.set("paused", true)
	(current_scene.get_node("%Speed4Button") as Button).pressed.emit()
	game_state.call("advance_time", WeekClock.SECONDS_PER_DAY * 2.0)
	await _shoot(out_dir.path_join("fight_card.png"))
	game_state.set("paused", true)
	quit(0)


func _shoot(path: String) -> void:
	for i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("saved ", path)
