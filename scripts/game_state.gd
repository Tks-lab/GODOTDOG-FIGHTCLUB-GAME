extends Node
## Autoload "GameState": the single source of truth for the running game.
## Time lives in a pure WeekClock; costs come from the pure Economy class.

signal money_changed(new_amount: int)
signal date_changed(new_week: int, new_day: int)
signal speed_changed(new_speed: int)
signal paused_changed(is_paused: bool)
signal police_heat_changed(new_heat: float)
signal dogs_changed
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

var clock: WeekClock = WeekClock.new()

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

var _fight_card_announced: bool = false


func _ready() -> void:
	new_game()


func _process(delta: float) -> void:
	advance_time(delta)


## Starts a fresh game, paused on week 1 day 1.
func new_game() -> void:
	clock.reset()
	clock.paused = true
	_fight_card_announced = false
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
		fight_card_due.emit(week)


## Call when the fight card is over: pays day 7 food plus the week's
## training and vet bills, then starts the next week.
func finish_fight_card() -> void:
	if not clock.fight_card_pending:
		return
	_pay_for_day()
	var upkeep: int = Economy.total_weekly_upkeep(owned_dogs)
	money -= upkeep
	clock.finish_fight_card()
	_fight_card_announced = false
	date_changed.emit(week, day)
	week_started.emit(upkeep)


func day_fraction() -> float:
	return clock.day_fraction()


func add_dog(dog: DogData) -> void:
	owned_dogs.append(dog)
	dogs_changed.emit()


func remove_dog(dog: DogData) -> void:
	owned_dogs.erase(dog)
	dogs_changed.emit()


func _pay_for_day() -> void:
	var food: int = Economy.total_daily_food(owned_dogs)
	money -= food
	day_passed.emit(food)
