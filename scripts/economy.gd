class_name Economy
extends RefCounted
## Pure money math for running the kennel. All amounts are whole dollars.

const FOOD_BASE: int = 3
## A dog eats a dollar more a day for every this many hit points.
const FOOD_HP_PER_DOLLAR: float = 14.0
const TRAINING_BASE: int = 15
const VET_PER_INJURY: int = 15


## Bigger dogs eat more. Max HP tracks body weight.
static func daily_food_cost(dog: DogData) -> int:
	return FOOD_BASE + floori(dog.max_hp / FOOD_HP_PER_DOLLAR)


## Better fighters need pricier coaching.
static func weekly_training_cost(dog: DogData) -> int:
	return TRAINING_BASE + floori(dog.overall_rating() / 2.0)


## Each injury has a flat fee; missing health adds a check-up charge.
static func weekly_vet_cost(dog: DogData) -> int:
	return dog.injuries.size() * VET_PER_INJURY + floori((100 - dog.health) / 2.0)


static func weekly_upkeep_cost(dog: DogData) -> int:
	return weekly_training_cost(dog) + weekly_vet_cost(dog)


static func total_daily_food(dogs: Array[DogData]) -> int:
	var total: int = 0
	for dog: DogData in dogs:
		total += daily_food_cost(dog)
	return total


static func total_weekly_upkeep(dogs: Array[DogData]) -> int:
	var total: int = 0
	for dog: DogData in dogs:
		total += weekly_upkeep_cost(dog)
	return total
