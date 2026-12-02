extends SceneTree
## Headless smoke test of the whole loop:
## menu -> intro -> kennel yard (dogs, staff) -> market -> an event -> a full week -> fight card -> arena -> next week.
## Run: godot --headless --path . -s tests/smoke_kennel.gd

const DAY: float = WeekClock.SECONDS_PER_DAY

var _failures: int = 0
var _game: Node


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	create_timer(40.0).timeout.connect(quit.bind(2))
	_run()


func _frames(count: int = 3) -> void:
	for i: int in count:
		await process_frame


func _press(node_name: String) -> void:
	var button: Button = current_scene.get_node("%" + node_name) as Button
	_check(button != null, "button %s exists" % node_name)
	if button != null:
		button.pressed.emit()


func _run() -> void:
	await process_frame
	_game = root.get_node("GameState")
	var dogs: Array[DogData] = _game.get("owned_dogs")

	# Its own save file, so the smoke test never touches the player's run.
	_game.set("save_path", "user://smoke_savegame.tres")
	_game.call("delete_save")
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames()
	_check(not (current_scene.get_node("%ContinueButton") as Button).visible, "no Continue without a saved run")
	_press("NewGameButton")
	await _frames()
	_check(_game.call("has_save") == true, "starting a run saves it")
	_game.call("new_game", 2040)
	# Random events are triggered by hand below, so the money checks stay exact.
	_game.set("events_enabled", false)
	dogs = _game.get("owned_dogs")
	_check(dogs.size() == 3, "a new game starts with 3 dogs")
	_check(_game.get("money") == 1000, "starting money is 1000")
	_check(_game.get("paused") == true, "a new game starts paused")
	_check(current_scene.name == "Intro", "New Game opens the intro")
	var intro_text: Label = current_scene.get_node("%IntroText") as Label
	_check(intro_text.text.contains("2040"), "intro names the year")
	_press("SkipButton")
	await _frames()
	_check(current_scene.name == "Kennel", "intro leads to the kennel")
	_check(_game.get("year") == 2040, "the game starts in 2040")

	# The yard: every dog and the three staff are there, and clicking them works.
	var yard: Node2D = current_scene.get_node("%Yard") as Node2D
	var dog_actors: Array[YardActor] = []
	var staff_actors: Dictionary[StaffData.Role, YardActor] = {}
	for child: Node in yard.get_children():
		var actor: YardActor = child as YardActor
		if actor != null and actor.dog != null:
			dog_actors.append(actor)
		elif actor != null and actor.staff != null:
			staff_actors[actor.staff.role] = actor
	_check(dog_actors.size() == 3, "every dog is in the yard")
	_check(staff_actors.size() == 3, "the vet, the coach and the cook are in the yard")
	var brick: YardActor = dog_actors[0]
	_check(brick.dog.name == "Brick", "the first dog in the yard is Brick")
	_check((brick.get_node("%Sprite") as AnimatedSprite2D).is_playing(), "the dogs in the yard are animated")
	_check((brick.get_node("%NameLabel") as Label).text == "Brick", "each dog wears its name")
	var drawer: Control = current_scene.get_node("%Drawer") as Control
	_check(not drawer.visible, "no dog card until a dog is clicked")
	(brick.get_node("%HitButton") as Button).pressed.emit()
	await _frames(1)
	_check(drawer.visible, "clicking a dog opens its card")
	var loyalty: int = brick.dog.loyalty
	_press("PetButton")
	_check(brick.dog.loyalty == loyalty + KennelCare.PET_LOYALTY, "petting a dog raises its loyalty")
	_check((current_scene.get_node("%PetButton") as Button).disabled, "a dog is petted once a day")
	_press("TreatButton")
	_check(_game.get("money") == 1000 - KennelCare.TREAT_COST, "a treat costs money")
	var staff_popup: Control = current_scene.get_node("%StaffPopup") as Control
	_check(not staff_popup.visible, "no staff popup to start with")
	(staff_actors[StaffData.Role.COACH].get_node("%HitButton") as Button).pressed.emit()
	await _frames(1)
	_check(staff_popup.visible, "clicking the coach opens his popup")
	_check((staff_popup.get_node("%NameLabel") as Label).text == "Coach Rocco", "the popup names the coach")
	var damage: int = brick.dog.damage
	(staff_popup.get_node("%Service2Button") as Button).pressed.emit()
	await _frames(1)
	_check(brick.dog.damage == damage + 2, "the coach drills the dog you picked")
	_check((staff_popup.get_node("%Service1Button") as Button).disabled, "one drill a week per dog")
	(staff_popup.get_node("%CloseButton") as Button).pressed.emit()
	_check(not staff_popup.visible, "the staff popup closes")
	(staff_actors[StaffData.Role.COOK].get_node("%HitButton") as Button).pressed.emit()
	await _frames(1)
	_check(not (staff_popup.get_node("%DogList") as ItemList).visible, "the cook feeds everyone, no dog to pick")
	(staff_popup.get_node("%Service1Button") as Button).pressed.emit()
	_check(_game.get("feast_served") == true, "the cook serves steak night")
	(staff_popup.get_node("%CloseButton") as Button).pressed.emit()
	_press("CloseCardButton")
	_check(not drawer.visible, "the dog card closes")
	_game.set("money", 1000)

	# Market: buy the first dog on offer.
	_press("MarketButton")
	await _frames()
	_check(current_scene.name == "Market", "Market button opens the market")
	var stock: Array[DogData] = _game.get("market_stock")
	_check(stock.size() == 4, "market offers 4 dogs")
	var first_offer: DogData = stock[0]
	var price: int = _game.call("buy_price", first_offer)
	_game.set("money", 5000)
	_press("ActionButton")
	await _frames(1)
	_check(dogs.size() == 4 and first_offer in dogs, "buying adds the dog to the kennel")
	_check(_game.get("money") == 5000 - price, "buying charges the price")
	_check((_game.get("market_stock") as Array).size() == 3, "bought dog leaves the market")
	_press("BackButton")
	await _frames()
	_check(current_scene.name == "Kennel", "market returns to the kennel")
	_game.set("money", 1000)

	# A random event: popup opens, a choice applies its outcome, Continue closes it.
	var event_popup: Control = current_scene.get_node("%EventPopup") as Control
	_check(not event_popup.visible, "no event popup to start with")
	var active: ActiveEvent = _game.call("trigger_event", &"fan_envelope")
	await _frames(1)
	_check(active != null and event_popup.visible, "a triggered event opens the popup")
	_check((event_popup.get_node("%TitleLabel") as Label).text == "For the dogs", "popup shows the event title")
	_check((event_popup.get_node("%Choice1") as Button).visible and not (event_popup.get_node("%Choice3") as Button).visible, "popup shows one button per choice")
	(event_popup.get_node("%Choice1") as Button).pressed.emit()
	await _frames(1)
	_check(_game.get("money") == 1060, "the choice pays out")
	var event_continue: Button = event_popup.get_node("%ContinueButton") as Button
	_check(event_continue.visible, "result is shown with a Continue button")
	event_continue.pressed.emit()
	await _frames(1)
	_check(not event_popup.visible and _game.get("pending_event") == null, "Continue closes the event")
	_game.set("money", 1000)

	# Time: paused clock, then a full week fed by hand.
	_game.call("advance_time", DAY * 3.0)
	_check(_game.get("day") == 1, "paused clock stays on day 1")
	_press("Speed4Button")
	_check(_game.get("paused") == false and _game.get("speed") == 4, "4x button unpauses at speed 4")
	var food: int = Economy.total_daily_food(dogs)
	_game.call("advance_time", DAY / 4.0)
	_check(_game.get("day") == 2, "one day passes at 4x")
	_check(_game.get("money") == 1000 - food, "one day of food is charged")
	_game.call("advance_time", DAY * 5.0)
	_check(_game.get("day") == 7, "clock stops on day 7")
	var bouts: Array[Bout] = _game.get("bouts")
	_check(bouts.size() >= 1 and bouts.size() <= 3, "fight night has 1 to 3 bouts")
	var popup: Control = current_scene.get_node("%FightCardPopup") as Control
	_check(popup.visible, "fight night popup shows on day 7")
	_check((current_scene.get_node("%DeclineNightButton") as Button).visible, "the invitation can be declined")

	# Fight card -> arena -> back.
	_press("ContinueButton")
	await _frames()
	_check(current_scene.name == "FightCard", "popup leads to the fight card")
	var bout_list: ItemList = current_scene.get_node("%BoutList") as ItemList
	_check(bout_list.item_count == bouts.size(), "card lists every bout")
	var playable: int = -1
	for i: int in bouts.size():
		if not (_game.call("eligible_dogs", bouts[i]) as Array).is_empty():
			playable = i
			break
	_check(playable >= 0, "at least one bout has an eligible dog")
	bout_list.select(playable)
	bout_list.item_selected.emit(playable)
	await _frames(1)
	var bout: Bout = bouts[playable]
	_check(bout.player_dog != null, "selecting a bout enters a dog")
	_check(bout.odds >= FightRewards.ODDS_MIN and bout.odds <= FightRewards.ODDS_MAX, "odds are in range")
	_press("Bet50Button")
	var money_before: int = _game.get("money")
	var record_before: int = bout.player_dog.wins + bout.player_dog.losses
	_press("FightButton")
	await _frames()
	_check(current_scene.name == "Arena", "Fight button opens the arena")
	# The fight is live: nothing is decided until it ends.
	_check(not bout.is_done(), "the bout is not decided before it is fought")
	_check(_game.get("money") == money_before, "no money moves before the fight ends")
	var sim: FightSim = current_scene.get("_sim") as FightSim
	_check(sim != null and not sim.finished, "the arena runs a live fight")
	(current_scene.get_node("%PressButton") as Button).button_pressed = true
	await _frames(2)
	_check(sim.orders[0] == FightSim.Stance.PRESS, "a shout from the corner reaches the fight")
	_check(sim.orders[1] == FightSim.Stance.AUTO, "the other corner makes its own calls")
	# Walk in, face off, then a few seconds of fighting.
	for n: int in 16:
		current_scene.call("_process", 0.5)
	_check(sim.time > 2.0, "the fight runs in real time")
	_check(sim.finished or not is_equal_approx(sim.pos[0].x, FightSim.START_INSET), "the dogs move around the pit")
	var left_dog: AnimatedSprite2D = current_scene.get_node("%FighterLeft") as AnimatedSprite2D
	_check(left_dog.position.x > 100.0, "the fighters are drawn where the fight has them")
	# Pause: the fight stands still, a shout still gets through, then it carries on.
	var pause_button: Button = current_scene.get_node("%PauseButton") as Button
	var pause_panel: Control = current_scene.get_node("%PausePanel") as Control
	_check(not pause_panel.visible, "the fight starts unpaused")
	var paused_at: float = sim.time
	pause_button.button_pressed = true
	for n: int in 4:
		current_scene.call("_process", 0.5)
	_check(pause_panel.visible, "pausing says so")
	_check(is_equal_approx(sim.time, paused_at), "a paused fight stands still")
	(current_scene.get_node("%SteadyButton") as Button).button_pressed = true
	await _frames(2)
	_check(sim.orders[0] == FightSim.Stance.STEADY, "orders still get through while paused")
	pause_button.button_pressed = false
	current_scene.call("_process", 0.5)
	_check(not pause_panel.visible, "the pause toggles off")
	_check(sim.finished or sim.time > paused_at, "the fight carries on after the pause")
	_press("SkipButton")
	await _frames(4)
	_check(bout.is_done(), "the bout is resolved")
	_check(bout.bet == 50, "the bet was placed")
	_check(_game.get("money") == money_before + bout.net_money(), "money changes by purse and bet")
	_check(bout.player_dog.wins + bout.player_dog.losses == record_before + 1, "the dog's record updates")
	_check(bout.xp_gained > 0, "the dog earns experience")
	_check(is_equal_approx(bout.result.duration, sim.time), "the result is the fight that was watched")
	var result_panel: Control = current_scene.get_node("%ResultPanel") as Control
	_check(result_panel.visible, "the fight ends with the result")
	_press("BackButton")
	await _frames()
	_check(current_scene.name == "FightCard", "arena returns to the fight card")

	# Decline another bout, if there is one left on the card.
	var decline_button: Button = current_scene.get_node("%DeclineButton") as Button
	var card_list: ItemList = current_scene.get_node("%BoutList") as ItemList
	card_list.select(playable)
	card_list.item_selected.emit(playable)
	await _frames(1)
	_check(decline_button.disabled, "a fought bout cannot be declined")
	var spare: int = -1
	for i: int in bouts.size():
		if bouts[i].is_open():
			spare = i
			break
	if spare >= 0:
		card_list.select(spare)
		card_list.item_selected.emit(spare)
		await _frames(1)
		var money_then: int = _game.get("money")
		var left_then: int = _game.call("bouts_left")
		_check(not decline_button.disabled, "an open bout can be declined")
		decline_button.pressed.emit()
		await _frames(1)
		_check(bouts[spare].declined, "Decline turns the bout down")
		_check(_game.call("bouts_left") == left_then - 1, "a declined bout leaves the card")
		_check(_game.get("money") == money_then, "declining costs nothing")
		_check(card_list.get_item_text(spare).ends_with("OFF"), "the card shows it was declined")
		_check((current_scene.get_node("%FightButton") as Button).disabled, "a declined bout cannot be fought")

	# End the night.
	var week_money: int = _game.get("money")
	var upkeep: int = Economy.total_weekly_upkeep(dogs)
	var day_food: int = Economy.total_daily_food(dogs)
	_press("EndButton")
	await _frames()
	_check(current_scene.name == "Kennel", "ending the night returns to the kennel")
	_check(_game.get("week") == 2 and _game.get("day") == 1, "next week starts on day 1")
	var paid: int = week_money - (_game.get("money") as int)
	_check(paid > day_food and paid <= day_food + upkeep, "day 7 food and weekly upkeep are charged")
	for dog: DogData in dogs:
		_check(dog.injuries.is_empty(), "the weekly vet visit clears injuries")
	_check((_game.get("market_stock") as Array).size() == 4, "market restocks each week")
	_check((_game.get("bouts") as Array).is_empty(), "the card is cleared")

	# Breed guide and credits open.
	_press("BreedsButton")
	await _frames()
	_check(current_scene.name == "BreedGuide", "Breeds button opens the guide")
	_press("BackButton")
	await _frames()
	change_scene_to_file("res://scenes/credits.tscn")
	await _frames()
	_check(current_scene.name == "Credits", "credits scene loads")

	# Saving: the run was autosaved along the way, and Menu no longer throws it away.
	change_scene_to_file("res://scenes/kennel.tscn")
	await _frames()
	var saved_week: int = _game.get("week")
	var saved_money: int = _game.get("money")
	var saved_dogs: int = (_game.get("owned_dogs") as Array).size()
	_press("BackButton")
	await _frames()
	_check(current_scene.name == "MainMenu", "Menu goes back to the main menu")
	_check((current_scene.get_node("%ContinueButton") as Button).visible, "the menu offers Continue for a saved run")
	_check((current_scene.get_node("%SaveLabel") as Label).text.contains("Week %d" % saved_week), "and says where it was left")
	var confirm: Control = current_scene.get_node("%ConfirmPopup") as Control
	_press("NewGameButton")
	await _frames()
	_check(confirm.visible, "New Game asks before replacing a saved run")
	_press("KeepButton")
	await _frames()
	_check(not confirm.visible and current_scene.name == "MainMenu", "keeping the kennel closes the question")
	# Wreck the running game: Continue has to bring the saved one back from the file.
	_game.call("new_game", 7)
	_press("ContinueButton")
	await _frames()
	_check(current_scene.name == "Kennel", "Continue opens the kennel")
	_check(_game.get("week") == saved_week and _game.get("money") == saved_money, "Continue brings back the week and the money")
	_check((_game.get("owned_dogs") as Array).size() == saved_dogs, "and the dogs")
	_check((current_scene.get_node("%Yard") as Node2D).get_child_count() >= saved_dogs, "who are back in the yard")

	# In debt: the house comes round, and the popup can be answered.
	_game.set("money", -150)
	var red: ActiveEvent = _game.call("trigger_event", &"in_the_red")
	await _frames()
	_check(red != null and _game.call("can_choose", red, 0) == true, "a kennel in debt is offered a way out")
	_game.call("choose_event_option", 0)
	_check(_game.get("money") > 0, "fighting for the house clears the debt")
	_game.call("close_event")
	await _frames()

	_game.set("paused", true)
	_game.set("autosave_enabled", false)
	_game.call("delete_save")
	print("SMOKE %s" % ("FAILED" if _failures > 0 else "OK"))
	quit(1 if _failures > 0 else 0)
