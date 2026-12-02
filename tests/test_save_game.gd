extends GutTest
## Saving and carrying on: what is kept, when a save is written, and what is refused.

const DAY: float = WeekClock.SECONDS_PER_DAY
const TEST_SAVE: String = "user://test_savegame.tres"


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	GameState.autosave_enabled = false
	GameState.delete_save()
	GameState.new_game(2040)
	GameState.events_enabled = false


func after_all() -> void:
	GameState.delete_save()
	GameState.save_path = GameState.DEFAULT_SAVE_PATH
	GameState.autosave_enabled = false
	GameState.new_game(2040)
	GameState.events_enabled = true


func _lines(dogs: Array[DogData]) -> Array[String]:
	var lines: Array[String] = []
	for dog: DogData in dogs:
		lines.append("%s %s L%d xp%d %d/%d/%d/%d c%d %s %d-%d $%d t%d l%d" % [
			dog.name, dog.breed.id, dog.level, dog.xp, dog.max_hp, dog.damage, dog.stamina, dog.speed,
			dog.health, ",".join(dog.injuries), dog.wins, dog.losses, dog.value, dog.temper, dog.loyalty,
		])
	return lines


func _rival_names() -> Array[String]:
	var names: Array[String] = []
	for bout: Bout in GameState.bouts:
		names.append("%s of %s" % [bout.opponent.name, bout.opponent_kennel])
	return names


func test_there_is_no_save_to_start_with() -> void:
	assert_false(GameState.has_save())
	assert_eq(GameState.save_summary(), "")
	assert_false(GameState.load_game(), "nothing to carry on from")
	assert_eq(GameState.owned_dogs.size(), 3, "and the running game is left alone")


func test_a_saved_run_comes_back_as_it_was() -> void:
	GameState.paused = false
	GameState.speed = 2
	GameState.advance_time(DAY * 1.25)
	var bought: DogData = GameState.market_stock[0]
	GameState.money = 5000
	assert_true(GameState.buy_dog(bought))
	var first: DogData = GameState.owned_dogs[0]
	first.health = 61
	first.injuries.append("Black eye")
	DogProgress.add_xp(first, 130)
	assert_true(GameState.pet_dog(first))
	assert_true(GameState.give_treat(GameState.owned_dogs[1]))
	GameState.money = 777
	var dogs_before: Array[String] = _lines(GameState.owned_dogs)
	var market_before: Array[String] = _lines(GameState.market_stock)
	var fraction: float = GameState.day_fraction()
	assert_true(GameState.save_game())
	assert_true(GameState.has_save())

	GameState.new_game(7)
	assert_true(GameState.load_game())
	assert_eq(GameState.week, 1)
	assert_eq(GameState.day, 3, "two days at 2x speed for one and a quarter days")
	assert_almost_eq(GameState.day_fraction(), fraction, 0.001, "down to the time of day")
	assert_eq(GameState.speed, 2)
	assert_true(GameState.paused, "a loaded game waits for you")
	assert_eq(GameState.money, 777)
	assert_eq(_lines(GameState.owned_dogs), dogs_before)
	assert_eq(_lines(GameState.market_stock), market_before)
	assert_eq(GameState.owned_dogs.size(), 4)
	assert_false(GameState.can_pet(GameState.owned_dogs[0]), "today's pat is remembered")
	assert_true(GameState.can_pet(GameState.owned_dogs[1]))
	assert_false(GameState.can_treat(GameState.owned_dogs[1]), "and today's treat")


func test_loaded_dogs_are_proper_dogs_of_their_breed() -> void:
	GameState.save_game()
	GameState.load_game()
	for dog: DogData in GameState.owned_dogs + GameState.market_stock:
		assert_same(dog.breed, BreedCatalog.by_id(dog.breed.id), "%s has the catalog's breed" % dog.name)
	assert_not_null(DogSprites.frames_for(GameState.owned_dogs[0].breed))


func test_saving_again_after_loading_works() -> void:
	GameState.money = 1234
	GameState.save_game()
	GameState.load_game()
	GameState.owned_dogs[0].health = 55
	GameState.money = 4321
	assert_true(GameState.save_game())
	GameState.new_game(7)
	assert_true(GameState.load_game())
	assert_eq(GameState.money, 4321)
	assert_eq(GameState.owned_dogs[0].health, 55)
	assert_eq(GameState.owned_dogs.size(), 3)


func test_the_summary_tells_the_menu_what_is_saved() -> void:
	GameState.paused = false
	GameState.advance_time(DAY * 2.0)
	GameState.money = -40
	GameState.save_game()
	var summary: String = GameState.save_summary()
	assert_string_contains(summary, "2040")
	assert_string_contains(summary, "Week 1")
	assert_string_contains(summary, "Day 3")
	assert_string_contains(summary, "-$40")
	assert_string_contains(summary, "3 dogs")


func test_what_is_agreed_for_the_week_is_kept() -> void:
	var active: ActiveEvent = GameState.trigger_event(&"rival_challenge")
	var challenged: String = active.dog.name
	var challenger: String = active.other_dog.name
	for i: int in active.event.choices.size():
		if active.event.choices[i].outcome.special == EventOutcome.Special.GRUDGE_MATCH:
			GameState.choose_event_option(i)
	GameState.close_event()
	GameState.odds_boost = 1.5
	GameState.debt_due = 400
	GameState.benched_dogs.append(GameState.owned_dogs[2])
	GameState.red_notice_week = 1
	assert_true(GameState.save_game())

	GameState.new_game(7)
	GameState.load_game()
	assert_eq(GameState.odds_boost, 1.5)
	assert_eq(GameState.debt_due, 400)
	assert_eq(GameState.benched_dogs, [GameState.owned_dogs[2]] as Array[DogData])
	assert_eq(GameState.red_notice_week, 1)
	assert_eq(GameState.events_this_week, 1)
	assert_has(GameState.recent_event_ids, &"rival_challenge")
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)
	var grudge: Bout = GameState.bouts[0]
	assert_true(grudge.grudge, "the grudge match is still on")
	assert_eq(grudge.required_dog.name, challenged)
	assert_eq(grudge.opponent.name, challenger)
	assert_true(grudge.required_dog in GameState.owned_dogs, "and it is for the dog in the kennel")


func test_nothing_is_saved_in_the_middle_of_an_event() -> void:
	GameState.trigger_event(&"bookie_tip")
	assert_false(GameState.can_save())
	assert_false(GameState.save_game())
	assert_false(GameState.has_save())
	GameState.choose_event_option(1)
	GameState.close_event()
	assert_true(GameState.save_game(), "once it is dealt with, saving works again")


func test_fight_night_comes_back_at_the_start_of_the_night() -> void:
	GameState.autosave_enabled = true
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)
	assert_true(GameState.clock.fight_card_pending)
	var card: Array[String] = _rival_names()
	assert_gt(card.size(), 0)
	assert_false(GameState.can_save(), "the card itself is not saved part-way")
	var bout: Bout = GameState.bouts[0]
	GameState.enter_bout(bout, GameState.eligible_dogs(bout)[0], 100)
	GameState.resolve_bout(bout)
	var money_before_the_card: int = GameState.money - bout.net_money()

	GameState.new_game(7)
	assert_true(GameState.load_game())
	assert_eq(GameState.day, GameState.DAYS_PER_WEEK)
	assert_true(GameState.clock.fight_card_pending)
	assert_eq(GameState.money, money_before_the_card, "nothing from the unfinished night is kept")
	watch_signals(GameState)
	GameState.advance_time(0.0)
	assert_signal_emitted(GameState, "fight_card_due")
	assert_eq(_rival_names(), card, "the same card is drawn up again")
	assert_true(GameState.bouts[0].is_open())


func test_autosave_is_off_until_a_run_is_started_from_the_menu() -> void:
	GameState.paused = false
	GameState.advance_time(DAY * 2.0)
	assert_false(GameState.has_save(), "tests and tools never write a save by accident")


func test_autosave_keeps_the_run_as_days_and_weeks_go_by() -> void:
	GameState.autosave_enabled = true
	GameState.paused = false
	GameState.advance_time(DAY)
	assert_string_contains(GameState.save_summary(), "Day 2")
	GameState.advance_time(DAY * 5.0)
	GameState.decline_fight_night()
	assert_string_contains(GameState.save_summary(), "Week 2  Day 1")
	var sold: DogData = GameState.owned_dogs[2]
	GameState.sell_dog(sold)
	assert_string_contains(GameState.save_summary(), "2 dogs")


func test_a_save_from_another_version_is_not_loaded() -> void:
	GameState.save_game()
	var old: SaveGame = ResourceLoader.load(TEST_SAVE, "", ResourceLoader.CACHE_MODE_IGNORE) as SaveGame
	old.version = SaveGame.VERSION + 1
	ResourceSaver.save(old, TEST_SAVE)
	assert_false(GameState.has_save())
	assert_false(GameState.load_game())


func test_a_save_without_dogs_is_not_loaded() -> void:
	var empty: SaveGame = SaveGame.new()
	assert_false(empty.is_valid())
	ResourceSaver.save(empty, TEST_SAVE)
	assert_false(GameState.load_game())
	assert_eq(GameState.owned_dogs.size(), 3, "the running game is untouched")


func test_deleting_the_save() -> void:
	GameState.save_game()
	GameState.delete_save()
	assert_false(GameState.has_save())
