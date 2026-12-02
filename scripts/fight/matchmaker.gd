class_name Matchmaker
extends RefCounted
## Pure rules for who the kennel is matched against. The promoters want close fights,
## so a rival is picked around the level of the dog it is meant for, not by the calendar,
## and a new kennel's first weeks are against rookies who are still a little green.

## Rivals in the first weeks are level 1 and slightly weaker: stat scale by week.
const ROOKIE_SCALE: Array[float] = [0.95, 0.97, 0.99]
## Chance that a rival is one level below, or one above, the dog it is matched to.
const EASIER_CHANCE: float = 0.3
const HARDER_CHANCE: float = 0.2
const MAX_LEVEL: int = 20


static func is_rookie_week(week: int) -> bool:
	return week <= ROOKIE_SCALE.size()


## How strong a rival's stats are next to a normal dog of its breed and level.
static func rival_scale(week: int) -> float:
	if is_rookie_week(week):
		return ROOKIE_SCALE[maxi(week, 1) - 1]
	return 1.0


## The level of the dog a bout is made for: the `slot`-th best of the kennel's dogs
## in that weight class (0 is the best). 1 if there are none.
static func dog_level_for_slot(levels: Array[int], slot: int) -> int:
	if levels.is_empty():
		return 1
	var sorted: Array[int] = levels.duplicate()
	sorted.sort()
	sorted.reverse()
	return sorted[clampi(slot, 0, sorted.size() - 1)]


## The level of the rival sent out against a dog of `dog_level`.
static func rival_level(dog_level: int, week: int, rng: RandomNumberGenerator) -> int:
	if is_rookie_week(week):
		return 1
	var roll: float = rng.randf()
	var level: int = dog_level
	if roll < EASIER_CHANCE:
		level -= 1
	elif roll >= 1.0 - HARDER_CHANCE:
		level += 1
	return clampi(level, 1, MAX_LEVEL)


## Scales a freshly made rival's combat stats (rookie weeks).
static func apply_scale(dog: DogData, scale: float) -> void:
	if is_equal_approx(scale, 1.0):
		return
	dog.max_hp = clampi(roundi(dog.max_hp * scale), DogData.STAT_MIN, DogData.HP_MAX)
	dog.damage = clampi(roundi(dog.damage * scale), DogData.STAT_MIN, DogData.STAT_MAX)
	dog.stamina = clampi(roundi(dog.stamina * scale), DogData.STAT_MIN, DogData.STAT_MAX)
	dog.speed = clampi(roundi(dog.speed * scale), DogData.STAT_MIN, DogData.STAT_MAX)
