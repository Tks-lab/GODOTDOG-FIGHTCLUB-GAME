extends Node
## Autoload "GameState": the single source of truth for the running game.
## Time lives in a pure WeekClock; costs, fights and rewards come from pure classes.

signal money_changed(new_amount: int)
signal date_changed(new_week: int, new_day: int)
signal speed_changed(new_speed: int)
signal paused_changed(is_paused: bool)
signal dogs_changed
signal market_changed
## A day ended and food was paid for.
signal day_passed(food_cost: int)
## Day 7 began. The clock is frozen until finish_fight_card().
signal fight_card_due(card_week: int)
## A new week began and last week's training and vet bills were paid.
signal week_started(upkeep_cost: int)
## A random event interrupted the week. The clock is paused until close_event().
## A dog was looked after in the yard: &"pet", &"treat", &"checkup", &"training" or &"feast".
signal dog_cared(dog: DogData, care: StringName)
signal event_triggered(active: ActiveEvent)
## The player chose; `active.result` holds what happened.
signal event_resolved(active: ActiveEvent)
## The run was written to disk.
signal game_saved

const PLAYER_NAME: String = "Lova"
const START_YEAR: int = 2040
const WEEKS_PER_YEAR: int = 52
const STARTING_MONEY: int = 1000
const DAYS_PER_WEEK: int = WeekClock.DAYS_PER_WEEK
const SPEEDS: Array[int] = WeekClock.SPEEDS
const STARTER_DOG_PATHS: Array[String] = [
	"res://data/dogs/brick.tres",
	"res://data/dogs/snapper.tres",
	"res://data/dogs/dash.tres",
]

const KENNEL_CAPACITY: int = 6
const MARKET_SIZE: int = 4
## Buying costs more than a dog is worth; selling returns less.
const BUY_MARKUP: float = 1.25
const SELL_SHARE: float = 0.7
const MAX_BOUTS: int = 3
## Condition a dog needs to be allowed to fight.
const MIN_FIGHT_CONDITION: int = 40
const DAILY_RECOVERY: int = 5
const GRUDGE_PURSE_MULTIPLIER: float = 2.0
## A grudge opponent is this many levels above the dog it is after.
const GRUDGE_LEVEL_BONUS: int = 1
const DEFAULT_SAVE_PATH: String = "user://savegame.tres"
## The event that starts when the kennel is in debt, and how many weeks the house
## waits before it will pay a debt off again.
const IN_THE_RED_EVENT: StringName = &"in_the_red"
const BAILOUT_GAP_WEEKS: int = 4
## Strays arrive a little rough: each stat lands this far around the breed's base.
const STRAY_VARIANCE: float = 0.12

var clock: WeekClock = WeekClock.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Can go negative: that is debt.
var money: int = STARTING_MONEY:
	set(value):
		money = value
		money_changed.emit(money)

var week: int:
	get:
		return clock.week

## Calendar year: the game starts in START_YEAR.
var year: int:
	get:
		return START_YEAR + floori((clock.week - 1) / float(WEEKS_PER_YEAR))

## Day of the week, 1-7. Fight card happens on day 7.
var day: int:
	get:
		return clock.day

## Time multiplier: one of SPEEDS.
var speed: int:
	get:
		return clock.speed
	set(value):
		clock.speed = value
		speed_changed.emit(clock.speed)

var paused: bool:
	get:
		return clock.paused
	set(value):
		clock.paused = value
		paused_changed.emit(clock.paused)

var owned_dogs: Array[DogData] = []
## Dogs for sale this week.
var market_stock: Array[DogData] = []
## Tonight's fight card. Empty except on fight day.
var bouts: Array[Bout] = []
## The bout the arena scene should play.
var current_bout: Bout

## Turn off to stop random events (tests, scripted runs).
var events_enabled: bool = true
## The event waiting for the player's choice, or showing its result.
var pending_event: ActiveEvent
var events_this_week: int = 0
var recent_event_ids: Array[StringName] = []
## Winning bets pay this much more this week (a bookie's tip).
var odds_boost: float = 1.0
## Dogs that sit out this week's card.
var benched_dogs: Array[DogData] = []
## Owed to the bookie after fight night.
var debt_due: int = 0
## Share of this week's purses the kennel keeps (less after a bailout).
var purse_share: float = 1.0
## The last week the house came round about the debt, and the last week it paid it off.
var red_notice_week: int = 0
var bailout_week: int = 0

## Where the run is saved. Tests and scripted runs point this somewhere else.
var save_path: String = DEFAULT_SAVE_PATH
## Off until the main menu starts or continues a run, so tests and tools that use
## GameState never write over the player's save.
var autosave_enabled: bool = false
## Accepted challenges, turned into bouts on fight day.
var grudges: Array[ActiveEvent] = []

## Care given in the yard. A pat and a treat are once a dog a day; the vet, the coach
## and steak night are once a week.
var petted_today: Array[DogData] = []
var treated_today: Array[DogData] = []
var checked_this_week: Array[DogData] = []
var trained_this_week: Array[DogData] = []
var feast_served: bool = false

var _fight_card_announced: bool = false
var _resume_after_event: bool = false


func _ready() -> void:
	new_game()


func _process(delta: float) -> void:
	advance_time(delta)


func _notification(what: int) -> void:
	# The window is closing: keep the run.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		autosave()


## Starts a fresh game, paused on week 1 day 1. Pass a seed for a repeatable game.
func new_game(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	clock.reset()
	clock.paused = true
	_fight_card_announced = false
	bouts.clear()
	current_bout = null
	pending_event = null
	recent_event_ids.clear()
	debt_due = 0
	red_notice_week = 0
	bailout_week = 0
	_resume_after_event = false
	_reset_day_effects()
	_reset_week_effects()
	money = STARTING_MONEY
	owned_dogs.clear()
	for path: String in STARTER_DOG_PATHS:
		var dog: DogData = load(path) as DogData
		if dog == null:
			push_error("Starter dog missing or not a DogData: %s" % path)
			continue
		# Duplicate so play never edits the .tres templates.
		owned_dogs.append(dog.duplicate(true) as DogData)
	dogs_changed.emit()
	refresh_market()
	date_changed.emit(week, day)
	speed_changed.emit(speed)
	paused_changed.emit(paused)


## Feeds real seconds into the clock and pays for every day that passes.
func advance_time(delta: float) -> void:
	if pending_event != null:
		return
	var days_passed: int = clock.advance(delta)
	for i: int in days_passed:
		_pay_for_day()
	if days_passed > 0:
		date_changed.emit(week, day)
		if not clock.fight_card_pending:
			_maybe_trigger_event(days_passed)
			_maybe_offer_bailout()
	if clock.fight_card_pending and not _fight_card_announced:
		# Saved before the card is drawn up: a run that is closed during fight night
		# comes back at the start of the night.
		autosave()
		_fight_card_announced = true
		_build_fight_card()
		fight_card_due.emit(week)
	elif days_passed > 0:
		autosave()


## Call when the fight card is over: pays day 7 food plus the week's
## training and vet bills, heals injuries, restocks the market, starts the next week.
func finish_fight_card() -> void:
	if not clock.fight_card_pending:
		return
	_pay_for_day()
	var upkeep: int = Economy.total_weekly_upkeep(owned_dogs)
	money -= upkeep
	# The bookie collects after the last bell.
	money -= debt_due
	debt_due = 0
	for dog: DogData in owned_dogs:
		# The vet bill above covers treatment.
		dog.injuries.clear()
	clock.finish_fight_card()
	_fight_card_announced = false
	bouts.clear()
	current_bout = null
	_reset_week_effects()
	refresh_market()
	dogs_changed.emit()
	date_changed.emit(week, day)
	week_started.emit(upkeep)
	autosave()


func day_fraction() -> float:
	return clock.day_fraction()


# --- Kennel and market ---


func has_kennel_space() -> bool:
	return owned_dogs.size() < KENNEL_CAPACITY


func add_dog(dog: DogData) -> void:
	owned_dogs.append(dog)
	dogs_changed.emit()


func remove_dog(dog: DogData) -> void:
	owned_dogs.erase(dog)
	dogs_changed.emit()


func buy_price(dog: DogData) -> int:
	return roundi(dog.value * BUY_MARKUP)


func sell_price(dog: DogData) -> int:
	return roundi(dog.value * SELL_SHARE * (0.5 + 0.5 * dog.health / 100.0))


func can_buy(dog: DogData) -> bool:
	return dog in market_stock and has_kennel_space() and money >= buy_price(dog)


func buy_dog(dog: DogData) -> bool:
	if not can_buy(dog):
		return false
	money -= buy_price(dog)
	market_stock.erase(dog)
	owned_dogs.append(dog)
	market_changed.emit()
	dogs_changed.emit()
	autosave()
	return true


## The last dog cannot be sold: a kennel needs a fighter.
func can_sell(dog: DogData) -> bool:
	return dog in owned_dogs and owned_dogs.size() > 1


func sell_dog(dog: DogData) -> bool:
	if not can_sell(dog):
		return false
	money += sell_price(dog)
	owned_dogs.erase(dog)
	dogs_changed.emit()
	autosave()
	return true


## New dogs for sale: always at least one from each weight class.
func refresh_market() -> void:
	market_stock.clear()
	var taken: Array[String] = _dog_names_in_use()
	for n: int in MARKET_SIZE:
		var weight_class: BreedData.WeightClass = (n % BreedData.WEIGHT_CLASS_NAMES.size()) as BreedData.WeightClass
		var dog: DogData = _random_dog(weight_class, taken)
		taken.append(dog.name)
		market_stock.append(dog)
	market_changed.emit()


# --- Fight night ---


func eligible_dogs(bout: Bout) -> Array[DogData]:
	var dogs: Array[DogData] = []
	for dog: DogData in owned_dogs:
		if can_fight(dog, bout):
			dogs.append(dog)
	return dogs


func can_fight(dog: DogData, bout: Bout) -> bool:
	if dog.breed == null or dog.breed.weight_class != bout.weight_class:
		return false
	if dog.health < MIN_FIGHT_CONDITION or dog in benched_dogs:
		return false
	if bout.required_dog != null and bout.required_dog != dog:
		return false
	for other: Bout in bouts:
		if other != bout and other.player_dog == dog:
			return false
	return true


## Puts a dog and a bet on a bout and works out the bookie's odds.
func enter_bout(bout: Bout, dog: DogData, bet: int) -> void:
	bout.player_dog = dog
	bout.bet = clampi(bet, 0, maxi(money, 0))
	# The bookie prices each dog once, so the odds do not wobble when you look again.
	if not bout.odds_by_dog.has(dog):
		bout.odds_by_dog[dog] = FightRewards.odds_for(FightRewards.estimate_win_chance(dog, bout.opponent, rng))
	bout.odds = snappedf(bout.odds_by_dog[dog] * odds_boost, 0.05)


## Puts the bout's two dogs on the floor and returns the live fight. The arena steps
## it and draws it; nothing is won or lost until finish_bout().
func start_bout(bout: Bout) -> FightSim:
	if not bout.is_open() or bout.player_dog == null:
		return null
	# Its own RNG, so the fight does not depend on what else happens while it is watched.
	var fight_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	fight_rng.seed = rng.randi()
	return FightSim.start(bout.player_dog, bout.opponent, fight_rng)


## Decides a bout on the spot, without watching it.
func resolve_bout(bout: Bout) -> FightResult:
	var sim: FightSim = start_bout(bout)
	if sim == null:
		return bout.result
	sim.run_to_end()
	finish_bout(bout, sim.result)
	return bout.result


## Applies every consequence of a finished fight: money, record, XP, condition, injuries.
func finish_bout(bout: Bout, result: FightResult) -> void:
	if not bout.is_open() or bout.player_dog == null or result == null:
		return
	var dog: DogData = bout.player_dog
	bout.result = result
	var won: bool = result.winner == 0
	var purse: int = FightRewards.purse(bout.weight_class, won, result.hype, bout.opponent.level)
	bout.purse_won = roundi(purse * bout.purse_multiplier * purse_share)
	bout.bet_return = FightRewards.payout(bout.bet, bout.odds) if won else 0
	money += bout.net_money()
	if won:
		dog.wins += 1
	else:
		dog.losses += 1
	bout.xp_gained = FightRewards.xp_for(won, result.knockout)
	bout.levels_gained = DogProgress.add_xp(dog, bout.xp_gained)
	var hurt: float = result.damage_taken_fraction(0)
	dog.health = FightRewards.condition_after(dog.health, hurt)
	bout.injury = FightRewards.roll_injury(won, hurt, rng)
	if bout.injury != "" and not bout.injury in dog.injuries:
		dog.injuries.append(bout.injury)
	dog.value = maxi(50, dog.value + (30 if won else -15))
	dogs_changed.emit()


## The winner's purse a bout is advertised at, before the crowd's bonus.
func listed_purse(bout: Bout) -> int:
	return roundi(FightRewards.listed_purse(bout.weight_class, bout.opponent.level) * bout.purse_multiplier * purse_share)


## Turns a bout down. Nobody fights, nothing is won or lost, and the dog that
## was pencilled in is free for another bout. Returns false if it is too late.
func decline_bout(bout: Bout) -> bool:
	if not bout in bouts or not bout.is_open():
		return false
	bout.declined = true
	bout.player_dog = null
	bout.bet = 0
	if current_bout == bout:
		current_bout = null
	return true


## Stays home on fight night: every bout still on offer is turned down and the week ends.
func decline_fight_night() -> void:
	if not clock.fight_card_pending:
		return
	for bout: Bout in bouts:
		decline_bout(bout)
	finish_fight_card()


## Bouts still on offer tonight.
func bouts_left() -> int:
	var left: int = 0
	for bout: Bout in bouts:
		if bout.is_open():
			left += 1
	return left


# --- Random events ---


## Starts a specific event now. Returns null if it does not exist or one is already open.
func trigger_event(id: StringName) -> ActiveEvent:
	var event: EventData = EventCatalog.by_id(id)
	if event == null or pending_event != null:
		return null
	return _start_event(event)


func can_choose(active: ActiveEvent, index: int) -> bool:
	var choice: EventChoice = active.event.choices[index]
	# Only a choice that costs something needs money: a kennel in debt can still say no.
	if choice.requires_money > 0 and money < choice.requires_money:
		return false
	match choice.outcome.special:
		EventOutcome.Special.SELL_DOG:
			return active.dog != null and can_sell(active.dog)
		EventOutcome.Special.ADD_STRAY:
			return has_kennel_space() and active.other_dog != null
		EventOutcome.Special.BAILOUT:
			return can_be_bailed_out()
	return true


## The house pays a debt off once in a while, not every week.
func can_be_bailed_out() -> bool:
	return money < 0 and (bailout_week == 0 or week - bailout_week >= BAILOUT_GAP_WEEKS)


## Resolves the open event with the player's choice and applies what happens.
func choose_event_option(index: int) -> EventOutcome:
	var active: ActiveEvent = pending_event
	if active == null or active.chosen >= 0 or not can_choose(active, index):
		return null
	var outcome: EventOutcome = EventPicker.roll_outcome(active.event.choices[index], rng)
	active.chosen = index
	active.result = outcome
	_apply_outcome(active, outcome)
	EventPicker.remember(recent_event_ids, active.event.id)
	events_this_week += 1
	event_resolved.emit(active)
	return outcome


## Closes the event popup and lets the week carry on.
func close_event() -> void:
	if pending_event == null:
		return
	pending_event = null
	if _resume_after_event:
		paused = false
	_resume_after_event = false
	autosave()


## In debt? Once a week the house comes round with a way out.
func _maybe_offer_bailout() -> void:
	if not events_enabled or pending_event != null or money >= 0 or red_notice_week == week:
		return
	var event: EventData = EventCatalog.by_id(IN_THE_RED_EVENT)
	if event == null:
		return
	red_notice_week = week
	_start_event(event)


func _maybe_trigger_event(days_passed: int) -> void:
	if not events_enabled or pending_event != null:
		return
	if events_this_week >= EventPicker.MAX_PER_WEEK:
		return
	for i: int in days_passed:
		if rng.randf() >= EventPicker.DAILY_CHANCE:
			continue
		var context: EventPicker.Context = EventPicker.Context.new()
		context.week = week
		context.money = money
		context.dog_count = owned_dogs.size()
		context.kennel_capacity = KENNEL_CAPACITY
		context.recent_ids = recent_event_ids
		var event: EventData = EventPicker.pick(EventCatalog.all(), context, rng)
		if event != null:
			_start_event(event)
		return


## Fills in the event's cast, pauses the clock and announces it.
func _start_event(event: EventData) -> ActiveEvent:
	var active: ActiveEvent = ActiveEvent.new()
	active.event = event
	if (event.needs_dog or event.needs_spare_dog) and not owned_dogs.is_empty():
		active.dog = owned_dogs[rng.randi_range(0, owned_dogs.size() - 1)]
	if event.needs_rival:
		active.rival = NamePool.kennel_name(rng)
	if event.needs_kennel_space:
		active.other_dog = _random_stray()
	for choice: EventChoice in event.choices:
		match choice.outcome.special:
			EventOutcome.Special.SELL_DOG:
				if active.dog != null:
					active.amount = roundi(active.dog.value * choice.outcome.special_amount)
			EventOutcome.Special.DEBT:
				active.amount = roundi(choice.outcome.special_amount)
			EventOutcome.Special.GRUDGE_MATCH:
				if active.dog != null and active.dog.breed != null:
					active.other_dog = _random_dog(
						active.dog.breed.weight_class, _dog_names_in_use(), active.dog.level + GRUDGE_LEVEL_BONUS
					)
	pending_event = active
	_resume_after_event = not paused
	paused = true
	event_triggered.emit(active)
	return active


func _apply_outcome(active: ActiveEvent, outcome: EventOutcome) -> void:
	if outcome.special == EventOutcome.Special.BAILOUT:
		money = maxi(money, 0)
		bailout_week = week
		purse_share = minf(purse_share, outcome.special_amount)
	money += outcome.money
	var dog: DogData = active.dog
	if dog != null:
		dog.health = clampi(dog.health + outcome.dog_health, FightRewards.CONDITION_FLOOR, 100)
		dog.loyalty = clampi(dog.loyalty + outcome.dog_loyalty, DogData.STAT_MIN, DogData.STAT_MAX)
		dog.temper = clampi(dog.temper + outcome.dog_temper, DogData.STAT_MIN, DogData.STAT_MAX)
		dog.max_hp = clampi(dog.max_hp + outcome.dog_max_hp, DogData.STAT_MIN, DogData.HP_MAX)
		dog.damage = clampi(dog.damage + outcome.dog_damage, DogData.STAT_MIN, DogData.STAT_MAX)
		dog.stamina = clampi(dog.stamina + outcome.dog_stamina, DogData.STAT_MIN, DogData.STAT_MAX)
		dog.speed = clampi(dog.speed + outcome.dog_speed, DogData.STAT_MIN, DogData.STAT_MAX)
		if outcome.dog_xp > 0:
			DogProgress.add_xp(dog, outcome.dog_xp)
	if outcome.all_dogs_health != 0:
		for each: DogData in owned_dogs:
			each.health = clampi(each.health + outcome.all_dogs_health, FightRewards.CONDITION_FLOOR, 100)
	match outcome.special:
		EventOutcome.Special.ODDS_BOOST:
			odds_boost = maxf(odds_boost, outcome.special_amount)
		EventOutcome.Special.BENCH_DOG:
			if dog != null and not dog in benched_dogs:
				benched_dogs.append(dog)
		EventOutcome.Special.GRUDGE_MATCH:
			if dog != null and active.other_dog != null:
				grudges.append(active)
		EventOutcome.Special.SELL_DOG:
			if dog != null:
				money += active.amount
				owned_dogs.erase(dog)
		EventOutcome.Special.ADD_STRAY:
			if active.other_dog != null and has_kennel_space():
				owned_dogs.append(active.other_dog)
		EventOutcome.Special.DEBT:
			debt_due += roundi(outcome.special_amount)
	dogs_changed.emit()


func _reset_week_effects() -> void:
	events_this_week = 0
	odds_boost = 1.0
	purse_share = 1.0
	benched_dogs.clear()
	grudges.clear()
	checked_this_week.clear()
	trained_this_week.clear()
	feast_served = false


func _reset_day_effects() -> void:
	petted_today.clear()
	treated_today.clear()


## A stray is a middleweight with a rough start: uneven stats, no record.
func _random_stray() -> DogData:
	var breeds: Array[BreedData] = BreedCatalog.in_class(BreedData.WeightClass.MIDDLEWEIGHT)
	var breed: BreedData = breeds[rng.randi_range(0, breeds.size() - 1)]
	var dog: DogData = DogFactory.create(breed, NamePool.dog_name(rng, _dog_names_in_use()), rng, STRAY_VARIANCE)
	dog.health = 70
	dog.loyalty = rng.randi_range(55, 85)
	dog.value = roundi(dog.value * 0.8)
	return dog


# --- Care in the yard ---
# The rules and prices are in KennelCare; this keeps count of who has had what.


func can_pet(dog: DogData) -> bool:
	return dog in owned_dogs and not dog in petted_today


func pet_dog(dog: DogData) -> bool:
	if not can_pet(dog):
		return false
	KennelCare.pet(dog)
	petted_today.append(dog)
	_after_care(dog, &"pet")
	return true


func can_treat(dog: DogData) -> bool:
	return dog in owned_dogs and not dog in treated_today and money >= KennelCare.TREAT_COST


func give_treat(dog: DogData) -> bool:
	if not can_treat(dog):
		return false
	money -= KennelCare.TREAT_COST
	KennelCare.give_treat(dog)
	treated_today.append(dog)
	_after_care(dog, &"treat")
	return true


func can_checkup(dog: DogData) -> bool:
	return (
		dog in owned_dogs
		and not dog in checked_this_week
		and KennelCare.needs_checkup(dog)
		and money >= KennelCare.checkup_cost(dog)
	)


func checkup_dog(dog: DogData) -> bool:
	if not can_checkup(dog):
		return false
	money -= KennelCare.checkup_cost(dog)
	KennelCare.checkup(dog)
	checked_this_week.append(dog)
	_after_care(dog, &"checkup")
	return true


func can_train(dog: DogData, stat: KennelCare.Stat) -> bool:
	return (
		dog in owned_dogs
		and not dog in trained_this_week
		and KennelCare.can_train(dog, stat)
		and money >= KennelCare.training_cost(dog)
	)


## Returns how much the stat went up; 0 when the session did not happen.
func train_dog(dog: DogData, stat: KennelCare.Stat) -> int:
	if not can_train(dog, stat):
		return 0
	money -= KennelCare.training_cost(dog)
	var gain: int = KennelCare.train(dog, stat)
	trained_this_week.append(dog)
	_after_care(dog, &"training")
	return gain


func can_feast() -> bool:
	return not feast_served and not owned_dogs.is_empty() and money >= KennelCare.feast_cost(owned_dogs)


func serve_feast() -> bool:
	if not can_feast():
		return false
	money -= KennelCare.feast_cost(owned_dogs)
	KennelCare.feast(owned_dogs)
	feast_served = true
	for dog: DogData in owned_dogs:
		dog_cared.emit(dog, &"feast")
	dogs_changed.emit()
	return true


func _after_care(dog: DogData, care: StringName) -> void:
	dog_cared.emit(dog, care)
	dogs_changed.emit()


# --- Saving ---
# One save, written by itself: at the end of every day, when a week starts, after an
# event, after buying or selling, when the kennel screen is left and when the window
# closes. Fight night is not saved part-way: closing the game during the card brings
# the run back at the start of that night.


func has_save() -> bool:
	return _read_save() != null


## One line about the saved run for the main menu, or "" when there is none.
func save_summary() -> String:
	var save: SaveGame = _read_save()
	if save == null:
		return ""
	var save_year: int = START_YEAR + floori((save.week - 1) / float(WEEKS_PER_YEAR))
	var dog_count: int = save.owned_dogs.size()
	return "%d  Week %d  Day %d\n%s$%d   %d %s" % [
		save_year, save.week, save.day, "-" if save.money < 0 else "", absi(save.money),
		dog_count, "dog" if dog_count == 1 else "dogs",
	]


## False in the middle of an event or a fight card: those are not saved part-way.
func can_save() -> bool:
	return pending_event == null and not (clock.fight_card_pending and _fight_card_announced)


func autosave() -> void:
	if autosave_enabled:
		save_game()


## Writes the run to `save_path`. Returns false if this is not a moment that can be
## saved or the file could not be written.
func save_game() -> bool:
	if not can_save():
		return false
	var save: SaveGame = SaveGame.new()
	save.week = clock.week
	save.day = clock.day
	save.day_elapsed = clock.elapsed()
	save.speed = clock.speed
	save.fight_night = clock.fight_card_pending
	save.money = money
	save.owned_dogs.assign(owned_dogs)
	save.market_stock.assign(market_stock)
	save.events_this_week = events_this_week
	save.recent_event_ids.assign(recent_event_ids)
	save.odds_boost = odds_boost
	save.purse_share = purse_share
	save.debt_due = debt_due
	save.benched = _positions(benched_dogs)
	for grudge: ActiveEvent in grudges:
		var position: int = owned_dogs.find(grudge.dog)
		if position < 0 or grudge.other_dog == null:
			continue
		save.grudge_dogs.append(position)
		save.grudge_opponents.append(grudge.other_dog)
		save.grudge_rivals.append(grudge.rival)
	save.petted = _positions(petted_today)
	save.treated = _positions(treated_today)
	save.checked = _positions(checked_this_week)
	save.trained = _positions(trained_this_week)
	save.feast_served = feast_served
	save.red_notice_week = red_notice_week
	save.bailout_week = bailout_week
	save.rng_seed = rng.seed
	save.rng_state = rng.state
	# Written beside the save first, so a crash half-way never ruins the old one.
	var draft_path: String = save_path.get_basename() + ".new.tres"
	if ResourceSaver.save(save, draft_path) != OK:
		push_warning("Could not write the save to %s" % draft_path)
		return false
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	if DirAccess.rename_absolute(draft_path, save_path) != OK:
		push_warning("Could not move the save to %s" % save_path)
		return false
	game_saved.emit()
	return true


## Carries on from the save: the kennel as it was left, paused. Returns false (and
## changes nothing) when there is no save that can be used.
func load_game() -> bool:
	var save: SaveGame = _read_save()
	if save == null:
		return false
	rng.seed = save.rng_seed
	rng.state = save.rng_state
	clock.restore(save.week, save.day, save.day_elapsed, save.speed, save.fight_night)
	clock.paused = true
	# On a saved fight night the card is drawn up again on the next tick.
	_fight_card_announced = false
	_resume_after_event = false
	bouts.clear()
	current_bout = null
	pending_event = null
	owned_dogs = _loaded_dogs(save.owned_dogs)
	market_stock = _loaded_dogs(save.market_stock)
	events_this_week = save.events_this_week
	recent_event_ids.assign(save.recent_event_ids)
	odds_boost = save.odds_boost
	purse_share = save.purse_share
	debt_due = save.debt_due
	benched_dogs = _dogs_at(save.benched)
	grudges.clear()
	var rivals_dogs: Array[DogData] = _loaded_dogs(save.grudge_opponents)
	for i: int in save.grudge_dogs.size():
		var position: int = save.grudge_dogs[i]
		if position < 0 or position >= owned_dogs.size():
			continue
		var grudge: ActiveEvent = ActiveEvent.new()
		grudge.dog = owned_dogs[position]
		grudge.other_dog = rivals_dogs[i]
		grudge.rival = save.grudge_rivals[i]
		grudges.append(grudge)
	petted_today = _dogs_at(save.petted)
	treated_today = _dogs_at(save.treated)
	checked_this_week = _dogs_at(save.checked)
	trained_this_week = _dogs_at(save.trained)
	feast_served = save.feast_served
	red_notice_week = save.red_notice_week
	bailout_week = save.bailout_week
	money = save.money
	dogs_changed.emit()
	market_changed.emit()
	date_changed.emit(week, day)
	speed_changed.emit(speed)
	paused_changed.emit(paused)
	return true


func delete_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)


func _read_save() -> SaveGame:
	if not FileAccess.file_exists(save_path):
		return null
	var save: SaveGame = ResourceLoader.load(save_path, "", ResourceLoader.CACHE_MODE_IGNORE) as SaveGame
	if save == null or not save.is_valid():
		return null
	return save


## Fresh copies of saved dogs, so play never touches the loaded file's own objects.
func _loaded_dogs(saved: Array[DogData]) -> Array[DogData]:
	var dogs: Array[DogData] = []
	for saved_dog: DogData in saved:
		var dog: DogData = saved_dog.duplicate() as DogData
		dog.injuries = saved_dog.injuries.duplicate()
		# The same breed object the rest of the game uses.
		var breed: BreedData = BreedCatalog.by_id(saved_dog.breed.id)
		if breed != null:
			dog.breed = breed
		dogs.append(dog)
	return dogs


func _positions(dogs: Array[DogData]) -> Array[int]:
	var positions: Array[int] = []
	for dog: DogData in dogs:
		var position: int = owned_dogs.find(dog)
		if position >= 0:
			positions.append(position)
	return positions


func _dogs_at(positions: Array[int]) -> Array[DogData]:
	var dogs: Array[DogData] = []
	for position: int in positions:
		if position >= 0 and position < owned_dogs.size():
			dogs.append(owned_dogs[position])
	return dogs


# --- Internals ---


func _pay_for_day() -> void:
	var food: int = Economy.total_daily_food(owned_dogs)
	money -= food
	for dog: DogData in owned_dogs:
		dog.health = mini(100, dog.health + DAILY_RECOVERY)
	_reset_day_effects()
	day_passed.emit(food)


## Grudge matches first, then one bout per weight class the player has dogs in,
## then extras for crowded classes.
func _build_fight_card() -> void:
	bouts.clear()
	for grudge: ActiveEvent in grudges:
		if not grudge.dog in owned_dogs or grudge.dog.breed == null:
			continue
		var grudge_bout: Bout = Bout.new()
		grudge_bout.weight_class = grudge.dog.breed.weight_class
		grudge_bout.opponent = grudge.other_dog
		grudge_bout.opponent_kennel = grudge.rival
		grudge_bout.grudge = true
		grudge_bout.required_dog = grudge.dog
		grudge_bout.purse_multiplier = GRUDGE_PURSE_MULTIPLIER
		bouts.append(grudge_bout)
	var regular_bouts: int = 0
	var per_class: Dictionary[BreedData.WeightClass, int] = {}
	for dog: DogData in owned_dogs:
		if dog.breed != null:
			per_class[dog.breed.weight_class] = per_class.get(dog.breed.weight_class, 0) + 1
	var taken: Array[String] = _dog_names_in_use()
	for extra_round: int in MAX_BOUTS:
		for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
			if regular_bouts >= MAX_BOUTS or per_class.get(weight_class, 0) <= extra_round:
				continue
			regular_bouts += 1
			var bout: Bout = Bout.new()
			bout.weight_class = weight_class
			# Each bout is made for one of your dogs, best first, and matched to it.
			var made_for: int = Matchmaker.dog_level_for_slot(_levels_in_class(weight_class), extra_round)
			var level: int = Matchmaker.rival_level(made_for, week, rng)
			bout.opponent = _random_dog(weight_class, taken, level, Matchmaker.rival_scale(week))
			bout.opponent_kennel = NamePool.kennel_name(rng)
			taken.append(bout.opponent.name)
			bouts.append(bout)


func _levels_in_class(weight_class: BreedData.WeightClass) -> Array[int]:
	var levels: Array[int] = []
	for dog: DogData in owned_dogs:
		if dog.breed != null and dog.breed.weight_class == weight_class:
			levels.append(dog.level)
	return levels


func _random_dog(
	weight_class: BreedData.WeightClass, taken: Array[String], level: int = 1, scale: float = 1.0
) -> DogData:
	var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
	var breed: BreedData = breeds[rng.randi_range(0, breeds.size() - 1)]
	var dog: DogData = DogFactory.create(breed, NamePool.dog_name(rng, taken), rng)
	Matchmaker.apply_scale(dog, scale)
	if level > 1:
		DogProgress.add_xp(dog, (level - 1) * DogProgress.XP_PER_LEVEL)
		dog.wins = rng.randi_range(level - 1, level * 2)
		dog.losses = rng.randi_range(0, level)
	return dog


func _dog_names_in_use() -> Array[String]:
	var names: Array[String] = []
	for dog: DogData in owned_dogs:
		names.append(dog.name)
	for dog: DogData in market_stock:
		names.append(dog.name)
	return names
