class_name KennelCare
extends RefCounted
## Pure rules for looking after dogs in the yard: what each kind of care costs
## and what it does to a dog. GameState decides who has had what today.

## The four things the coach can drill.
enum Stat { HP, DAMAGE, STAMINA, SPEED }

const STAT_NAMES: Dictionary[Stat, String] = {
	Stat.HP: "HP",
	Stat.DAMAGE: "Damage",
	Stat.STAMINA: "Stamina",
	Stat.SPEED: "Speed",
}
const STAT_SHORT: Dictionary[Stat, String] = {
	Stat.HP: "HP",
	Stat.DAMAGE: "DMG",
	Stat.STAMINA: "STA",
	Stat.SPEED: "SPD",
}

## A pat on the head: free, the dog likes you more.
const PET_LOYALTY: int = 2
## A treat: a few dollars, a little condition back.
const TREAT_COST: int = 8
const TREAT_CONDITION: int = 5
const TREAT_LOYALTY: int = 1
## A check-up with the vet: treats injuries and brings condition up.
const CHECKUP_BASE: int = 25
const CHECKUP_PER_INJURY: int = 15
const CHECKUP_CONDITION: int = 30
## A session with the coach: one stat goes up, the dog comes out tired.
const TRAINING_BASE: int = 60
const TRAINING_PER_LEVEL: int = 10
const TRAINING_CONDITION_COST: int = 15
const TRAINING_MIN_CONDITION: int = 40
## HP runs on a bigger scale than the other stats, so it gains more.
const TRAINING_GAIN: Dictionary[Stat, int] = {
	Stat.HP: 3,
	Stat.DAMAGE: 2,
	Stat.STAMINA: 2,
	Stat.SPEED: 2,
}
## Steak night: the cook feeds the whole kennel.
const FEAST_PER_DOG: int = 12
const FEAST_CONDITION: int = 10


static func stat_value(dog: DogData, stat: Stat) -> int:
	match stat:
		Stat.HP:
			return dog.max_hp
		Stat.DAMAGE:
			return dog.damage
		Stat.STAMINA:
			return dog.stamina
		_:
			return dog.speed


static func stat_cap(stat: Stat) -> int:
	return DogData.HP_MAX if stat == Stat.HP else DogData.STAT_MAX


# --- Petting and treats ---


static func pet(dog: DogData) -> void:
	dog.loyalty = mini(DogData.STAT_MAX, dog.loyalty + PET_LOYALTY)


static func give_treat(dog: DogData) -> void:
	dog.health = mini(100, dog.health + TREAT_CONDITION)
	dog.loyalty = mini(DogData.STAT_MAX, dog.loyalty + TREAT_LOYALTY)


# --- The vet ---


static func needs_checkup(dog: DogData) -> bool:
	return dog.is_injured() or dog.health < 100


static func checkup_cost(dog: DogData) -> int:
	return CHECKUP_BASE + dog.injuries.size() * CHECKUP_PER_INJURY


static func checkup(dog: DogData) -> void:
	dog.injuries.clear()
	dog.health = mini(100, dog.health + CHECKUP_CONDITION)


# --- The coach ---


## Better fighters need pricier coaching.
static func training_cost(dog: DogData) -> int:
	return TRAINING_BASE + TRAINING_PER_LEVEL * (dog.level - 1)


## A dog trains when it is fit, unhurt and has room to grow in that stat.
static func can_train(dog: DogData, stat: Stat) -> bool:
	return (
		not dog.is_injured()
		and dog.health >= TRAINING_MIN_CONDITION
		and stat_value(dog, stat) < stat_cap(stat)
	)


## Returns how much the stat went up.
static func train(dog: DogData, stat: Stat) -> int:
	var before: int = stat_value(dog, stat)
	var after: int = mini(stat_cap(stat), before + TRAINING_GAIN[stat])
	match stat:
		Stat.HP:
			dog.max_hp = after
		Stat.DAMAGE:
			dog.damage = after
		Stat.STAMINA:
			dog.stamina = after
		_:
			dog.speed = after
	dog.health = maxi(FightRewards.CONDITION_FLOOR, dog.health - TRAINING_CONDITION_COST)
	return after - before


# --- The cook ---


static func feast_cost(dogs: Array[DogData]) -> int:
	return FEAST_PER_DOG * dogs.size()


static func feast(dogs: Array[DogData]) -> void:
	for dog: DogData in dogs:
		dog.health = mini(100, dog.health + FEAST_CONDITION)
