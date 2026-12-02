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


func _context(week: int = 3, money: int = 1000, dogs: int = 3) -> EventPicker.Context:
	var context: EventPicker.Context = EventPicker.Context.new()
	context.week = week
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
	assert_eq(seen.size(), 3)
	for category: EventData.Category in seen:
		assert_gte(seen[category], 3, EventData.CATEGORY_NAMES[category])


# --- Picker ---


func test_eligibility_follows_the_kennel_and_the_cash_box() -> void:
	var events: Array[EventData] = EventCatalog.all()
	assert_false(&"bookie_loan" in _ids(EventPicker.eligible(events, _context(3, 1000))), "no loan offer when flush")
	assert_true(&"bookie_loan" in _ids(EventPicker.eligible(events, _context(3, 100))), "loan offer when broke")
	assert_false(&"rival_offer" in _ids(EventPicker.eligible(events, _context(3, 1000, 1))), "nobody buys your only dog")
	assert_false(&"stray_at_door" in _ids(EventPicker.eligible(events, _context(3, 1000, GameState.KENNEL_CAPACITY))), "no stray when full")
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


func test_pick_returns_null_when_nothing_fits() -> void:
	var none: Array[EventData] = []
	assert_null(EventPicker.pick(none, _context(), _rng))


func test_gambles_can_go_either_way() -> void:
	var choice: EventChoice = EventCatalog.by_id(&"off_his_food").choices[1]
	assert_true(choice.is_gamble())
	var good: int = 0
	for n: int in 400:
		if EventPicker.roll_outcome(choice, _rng) == choice.outcome:
			good += 1
	assert_almost_eq(good / 400.0, choice.success_chance, 0.08)
	var sure: EventChoice = EventCatalog.by_id(&"off_his_food").choices[0]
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
	var active: ActiveEvent = GameState.trigger_event(&"off_his_food")
	GameState.money = 10
	assert_false(GameState.can_choose(active, 0), "cannot pay the vet with $10")
	assert_null(GameState.choose_event_option(0))
	assert_true(GameState.can_choose(active, 1), "waiting is free")


func test_a_kennel_in_debt_can_always_answer_an_event() -> void:
	for event: EventData in EventCatalog.all():
		GameState.new_game(2040)
		GameState.clock.week = 5
		GameState.money = -500
		var active: ActiveEvent = GameState.trigger_event(event.id)
		assert_not_null(active, "%s starts" % event.id)
		var open_choices: int = 0
		for index: int in event.choices.size():
			if GameState.can_choose(active, index):
				open_choices += 1
		assert_gt(open_choices, 0, "%s: at least one choice is open with no money" % event.id)
		GameState.close_event()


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
	var normal: int = FightRewards.purse(grudge.weight_class, grudge.player_won(), grudge.result.hype, grudge.opponent.level)
	assert_eq(grudge.purse_won, normal * 2, "double purse")
	assert_eq(grudge.opponent.level, dog.level + GameState.GRUDGE_LEVEL_BONUS, "the challenger is a notch above your dog")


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


func test_the_butcher_pays_in_cash_or_bones() -> void:
	for dog: DogData in GameState.owned_dogs:
		dog.health = 60
	GameState.trigger_event(&"butcher_sponsor")
	GameState.choose_event_option(0)
	GameState.close_event()
	assert_eq(GameState.money, 1120)
	GameState.trigger_event(&"butcher_sponsor")
	GameState.choose_event_option(1)
	for dog: DogData in GameState.owned_dogs:
		assert_eq(dog.health, 68)
	assert_eq(GameState.money, 1120)


func test_steak_night_helps_every_dog() -> void:
	for dog: DogData in GameState.owned_dogs:
		dog.health = 60
	GameState.trigger_event(&"fan_envelope")
	GameState.choose_event_option(1)
	for dog: DogData in GameState.owned_dogs:
		assert_eq(dog.health, 70)
	assert_eq(GameState.money, 1000)


func test_events_turn_up_during_normal_weeks() -> void:
	GameState.events_enabled = true
	# Flush, so the house has no reason to come round about debts.
	GameState.money = 100000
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


# --- In the red ---


## Lets a day go by with only the debt event able to start.
func _a_day_in_debt(debt: int) -> void:
	GameState.events_enabled = true
	GameState.events_this_week = EventPicker.MAX_PER_WEEK
	GameState.money = -debt
	GameState.paused = false
	GameState.advance_time(DAY)
	GameState.money = -debt


func test_the_debt_event_is_never_drawn_at_random() -> void:
	var event: EventData = EventCatalog.by_id(GameState.IN_THE_RED_EVENT)
	assert_not_null(event)
	assert_true(event.scripted)
	assert_false(EventPicker.is_eligible(event, _context(3, -500)))


func test_the_house_comes_round_when_the_kennel_is_in_debt() -> void:
	_a_day_in_debt(200)
	assert_not_null(GameState.pending_event, "a day in the red brings the house round")
	assert_eq(GameState.pending_event.event.id, GameState.IN_THE_RED_EVENT)
	assert_true(GameState.paused)
	assert_not_null(GameState.pending_event.dog, "it names a dog it would buy")


func test_no_visit_while_there_is_money_in_the_box() -> void:
	GameState.events_enabled = true
	GameState.events_this_week = EventPicker.MAX_PER_WEEK
	GameState.paused = false
	GameState.advance_time(DAY * 3.0)
	assert_null(GameState.pending_event)


func test_fighting_for_the_house_clears_the_debt_for_half_the_purses() -> void:
	_a_day_in_debt(200)
	var active: ActiveEvent = GameState.pending_event
	var index: int = _choice_with(active, EventOutcome.Special.BAILOUT)
	assert_true(GameState.can_choose(active, index))
	var outcome: EventOutcome = GameState.choose_event_option(index)
	assert_eq(GameState.money, outcome.money, "the debt is gone and there is cash for food")
	assert_gt(GameState.money, 0)
	assert_eq(GameState.purse_share, 0.5)
	assert_eq(GameState.bailout_week, GameState.week)
	assert_string_contains(active.summary(outcome), "Debt cleared")
	GameState.close_event()
	GameState.events_enabled = false
	GameState.advance_time(DAY * 6.0)
	var bout: Bout = GameState.bouts[0]
	var full: int = roundi(FightRewards.listed_purse(bout.weight_class, bout.opponent.level))
	assert_eq(GameState.listed_purse(bout), roundi(full * 0.5), "the card shows the smaller purse")
	GameState.enter_bout(bout, GameState.eligible_dogs(bout)[0], 0)
	GameState.resolve_bout(bout)
	var normal: int = FightRewards.purse(bout.weight_class, bout.player_won(), bout.result.hype, bout.opponent.level)
	assert_eq(bout.purse_won, roundi(normal * 0.5), "the house keeps half")
	GameState.finish_fight_card()
	assert_eq(GameState.purse_share, 1.0, "next week the purses are yours again")


func test_the_house_only_pays_a_debt_off_now_and_then() -> void:
	_a_day_in_debt(200)
	GameState.choose_event_option(_choice_with(GameState.pending_event, EventOutcome.Special.BAILOUT))
	GameState.close_event()
	GameState.events_enabled = false
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)
	GameState.finish_fight_card()
	GameState.money = -300
	assert_false(GameState.can_be_bailed_out(), "not two weeks running")
	var active: ActiveEvent = GameState.trigger_event(GameState.IN_THE_RED_EVENT)
	assert_false(GameState.can_choose(active, _choice_with(active, EventOutcome.Special.BAILOUT)))
	assert_true(GameState.can_choose(active, _choice_with(active, EventOutcome.Special.SELL_DOG)), "selling is still open")
	assert_true(GameState.can_choose(active, active.event.choices.size() - 1), "and so is toughing it out")
	GameState.choose_event_option(active.event.choices.size() - 1)
	GameState.close_event()
	GameState.clock.week = GameState.bailout_week + GameState.BAILOUT_GAP_WEEKS
	assert_true(GameState.can_be_bailed_out(), "after a few weeks the offer is back")


func test_the_house_comes_round_once_a_week_at_most() -> void:
	_a_day_in_debt(200)
	GameState.choose_event_option(GameState.pending_event.event.choices.size() - 1)
	GameState.close_event()
	assert_lt(GameState.money, 0, "toughing it out changes nothing")
	GameState.events_this_week = EventPicker.MAX_PER_WEEK
	GameState.paused = false
	GameState.advance_time(DAY * 2.0)
	assert_null(GameState.pending_event, "no second visit this week")


func test_selling_a_dog_to_get_out_of_debt() -> void:
	_a_day_in_debt(200)
	var active: ActiveEvent = GameState.pending_event
	var dog: DogData = active.dog
	assert_eq(active.amount, roundi(dog.value * 0.8))
	GameState.choose_event_option(_choice_with(active, EventOutcome.Special.SELL_DOG))
	assert_eq(GameState.money, -200 + active.amount)
	assert_false(dog in GameState.owned_dogs)
	GameState.close_event()


func test_the_last_dog_is_never_sold_for_debt() -> void:
	while GameState.owned_dogs.size() > 1:
		GameState.owned_dogs.pop_back()
	_a_day_in_debt(200)
	var active: ActiveEvent = GameState.pending_event
	assert_false(GameState.can_choose(active, _choice_with(active, EventOutcome.Special.SELL_DOG)))
	assert_true(GameState.can_choose(active, _choice_with(active, EventOutcome.Special.BAILOUT)), "but the house still helps")
