class_name DogData
extends Resource
## One fighter in the kennel.
## Combat stats: max_hp (about 60-140), damage, stamina and speed (1-100).

enum Archetype { TANK, BITER, SPEEDSTER }

const STAT_MIN: int = 1
const STAT_MAX: int = 100
const HP_MAX: int = 200
## HP runs on a bigger scale than the other stats; this brings it level for ratings.
const HP_RATING_DIVISOR: float = 1.3
const ARCHETYPE_NAMES: Dictionary[Archetype, String] = {
	Archetype.TANK: "Tank",
	Archetype.BITER: "Biter",
	Archetype.SPEEDSTER: "Speedster",
}

@export var name: String = ""
@export var breed: BreedData
@export var archetype: Archetype = Archetype.TANK

@export_group("Combat stats")
## Hit points at full health.
@export_range(1, 200) var max_hp: int = 80
## Power of each hit.
@export_range(1, 100) var damage: int = 50
## How long the dog keeps its pace in a fight.
@export_range(1, 100) var stamina: int = 50
## Who moves first and how often.
@export_range(1, 100) var speed: int = 50

@export_group("Personality")
@export_range(1, 100) var temper: int = 50
@export_range(1, 100) var loyalty: int = 50

@export_group("Condition")
## Current condition as a percentage of full health.
@export_range(0, 100) var health: int = 100
@export var injuries: Array[String] = []

@export_group("Career")
@export_range(1, 20) var level: int = 1
## Experience toward the next level. See DogProgress.
@export_range(0, 100) var xp: int = 0
@export_range(0, 9999) var wins: int = 0
@export_range(0, 9999) var losses: int = 0
## Market value in dollars.
@export_range(0, 1000000) var value: int = 100


## One number for a stat line, on the same 1-100 scale as the stats.
static func rating_of(hp: int, dmg: int, sta: int, spd: int) -> int:
	return roundi((hp / HP_RATING_DIVISOR + dmg + sta + spd) / 4.0)


func archetype_name() -> String:
	return ARCHETYPE_NAMES[archetype]


func breed_name() -> String:
	return breed.breed_name if breed != null else "Mixed"


func weight_class_short() -> String:
	return breed.weight_class_short() if breed != null else "-"


func record_text() -> String:
	return "%d-%d" % [wins, losses]


func overall_rating() -> int:
	return rating_of(max_hp, damage, stamina, speed)


## Hit points the dog walks into a fight with, given its condition.
func current_hp() -> int:
	return roundi(max_hp * health / 100.0)


func is_injured() -> bool:
	return not injuries.is_empty()
