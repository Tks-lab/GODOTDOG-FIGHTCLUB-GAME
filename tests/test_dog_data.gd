extends GutTest

const DOG_PATHS: Array[String] = [
	"res://data/dogs/brick.tres",
	"res://data/dogs/snapper.tres",
	"res://data/dogs/dash.tres",
]


func test_sample_dogs_load_as_dog_data() -> void:
	for path: String in DOG_PATHS:
		var dog: DogData = load(path) as DogData
		assert_not_null(dog, "%s should load as DogData" % path)


func test_sample_dog_stats_are_in_range() -> void:
	for path: String in DOG_PATHS:
		var dog: DogData = load(path) as DogData
		var stats: Array[int] = [dog.strength, dog.speed, dog.stamina, dog.bite, dog.temper, dog.loyalty]
		for stat: int in stats:
			assert_between(stat, DogData.STAT_MIN, DogData.STAT_MAX, "%s stat in range" % dog.name)
		assert_between(dog.health, 0, 100, "%s health in range" % dog.name)
		assert_ne(dog.name, "", "%s has a name" % path)


func test_each_archetype_has_a_sample_dog() -> void:
	var seen: Dictionary[DogData.Archetype, bool] = {}
	for path: String in DOG_PATHS:
		seen[(load(path) as DogData).archetype] = true
	assert_eq(seen.size(), 3, "tank, biter and speedster are all covered")


func test_overall_rating_averages_combat_stats() -> void:
	var dog: DogData = DogData.new()
	dog.strength = 80
	dog.speed = 40
	dog.stamina = 60
	dog.bite = 20
	assert_eq(dog.overall_rating(), 50)


func test_record_text_and_injury_flag() -> void:
	var dog: DogData = DogData.new()
	dog.wins = 3
	dog.losses = 1
	assert_eq(dog.record_text(), "3-1")
	assert_false(dog.is_injured())
	dog.injuries.append("Sprained paw")
	assert_true(dog.is_injured())
