extends SceneTree
## Renders the main screens to PNG files for a visual check (needs a real window, not --headless).
## Run: godot --path . -s tests/screenshot_screens.gd -- <output_dir>

var _out_dir: String = "user://screenshots"
var _game: Node


func _initialize() -> void:
	create_timer(90.0).timeout.connect(quit.bind(2))
	_run()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	await process_frame
	_game = root.get_node("GameState")
	AudioServer.set_bus_mute(0, true)

	# Its own save file, so screenshots never touch the player's run.
	_game.set("save_path", "user://screenshot_savegame.tres")
	_game.call("delete_save")
	await _open("res://scenes/main_menu.tscn", "main_menu")
	await _open("res://scenes/breed_guide.tscn", "breed_guide")
	await _open("res://scenes/credits.tscn", "credits")
	_game.call("new_game", 2040)
	await _open("res://scenes/intro.tscn", "intro")
	# Next finishes the typing first, then turns the page.
	var next_button: Button = current_scene.get_node("%NextButton") as Button
	next_button.pressed.emit()
	await _settle(4)
	await _shoot("intro_1")
	for page: int in [2, 3]:
		next_button.pressed.emit()
		next_button.pressed.emit()
		await _settle(6)
		await _shoot("intro_%d" % page)
	_game.set("events_enabled", false)
	await _open("res://scenes/kennel.tscn", "kennel")
	await _shoot_yard()
	_game.call("trigger_event", &"off_his_food")
	await _settle(6)
	await _shoot("event_kennel")
	_popup_press("Choice1")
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
	_game.set("money", -180)
	_game.call("trigger_event", &"in_the_red")
	await _settle(6)
	await _shoot("event_in_the_red")
	_popup_press("Choice1")
	await _settle(6)
	await _shoot("event_in_the_red_result")
	_popup_press("ContinueButton")
	_game.set("money", 640)
	_game.call("save_game")
	await _open("res://scenes/main_menu.tscn", "main_menu_continue")
	(current_scene.get_node("%NewGameButton") as Button).pressed.emit()
	await _settle(6)
	await _shoot("main_menu_start_over")
	_game.call("delete_save")
	await _open("res://scenes/market.tscn", "market")

	# Jump to fight night.
	_game.set("paused", false)
	_game.call("advance_time", WeekClock.SECONDS_PER_DAY * 6.0)
	await _open("res://scenes/kennel.tscn", "fight_night_popup")
	await _open("res://scenes/fight_card.tscn", "fight_card")
	(current_scene.get_node("%Bet50Button") as Button).pressed.emit()
	(current_scene.get_node("%FightButton") as Button).pressed.emit()
	# The fight is live: walk-in, the bell, then a shout and a few moments of the fight.
	await create_timer(0.8).timeout
	await _shoot("arena_entrance")
	await create_timer(1.6).timeout
	await _shoot("arena_start")
	(current_scene.get_node("%PressButton") as Button).button_pressed = true
	for n: int in 10:
		await create_timer(0.45).timeout
		await _shoot("arena_action_%d" % n)
	(current_scene.get_node("%PauseButton") as Button).button_pressed = true
	await _settle(6)
	await _shoot("arena_paused")
	(current_scene.get_node("%PauseButton") as Button).button_pressed = false
	(current_scene.get_node("%SkipButton") as Button).pressed.emit()
	await _settle(20)
	await _shoot("arena_result")
	(current_scene.get_node("%BackButton") as Button).pressed.emit()
	await _settle(10)
	await _shoot("fight_card_after")
	var bouts: Array[Bout] = _game.get("bouts")
	for i: int in bouts.size():
		if bouts[i].is_open():
			var bout_list: ItemList = current_scene.get_node("%BoutList") as ItemList
			bout_list.select(i)
			bout_list.item_selected.emit(i)
			await _settle(4)
			(current_scene.get_node("%DeclineButton") as Button).pressed.emit()
			await _settle(6)
			await _shoot("fight_card_declined")
			break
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


## The live yard: a dog's card, a pat, then each member of staff.
func _shoot_yard() -> void:
	var yard: Node2D = current_scene.get_node("%Yard") as Node2D
	var dogs: Array[YardActor] = []
	var staff: Dictionary[StaffData.Role, YardActor] = {}
	for child: Node in yard.get_children():
		var actor: YardActor = child as YardActor
		if actor != null and actor.dog != null:
			dogs.append(actor)
		elif actor != null and actor.staff != null:
			staff[actor.staff.role] = actor
	# Let the dogs wander a little first.
	await create_timer(2.5).timeout
	await _shoot("kennel_yard")
	dogs[0].dog.health = 62
	(dogs[0].get_node("%HitButton") as Button).pressed.emit()
	await _settle(4)
	(current_scene.get_node("%PetButton") as Button).pressed.emit()
	await _settle(12)
	await _shoot("kennel_dog")
	var popup: Control = current_scene.get_node("%StaffPopup") as Control
	for role: StaffData.Role in [StaffData.Role.VET, StaffData.Role.COACH, StaffData.Role.COOK]:
		(staff[role].get_node("%HitButton") as Button).pressed.emit()
		await _settle(6)
		await _shoot("kennel_%s" % StaffData.ROLE_NAMES[role].to_lower())
		if role == StaffData.Role.COACH:
			(popup.get_node("%Service2Button") as Button).pressed.emit()
			await _settle(6)
			await _shoot("kennel_coach_done")
		(popup.get_node("%CloseButton") as Button).pressed.emit()
		await _settle(2)
	(current_scene.get_node("%CloseCardButton") as Button).pressed.emit()
	_game.call("new_game", 2040)
	_game.set("events_enabled", false)
	await _settle(4)
