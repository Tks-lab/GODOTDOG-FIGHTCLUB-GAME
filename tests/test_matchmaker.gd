extends GutTest
## Who the kennel is matched against.

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 2040


func test_the_first_weeks_are_against_green_rookies() -> void:
	for week: int in range(1, Matchmaker.ROOKIE_SCALE.size() + 1):
		assert_true(Matchmaker.is_rookie_week(week))
		assert_lt(Matchmaker.rival_scale(week), 1.0, "week %d rivals are a little weaker" % week)
		assert_eq(Matchmaker.rival_level(5, week, _rng), 1, "and level 1 whoever you send")
	assert_gt(Matchmaker.rival_scale(2), Matchmaker.rival_scale(1), "less so each week")


func test_after_that_rivals_are_at_full_strength() -> void:
	var week: int = Matchmaker.ROOKIE_SCALE.size() + 1
	assert_false(Matchmaker.is_rookie_week(week))
	assert_eq(Matchmaker.rival_scale(week), 1.0)
	assert_eq(Matchmaker.rival_scale(40), 1.0)


func test_a_rival_is_within_a_level_of_the_dog() -> void:
	var seen: Dictionary[int, int] = {}
	for n: int in 300:
		var level: int = Matchmaker.rival_level(6, 10, _rng)
		seen[level] = seen.get(level, 0) + 1
	assert_eq(seen.size(), 3, "one below, the same, one above")
	assert_true(seen.has(5) and seen.has(6) and seen.has(7))
	assert_gt(seen[6], seen[5], "the same level is the usual match")
	assert_gt(seen[5], seen[7], "an easier night is likelier than a harder one")


func test_rival_levels_stay_in_range() -> void:
	for n: int in 100:
		assert_gte(Matchmaker.rival_level(1, 10, _rng), 1)
		assert_lte(Matchmaker.rival_level(Matchmaker.MAX_LEVEL, 10, _rng), Matchmaker.MAX_LEVEL)


func test_each_bout_is_made_for_one_of_your_dogs_best_first() -> void:
	var levels: Array[int] = [2, 7, 4]
	assert_eq(Matchmaker.dog_level_for_slot(levels, 0), 7)
	assert_eq(Matchmaker.dog_level_for_slot(levels, 1), 4)
	assert_eq(Matchmaker.dog_level_for_slot(levels, 2), 2)
	assert_eq(Matchmaker.dog_level_for_slot(levels, 9), 2, "extra bouts are made for the last dog")
	assert_eq(levels, [2, 7, 4] as Array[int], "the list is left alone")
	var nobody: Array[int] = []
	assert_eq(Matchmaker.dog_level_for_slot(nobody, 0), 1)


func test_scaling_a_rival_lowers_every_combat_stat() -> void:
	var dog: DogData = DogData.new()
	dog.max_hp = 100
	dog.damage = 60
	dog.stamina = 80
	dog.speed = 40
	Matchmaker.apply_scale(dog, 0.9)
	assert_eq([dog.max_hp, dog.damage, dog.stamina, dog.speed], [90, 54, 72, 36])
	Matchmaker.apply_scale(dog, 1.0)
	assert_eq(dog.max_hp, 90, "full strength changes nothing")
