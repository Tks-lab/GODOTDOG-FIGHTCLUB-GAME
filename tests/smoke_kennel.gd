extends SceneTree
## Headless smoke test of the whole loop:
## menu -> intro -> kennel -> market -> an event -> a full week -> fight card -> arena -> next week.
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

	change_scene_to_file("res://scenes/main_menu.tscn")
	await _frames()
	_press("NewGameButton")
	await _frames()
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

	# Kennel roster.
	var table: Tree = current_scene.get_node("%DogTable") as Tree
	_check(table.get_root().get_child_count() == 3, "kennel lists 3 dogs")
	_check(table.get_root().get_child(0).get_text(0) == "Brick", "first dog is Brick")
	_check(table.get_root().get_child(0).get_text(1) == "American Bully", "Brick is an American Bully")
	_check(table.get_root().get_child(0).get_icon(0) != null, "roster rows have a breed icon")
	_check(table.get_selected() != null, "a dog is selected for the detail card")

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
	_check(bout.is_done(), "the bout is resolved")
	_check(bout.bet == 50, "the bet was placed")
	_check(_game.get("money") == money_before + bout.net_money(), "money changes by purse and bet")
	_check(bout.player_dog.wins + bout.player_dog.losses == record_before + 1, "the dog's record updates")
	_check(bout.xp_gained > 0, "the dog earns experience")
	_press("SkipButton")
	await _frames(4)
	var result_panel: Control = current_scene.get_node("%ResultPanel") as Control
	_check(result_panel.visible, "skipping shows the result")
	_press("BackButton")
	await _frames()
	_check(current_scene.name == "FightCard", "arena returns to the fight card")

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

	_game.set("paused", true)
	print("SMOKE %s" % ("FAILED" if _failures > 0 else "OK"))
	quit(1 if _failures > 0 else 0)
