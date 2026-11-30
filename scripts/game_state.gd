extends Node
## Autoload "GameState": the single source of truth for the running game.

signal money_changed(new_amount: int)
signal date_changed(new_week: int, new_day: int)
signal speed_changed(new_speed: int)
signal police_heat_changed(new_heat: float)
signal dogs_changed

const STARTING_MONEY: int = 1000
const DAYS_PER_WEEK: int = 7
const SPEEDS: Array[int] = [1, 2, 4]
const HEAT_MAX: float = 100.0
const STARTER_DOG_PATHS: Array[String] = [
	"res://data/dogs/brick.tres",
	"res://data/dogs/snapper.tres",
	"res://data/dogs/dash.tres",
]

var money: int = STARTING_MONEY:
	set(value):
		money = value
		money_changed.emit(money)

var week: int = 1:
	set(value):
		week = maxi(value, 1)
		date_changed.emit(week, day)

## Day of the week, 1-7. Fight card happens on day 7.
var day: int = 1:
	set(value):
		day = clampi(value, 1, DAYS_PER_WEEK)
		date_changed.emit(week, day)

## Time multiplier: one of SPEEDS.
var speed: int = 1:
	set(value):
		speed = value if value in SPEEDS else 1
		speed_changed.emit(speed)

## 0-100. High heat brings police events.
var police_heat: float = 0.0:
	set(value):
		police_heat = clampf(value, 0.0, HEAT_MAX)
		police_heat_changed.emit(police_heat)

var owned_dogs: Array[DogData] = []


func _ready() -> void:
	new_game()


func new_game() -> void:
	money = STARTING_MONEY
	week = 1
	day = 1
	speed = 1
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


func add_dog(dog: DogData) -> void:
	owned_dogs.append(dog)
	dogs_changed.emit()


func remove_dog(dog: DogData) -> void:
	owned_dogs.erase(dog)
	dogs_changed.emit()
