extends SceneTree
## Renders the main screens to PNG files for a visual check (needs a real window, not --headless).
## Run: godot --path . -s tests/screenshot_screens.gd -- <output_dir>

var _out_dir: String = "user://screenshots"
var _game: Node


func _initialize() -> void:
	create_timer(60.0).timeout.connect(quit.bind(2))
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	await process_frame
	_game = root.get_node("GameState")
	AudioServer.set_bus_mute(0, true)

	await _open("res://scenes/main_menu.tscn", "main_menu")
	await _open("res://scenes/breed_guide.tscn", "breed_guide")
	await _open("res://scenes/credits.tscn", "credits")
	_game.call("new_game", 2040)
	await _open("res://scenes/intro.tscn", "intro")
	_game.set("events_enabled", false)
	await _open("res://scenes/kennel.tscn", "kennel")
	_game.set("police_heat", 62.0)
	_game.call("trigger_event", &"police_raid")
	await _settle(6)
	await _shoot("event_police")
	_popup_press("Choice2")
	await _settle(6)
	await _shoot("event_result")
	_popup_press("ContinueButton")
	_game.get("clock").set("week", 2)
	_game.call("trigger_event", &"rival_challenge")
	await _settle(6)
	await _shoot("event_rival")
	_popup_press("Choice1")
	_popup_press("ContinueButton")
	_game.call("trigger_event", &"stray_at_door")
	await _settle(6)
	await _shoot("event_stray")
	_popup_press("Choice2")
	_popup_press("ContinueButton")
	_game.call("trigger_event", &"bookie_tip")
	await _settle(6)
	await _shoot("event_bookie")
	_popup_press("Choice1")
	_popup_press("ContinueButton")
	_game.set("police_heat", 0.0)
	await _open("res://scenes/market.tscn", "market")

	# Jump to fight night.
	_game.set("paused", false)
	_game.call("advance_time", WeekClock.SECONDS_PER_DAY * 6.0)
	await _open("res://scenes/fight_card.tscn", "fight_card")
	(current_scene.get_node("%Bet50Button") as Button).pressed.emit()
	(current_scene.get_node("%FightButton") as Button).pressed.emit()
	await _settle(40)
	await _shoot("arena_start")
	for n: int in 6:
		await _settle(37)
		await _shoot("arena_action_%d" % n)
	(current_scene.get_node("%SkipButton") as Button).pressed.emit()
	await _settle(20)
	await _shoot("arena_result")
	(current_scene.get_node("%BackButton") as Button).pressed.emit()
	await _settle(10)
	await _shoot("fight_card_after")
	quit(0)


func _popup_press(button_name: String) -> void:
	(current_scene.get_node("%EventPopup").get_node("%" + button_name) as Button).pressed.emit()


func _open(scene: String, shot_name: String) -> void:
	change_scene_to_file(scene)
	await _settle(12)
	await _shoot(shot_name)


func _settle(frames: int) -> void:
	for i: int in frames:
		await process_frame


func _shoot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = _out_dir.path_join(shot_name + ".png")
	root.get_texture().get_image().save_png(path)
	print("saved ", shot_name)
