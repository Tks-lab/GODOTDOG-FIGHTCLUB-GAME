class_name DogFactory
extends RefCounted
## Builds individual dogs from a breed. Pure: pass in the RNG.

## Each combat stat lands within this fraction of the breed's base.
const DEFAULT_VARIANCE: float = 0.1
const VALUE_BASE: int = 100
const VALUE_PER_RATING: int = 4


static func create(
	breed: BreedData, dog_name: String, rng: RandomNumberGenerator, variance: float = DEFAULT_VARIANCE
) -> DogData:
	var dog: DogData = DogData.new()
	dog.name = dog_name
	dog.breed = breed
	dog.archetype = breed.archetype as DogData.Archetype
	dog.max_hp = _roll(breed.base_hp, variance, DogData.HP_MAX, rng)
	dog.damage = _roll(breed.base_damage, variance, DogData.STAT_MAX, rng)
	dog.stamina = _roll(breed.base_stamina, variance, DogData.STAT_MAX, rng)
	dog.speed = _roll(breed.base_speed, variance, DogData.STAT_MAX, rng)
	dog.temper = rng.randi_range(20, 80)
	dog.loyalty = rng.randi_range(30, 70)
	dog.value = value_of(dog)
	return dog


static func value_of(dog: DogData) -> int:
	return VALUE_BASE + dog.overall_rating() * VALUE_PER_RATING


static func _roll(base: int, variance: float, stat_max: int, rng: RandomNumberGenerator) -> int:
	var factor: float = 1.0 + rng.randf_range(-variance, variance)
	return clampi(roundi(base * factor), DogData.STAT_MIN, stat_max)
