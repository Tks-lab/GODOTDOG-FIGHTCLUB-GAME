extends Node
## Autoload "GameState": the single source of truth for the running game.
## Time lives in a pure WeekClock; costs, fights and rewards come from pure classes.

signal money_changed(new_amount: int)
signal date_changed(new_week: int, new_day: int)
signal speed_changed(new_speed: int)
signal paused_changed(is_paused: bool)
signal police_heat_changed(new_heat: float)
signal dogs_changed
signal market_changed
## A day ended and food was paid for.
signal day_passed(food_cost: int)
## Day 7 began. The clock is frozen until finish_fight_card().
signal fight_card_due(card_week: int)
## A new week began and last week's training and vet bills were paid.
signal week_started(upkeep_cost: int)

const PLAYER_NAME: String = "Lova"
const START_YEAR: int = 2040
const WEEKS_PER_YEAR: int = 52
const STARTING_MONEY: int = 1000
const DAYS_PER_WEEK: int = WeekClock.DAYS_PER_WEEK
const SPEEDS: Array[int] = WeekClock.SPEEDS
const HEAT_MAX: float = 100.0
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
const DAILY_RECOVERY: int = 4
const HEAT_PER_FIGHT: float = 2.0
const HEAT_PER_BET_DOLLAR: float = 0.01
const HEAT_COOLDOWN_PER_DAY: float = 0.5
## Rival dogs gain a level every this many weeks.
const WEEKS_PER_RIVAL_LEVEL: int = 3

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

## 0-100. High heat brings police events.
var police_heat: float = 0.0:
	set(value):
		police_heat = clampf(value, 0.0, HEAT_MAX)
		police_heat_changed.emit(police_heat)

var owned_dogs: Array[DogData] = []
## Dogs for sale this week.
var market_stock: Array[DogData] = []
## Tonight's fight card. Empty except on fight day.
var bouts: Array[Bout] = []
## The bout the arena scene should play.
var current_bout: Bout

var _fight_card_announced: bool = false


func _ready() -> void:
	new_game()


func _process(delta: float) -> void:
	advance_time(delta)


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
	money = STARTING_MONEY
	police_heat = 0.0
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
	var days_passed: int = clock.advance(delta)
	for i: int in days_passed:
		_pay_for_day()
	if days_passed > 0:
		date_changed.emit(week, day)
	if clock.fight_card_pending and not _fight_card_announced:
		_fight_card_announced = true
		_build_fight_card()
		fight_card_due.emit(week)


## Call when the fight card is over: pays day 7 food plus the week's
## training and vet bills, heals injuries, restocks the market, starts the next week.
func finish_fight_card() -> void:
	if not clock.fight_card_pending:
		return
	_pay_for_day()
	var upkeep: int = Economy.total_weekly_upkeep(owned_dogs)
	money -= upkeep
	for dog: DogData in owned_dogs:
		# The vet bill above covers treatment.
		dog.injuries.clear()
	clock.finish_fight_card()
	_fight_card_announced = false
	bouts.clear()
	current_bout = null
	refresh_market()
	dogs_changed.emit()
	date_changed.emit(week, day)
	week_started.emit(upkeep)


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
	if dog.health < MIN_FIGHT_CONDITION:
		return false
	for other: Bout in bouts:
		if other != bout and other.player_dog == dog:
			return false
	return true


## Puts a dog and a bet on a bout and works out the bookie's odds.
func enter_bout(bout: Bout, dog: DogData, bet: int) -> void:
	bout.player_dog = dog
	bout.bet = clampi(bet, 0, maxi(money, 0))
	bout.odds = FightRewards.odds_for(FightRewards.estimate_win_chance(dog, bout.opponent, rng))


## Runs the fight and applies every consequence. The arena only replays the result.
func resolve_bout(bout: Bout) -> FightResult:
	if bout.is_done() or bout.player_dog == null:
		return bout.result
	var dog: DogData = bout.player_dog
	var result: FightResult = FightSim.simulate(dog, bout.opponent, rng)
	bout.result = result
	var won: bool = result.winner == 0
	bout.purse_won = FightRewards.purse(bout.weight_class, won, result.hype)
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
	police_heat += HEAT_PER_FIGHT + bout.bet * HEAT_PER_BET_DOLLAR
	dogs_changed.emit()
	return result


func bouts_left() -> int:
	var left: int = 0
	for bout: Bout in bouts:
		if not bout.is_done():
			left += 1
	return left


# --- Internals ---


func _pay_for_day() -> void:
	var food: int = Economy.total_daily_food(owned_dogs)
	money -= food
	for dog: DogData in owned_dogs:
		dog.health = mini(100, dog.health + DAILY_RECOVERY)
	police_heat -= HEAT_COOLDOWN_PER_DAY
	day_passed.emit(food)


## One bout per weight class the player has dogs in, then extras for crowded classes.
func _build_fight_card() -> void:
	bouts.clear()
	var per_class: Dictionary[BreedData.WeightClass, int] = {}
	for dog: DogData in owned_dogs:
		if dog.breed != null:
			per_class[dog.breed.weight_class] = per_class.get(dog.breed.weight_class, 0) + 1
	var taken: Array[String] = _dog_names_in_use()
	for extra_round: int in MAX_BOUTS:
		for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
			if bouts.size() >= MAX_BOUTS or per_class.get(weight_class, 0) <= extra_round:
				continue
			var bout: Bout = Bout.new()
			bout.weight_class = weight_class
			bout.opponent = _random_dog(weight_class, taken, rival_level())
			bout.opponent_kennel = NamePool.kennel_name(rng)
			taken.append(bout.opponent.name)
			bouts.append(bout)


func rival_level() -> int:
	return 1 + floori((week - 1) / float(WEEKS_PER_RIVAL_LEVEL))


func _random_dog(weight_class: BreedData.WeightClass, taken: Array[String], level: int = 1) -> DogData:
	var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
	var breed: BreedData = breeds[rng.randi_range(0, breeds.size() - 1)]
	var dog: DogData = DogFactory.create(breed, NamePool.dog_name(rng, taken), rng)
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
