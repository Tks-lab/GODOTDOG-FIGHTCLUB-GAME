extends GutTest

const DOG_PATHS: Array[String] = [
	"res://data/dogs/brick.tres",
	"res://data/dogs/snapper.tres",
	"res://data/dogs/dash.tres",
]


func test_sample_dogs_load_with_a_breed() -> void:
	for path: String in DOG_PATHS:
		var dog: DogData = load(path) as DogData
		assert_not_null(dog, "%s should load as DogData" % path)
		assert_not_null(dog.breed, "%s has a breed" % path)
		assert_ne(dog.name, "", "%s has a name" % path)


func test_sample_dog_stats_are_in_range() -> void:
	for path: String in DOG_PATHS:
		var dog: DogData = load(path) as DogData
		var stats: Array[int] = [dog.damage, dog.stamina, dog.speed, dog.temper, dog.loyalty]
		for stat: int in stats:
			assert_between(stat, DogData.STAT_MIN, DogData.STAT_MAX, "%s stat in range" % dog.name)
		assert_between(dog.max_hp, 1, DogData.HP_MAX, "%s max HP in range" % dog.name)
		assert_between(dog.health, 0, 100, "%s health in range" % dog.name)


func test_starter_dogs_stay_close_to_their_breed() -> void:
	for path: String in DOG_PATHS:
		var dog: DogData = load(path) as DogData
		assert_almost_eq(float(dog.max_hp), float(dog.breed.base_hp), dog.breed.base_hp * 0.1, "%s HP" % dog.name)
		assert_almost_eq(float(dog.damage), float(dog.breed.base_damage), dog.breed.base_damage * 0.1, "%s damage" % dog.name)
		assert_almost_eq(float(dog.stamina), float(dog.breed.base_stamina), dog.breed.base_stamina * 0.1, "%s stamina" % dog.name)
		assert_almost_eq(float(dog.speed), float(dog.breed.base_speed), dog.breed.base_speed * 0.1, "%s speed" % dog.name)


func test_starter_dogs_share_a_weight_class_and_cover_all_archetypes() -> void:
	var seen: Dictionary[DogData.Archetype, bool] = {}
	for path: String in DOG_PATHS:
		var dog: DogData = load(path) as DogData
		seen[dog.archetype] = true
		assert_eq(dog.breed.weight_class, BreedData.WeightClass.MIDDLEWEIGHT, "%s is a middleweight" % dog.name)
	assert_eq(seen.size(), 3, "tank, biter and speedster are all covered")


func test_rating_puts_hp_on_the_same_scale() -> void:
	assert_eq(DogData.rating_of(130, 50, 50, 50), 63, "(100 + 150) / 4")
	var dog: DogData = DogData.new()
	dog.max_hp = 104
	dog.damage = 60
	dog.stamina = 40
	dog.speed = 60
	assert_eq(dog.overall_rating(), 60)


func test_current_hp_follows_condition() -> void:
	var dog: DogData = DogData.new()
	dog.max_hp = 90
	dog.health = 50
	assert_eq(dog.current_hp(), 45)


func test_dog_without_breed_is_mixed() -> void:
	var dog: DogData = DogData.new()
	assert_eq(dog.breed_name(), "Mixed")
	assert_eq(dog.weight_class_short(), "-")


func test_record_text_and_injury_flag() -> void:
	var dog: DogData = DogData.new()
	dog.wins = 3
	dog.losses = 1
	assert_eq(dog.record_text(), "3-1")
	assert_false(dog.is_injured())
	dog.injuries.append("Sprained paw")
	assert_true(dog.is_injured())
