class_name DogData
extends Resource
## One fighter in the kennel. Stats run 1-100 unless noted.

enum Archetype { TANK, BITER, SPEEDSTER }

const STAT_MIN: int = 1
const STAT_MAX: int = 100
const ARCHETYPE_NAMES: Dictionary[Archetype, String] = {
	Archetype.TANK: "Tank",
	Archetype.BITER: "Biter",
	Archetype.SPEEDSTER: "Speedster",
}

@export var name: String = ""
@export var archetype: Archetype = Archetype.TANK

@export_group("Stats")
@export_range(1, 100) var strength: int = 50
@export_range(1, 100) var speed: int = 50
@export_range(1, 100) var stamina: int = 50
@export_range(1, 100) var bite: int = 50
@export_range(1, 100) var temper: int = 50
@export_range(1, 100) var loyalty: int = 50

@export_group("Condition")
@export_range(0, 100) var health: int = 100
@export var injuries: Array[String] = []

@export_group("Career")
@export_range(0, 9999) var wins: int = 0
@export_range(0, 9999) var losses: int = 0
## Market value in dollars.
@export_range(0, 1000000) var value: int = 100


func archetype_name() -> String:
	return ARCHETYPE_NAMES[archetype]


func record_text() -> String:
	return "%d-%d" % [wins, losses]


## Average of the four combat stats, 1-100.
func overall_rating() -> int:
	return roundi((strength + speed + stamina + bite) / 4.0)


func is_injured() -> bool:
	return not injuries.is_empty()
