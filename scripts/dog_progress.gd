class_name DogProgress
extends RefCounted
## Pure experience and levelling rules.

const XP_PER_LEVEL: int = 100
const MAX_LEVEL: int = 20
const HP_PER_LEVEL: int = 3
const STAT_PER_LEVEL: int = 1
## The stat a style favours gets this much extra on each level.
const STYLE_BONUS: int = 1
const VALUE_PER_LEVEL: int = 40


## Adds experience and applies any level-ups. Returns how many levels were gained.
static func add_xp(dog: DogData, amount: int) -> int:
	var gained: int = 0
	dog.xp += amount
	while dog.xp >= XP_PER_LEVEL and dog.level < MAX_LEVEL:
		dog.xp -= XP_PER_LEVEL
		_level_up(dog)
		gained += 1
	if dog.level >= MAX_LEVEL:
		dog.xp = mini(dog.xp, XP_PER_LEVEL)
	return gained


static func _level_up(dog: DogData) -> void:
	dog.level += 1
	dog.max_hp = mini(dog.max_hp + HP_PER_LEVEL, DogData.HP_MAX)
	dog.damage = mini(dog.damage + STAT_PER_LEVEL, DogData.STAT_MAX)
	dog.stamina = mini(dog.stamina + STAT_PER_LEVEL, DogData.STAT_MAX)
	dog.speed = mini(dog.speed + STAT_PER_LEVEL, DogData.STAT_MAX)
	match dog.archetype:
		DogData.Archetype.TANK:
			dog.max_hp = mini(dog.max_hp + STYLE_BONUS * 2, DogData.HP_MAX)
		DogData.Archetype.BITER:
			dog.damage = mini(dog.damage + STYLE_BONUS, DogData.STAT_MAX)
		DogData.Archetype.SPEEDSTER:
			dog.speed = mini(dog.speed + STYLE_BONUS, DogData.STAT_MAX)
	dog.value += VALUE_PER_LEVEL
