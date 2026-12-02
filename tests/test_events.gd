extends GutTest
## Random events: the data, the pure picker, and what each kind of outcome does to the game.

const DAY: float = WeekClock.SECONDS_PER_DAY

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 2040
	GameState.new_game(2040)
	GameState.events_enabled = false


func after_all() -> void:
	GameState.new_game(2040)
	GameState.events_enabled = true


func _context(week: int = 3, heat: float = 0.0, money: int = 1000, dogs: int = 3) -> EventPicker.Context:
	var context: EventPicker.Context = EventPicker.Context.new()
	context.week = week
	context.heat = heat
	context.money = money
	context.dog_count = dogs
	context.kennel_capacity = GameState.KENNEL_CAPACITY
	return context


func _ids(events: Array[EventData]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for event: EventData in events:
		ids.append(event.id)
	return ids


## Picks the choice that leads to a given special outcome.
func _choice_with(active: ActiveEvent, special: EventOutcome.Special) -> int:
	for index: int in active.event.choices.size():
		if active.event.choices[index].outcome.special == special:
			return index
	return -1


# --- Data ---


func test_every_event_is_well_formed() -> void:
	var events: Array[EventData] = EventCatalog.all()
	assert_eq(events.size(), EventCatalog.EVENT_PATHS.size())
	var ids: Dictionary[StringName, bool] = {}
	for event: EventData in events:
		ids[event.id] = true
		assert_ne(event.title, "", "%s has a title" % event.id)
		assert_ne(event.body, "", "%s has body text" % event.id)
		assert_between(event.choices.size(), 2, 3, "%s has two or three choices" % event.id)
		for choice: EventChoice in event.choices:
			assert_ne(choice.label, "", "%s choice has a label" % event.id)
			assert_not_null(choice.outcome, "%s choice has an outcome" % event.id)
			assert_ne(choice.outcome.text, "", "%s outcome has text" % event.id)
			if choice.success_chance < 1.0:
				assert_not_null(choice.fail_outcome, "%s gamble has a fail outcome" % event.id)
			if choice.outcome.money < 0:
				assert_gte(choice.requires_money, -choice.outcome.money, "%s: cannot pick a cost you cannot pay" % event.id)
		if "{dog}" in event.body or "{dog}" in event.title:
			assert_true(event.needs_dog or event.needs_spare_dog, "%s mentions a dog, so it needs one" % event.id)
		if "{rival}" in event.body:
			assert_true(event.needs_rival, "%s mentions a rival, so it needs one" % event.id)
	assert_eq(ids.size(), events.size(), "event ids are unique")


func test_every_category_has_events() -> void:
	var seen: Dictionary[EventData.Category, int] = {}
	for event: EventData in EventCatalog.all():
		seen[event.category] = seen.get(event.category, 0) + 1
	assert_eq(seen.size(), 4)
	for category: EventData.Category in seen:
		assert_gte(seen[category], 3, EventData.CATEGORY_NAMES[category])


# --- Picker ---


func test_police_events_need_heat() -> void:
	var cold: Array[StringName] = _ids(EventPicker.eligible(EventCatalog.all(), _context(3, 0.0)))
	assert_false(&"police_patrol" in cold)
	assert_false(&"police_raid" in cold)
	var warm: Array[StringName] = _ids(EventPicker.eligible(EventCatalog.all(), _context(3, 30.0)))
	assert_true(&"police_patrol" in warm)
	assert_false(&"police_raid" in warm)
	var hot: Array[StringName] = _ids(EventPicker.eligible(EventCatalog.all(), _context(3, 70.0)))
	assert_true(&"police_raid" in hot)


func test_shutdown_is_never_picked_at_random() -> void:
	assert_false(&"police_shutdown" in _ids(EventPicker.eligible(EventCatalog.all(), _context(9, 100.0))))


func test_eligibility_follows_the_kennel_and_the_cash_box() -> void:
	var events: Array[EventData] = EventCatalog.all()
	assert_false(&"bookie_loan" in _ids(EventPicker.eligible(events, _context(3, 0.0, 1000))), "no loan offer when flush")
	assert_true(&"bookie_loan" in _ids(EventPicker.eligible(events, _context(3, 0.0, 100))), "loan offer when broke")
	assert_false(&"rival_offer" in _ids(EventPicker.eligible(events, _context(3, 0.0, 1000, 1))), "nobody buys your only dog")
	assert_false(&"stray_at_door" in _ids(EventPicker.eligible(events, _context(3, 0.0, 1000, GameState.KENNEL_CAPACITY))), "no stray when full")
	assert_false(&"rival_challenge" in _ids(EventPicker.eligible(events, _context(1))), "no challenges in week 1")


func test_recent_events_do_not_repeat() -> void:
	var context: EventPicker.Context = _context()
	context.recent_ids = [&"bookie_tip"]
	assert_false(&"bookie_tip" in _ids(EventPicker.eligible(EventCatalog.all(), context)))
	var memory: Array[StringName] = []
	for n: int in EventPicker.REPEAT_GAP + 3:
		EventPicker.remember(memory, StringName("event_%d" % n))
	assert_eq(memory.size(), EventPicker.REPEAT_GAP, "memory keeps only the latest events")
	assert_false(&"event_0" in memory)


func test_heat_makes_police_events_more_likely() -> void:
	var events: Array[EventData] = EventCatalog.all()
	var counts: Array[int] = [0, 0]
	var heats: Array[float] = [30.0, 80.0]
	for h: int in 2:
		for n: int in 600:
			var picked: EventData = EventPicker.pick(events, _context(4, heats[h]), _rng)
			if picked.category == EventData.Category.POLICE:
				counts[h] += 1
	assert_gt(counts[1], counts[0] * 2, "police show up far more at high heat")


func test_pick_returns_null_when_nothing_fits() -> void:
	var none: Array[EventData] = []
	assert_null(EventPicker.pick(none, _context(), _rng))


func test_gambles_can_go_either_way() -> void:
	var choice: EventChoice = EventCatalog.by_id(&"police_raid").choices[0]
	assert_true(choice.is_gamble())
	var good: int = 0
	for n: int in 400:
		if EventPicker.roll_outcome(choice, _rng) == choice.outcome:
			good += 1
	assert_almost_eq(good / 400.0, choice.success_chance, 0.08)
	var sure: EventChoice = EventCatalog.by_id(&"police_raid").choices[1]
	assert_eq(EventPicker.roll_outcome(sure, _rng), sure.outcome, "a sure thing never fails")


# --- Game effects ---


func test_an_event_pauses_the_week_until_it_is_closed() -> void:
	GameState.paused = false
	var active: ActiveEvent = GameState.trigger_event(&"fan_envelope")
	assert_not_null(active)
	assert_true(GameState.paused, "the clock stops for the event")
	GameState.advance_time(DAY * 2.0)
	assert_eq(GameState.day, 1, "no time passes while an event is open")
	assert_null(GameState.trigger_event(&"bookie_tip"), "one event at a time")
	var money: int = GameState.money
	var outcome: EventOutcome = GameState.choose_event_option(0)
	assert_eq(GameState.money, money + outcome.money)
	assert_null(GameState.choose_event_option(1), "only one choice per event")
	GameState.close_event()
	assert_null(GameState.pending_event)
	assert_false(GameState.paused, "the week resumes")


func test_a_choice_you_cannot_afford_is_blocked() -> void:
	GameState.police_heat = 60.0
	var active: ActiveEvent = GameState.trigger_event(&"police_raid")
	GameState.money = 100
	assert_false(GameState.can_choose(active, 2), "cannot bribe the captain with $100")
	assert_null(GameState.choose_event_option(2))
	assert_true(GameState.can_choose(active, 0), "running is free")


func test_paying_off_the_police_lowers_heat() -> void:
	GameState.police_heat = 40.0
	GameState.trigger_event(&"police_patrol")
	GameState.choose_event_option(0)
	assert_eq(GameState.police_heat, 15.0)
	assert_eq(GameState.money, 880)


func test_bookie_tip_raises_this_weeks_odds() -> void:
	var active: ActiveEvent = GameState.trigger_event(&"bookie_tip")
	GameState.choose_event_option(_choice_with(active, EventOutcome.Special.ODDS_BOOST))
	GameState.close_event()
	assert_eq(GameState.odds_boost, 1.25)
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)
	var bout: Bout = GameState.bouts[0]
	GameState.enter_bout(bout, GameState.eligible_dogs(bout)[0], 50)
	var fair: float = bout.odds / 1.25
	assert_between(fair, FightRewards.ODDS_MIN - 0.05, FightRewards.ODDS_MAX + 0.05, "boosted odds are 25% over the bookie's line")
	GameState.finish_fight_card()
	assert_eq(GameState.odds_boost, 1.0, "the tip only lasts a week")


func test_loan_pays_now_and_is_collected_after_fight_night() -> void:
	GameState.money = 100
	var active: ActiveEvent = GameState.trigger_event(&"bookie_loan")
	assert_eq(active.amount, 400)
	GameState.choose_event_option(_choice_with(active, EventOutcome.Special.DEBT))
	GameState.close_event()
	assert_eq(GameState.money, 400)
	assert_eq(GameState.debt_due, 400)
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)
	var before: int = GameState.money
	var bills: int = Economy.total_daily_food(GameState.owned_dogs)
	GameState.finish_fight_card()
	assert_lt(GameState.money, before - bills - 400 + 1, "the bookie collects with the weekly bills")
	assert_eq(GameState.debt_due, 0)


func test_a_benched_dog_cannot_fight_this_week() -> void:
	GameState.clock.week = 2
	var active: ActiveEvent = GameState.trigger_event(&"bookie_fix")
	var dog: DogData = active.dog
	var loyalty: int = dog.loyalty
	GameState.choose_event_option(_choice_with(active, EventOutcome.Special.BENCH_DOG))
	GameState.close_event()
	assert_eq(GameState.money, 1200)
	assert_eq(dog.loyalty, maxi(1, loyalty - 10))
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)
	for bout: Bout in GameState.bouts:
		assert_false(GameState.can_fight(dog, bout), "benched dog is off the card")
	GameState.finish_fight_card()
	assert_true(GameState.benched_dogs.is_empty(), "he is back next week")


func test_accepting_a_challenge_adds_a_grudge_match() -> void:
	GameState.clock.week = 2
	var active: ActiveEvent = GameState.trigger_event(&"rival_challenge")
	var dog: DogData = active.dog
	assert_ne(active.rival, "")
	assert_not_null(active.other_dog, "the rival's fighter is known up front")
	assert_eq(active.other_dog.breed.weight_class, dog.breed.weight_class)
	GameState.choose_event_option(_choice_with(active, EventOutcome.Special.GRUDGE_MATCH))
	GameState.close_event()
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)
	var grudge: Bout = GameState.bouts[0]
	assert_true(grudge.grudge)
	assert_eq(grudge.opponent, active.other_dog)
	assert_eq(grudge.opponent_kennel, active.rival)
	assert_eq(GameState.bouts.size(), 4, "the grudge match is on top of the regular card")
	assert_eq(GameState.eligible_dogs(grudge), [dog] as Array[DogData], "only the challenged dog can take it")
	GameState.enter_bout(grudge, dog, 0)
	GameState.resolve_bout(grudge)
	var normal: int = FightRewards.purse(grudge.weight_class, grudge.player_won(), grudge.result.hype)
	assert_eq(grudge.purse_won, normal * 2, "double purse")


func test_selling_to_a_rival_pays_over_the_odds() -> void:
	GameState.clock.week = 2
	var active: ActiveEvent = GameState.trigger_event(&"rival_offer")
	var dog: DogData = active.dog
	assert_eq(active.amount, roundi(dog.value * 1.4))
	assert_true("$%d" % active.amount in active.body(), "the offer is shown in the text")
	GameState.choose_event_option(_choice_with(active, EventOutcome.Special.SELL_DOG))
	assert_eq(GameState.money, 1000 + active.amount)
	assert_false(dog in GameState.owned_dogs)
	assert_eq(GameState.owned_dogs.size(), 2)


func test_a_stray_joins_the_kennel() -> void:
	var active: ActiveEvent = GameState.trigger_event(&"stray_at_door")
	var stray: DogData = active.other_dog
	assert_not_null(stray)
	assert_true(stray.breed.breed_name in active.body(), "the text names the stray's breed")
	GameState.choose_event_option(_choice_with(active, EventOutcome.Special.ADD_STRAY))
	assert_true(stray in GameState.owned_dogs)
	assert_eq(GameState.owned_dogs.size(), 4)
	assert_eq(GameState.money, 950)


func test_training_raises_a_stat_and_costs_condition() -> void:
	var active: ActiveEvent = GameState.trigger_event(&"extra_training")
	var dog: DogData = active.dog
	var damage: int = dog.damage
	var health: int = dog.health
	GameState.choose_event_option(1)
	assert_eq(dog.damage, damage + 2)
	assert_eq(dog.health, health - 5)


func test_steak_night_helps_every_dog() -> void:
	for dog: DogData in GameState.owned_dogs:
		dog.health = 60
	GameState.trigger_event(&"fan_envelope")
	GameState.choose_event_option(1)
	for dog: DogData in GameState.owned_dogs:
		assert_eq(dog.health, 70)
	assert_eq(GameState.money, 1000)


func test_too_much_heat_shuts_the_arena() -> void:
	GameState.events_enabled = true
	GameState.police_heat = 95.0
	GameState.paused = false
	GameState.advance_time(DAY)
	var active: ActiveEvent = GameState.pending_event
	assert_not_null(active, "the police act as soon as a day passes")
	assert_eq(active.event.id, &"police_shutdown")
	GameState.choose_event_option(_choice_with(active, EventOutcome.Special.CANCEL_FIGHT_NIGHT))
	GameState.close_event()
	assert_true(GameState.fight_night_cancelled)
	assert_lt(GameState.police_heat, 60.0)
	GameState.events_enabled = false
	GameState.advance_time(DAY * 6.0)
	assert_true(GameState.clock.fight_card_pending)
	assert_true(GameState.bouts.is_empty(), "no fights this week")
	GameState.finish_fight_card()
	assert_false(GameState.fight_night_cancelled, "the arena reopens next week")


func test_events_turn_up_during_normal_weeks() -> void:
	GameState.events_enabled = true
	GameState.paused = false
	var seen: int = 0
	for week: int in 12:
		while not GameState.clock.fight_card_pending:
			GameState.advance_time(DAY)
			if GameState.pending_event != null:
				seen += 1
				assert_lte(GameState.events_this_week, EventPicker.MAX_PER_WEEK - 1, "weekly limit holds")
				assert_ne(GameState.day, WeekClock.DAYS_PER_WEEK, "no events on fight day")
				GameState.choose_event_option(GameState.pending_event.event.choices.size() - 1)
				GameState.close_event()
		GameState.finish_fight_card()
	assert_between(seen, 6, 24, "12 weeks bring a steady trickle of events")
