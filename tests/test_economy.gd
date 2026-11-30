extends GutTest


func _make_dog(max_hp: int, damage: int, stamina: int, speed: int) -> DogData:
	var dog: DogData = DogData.new()
	dog.max_hp = max_hp
	dog.damage = damage
	dog.stamina = stamina
	dog.speed = speed
	return dog


func test_daily_food_cost_scales_with_size() -> void:
	assert_eq(Economy.daily_food_cost(_make_dog(120, 50, 50, 50)), 14, "4 + 120/12")
	assert_eq(Economy.daily_food_cost(_make_dog(66, 50, 50, 50)), 9, "4 + floor(66/12)")


func test_weekly_training_cost_scales_with_rating() -> void:
	assert_eq(Economy.weekly_training_cost(_make_dog(104, 60, 40, 60)), 50, "20 + rating 60 / 2")


func test_healthy_dog_has_no_vet_bill() -> void:
	assert_eq(Economy.weekly_vet_cost(_make_dog(80, 50, 50, 50)), 0)


func test_vet_cost_counts_injuries_and_lost_health() -> void:
	var dog: DogData = _make_dog(80, 50, 50, 50)
	dog.health = 80
	dog.injuries = ["Sprained paw", "Black eye"]
	assert_eq(Economy.weekly_vet_cost(dog), 40, "2 * 15 + 20 / 2")


func test_weekly_upkeep_is_training_plus_vet() -> void:
	var dog: DogData = _make_dog(104, 60, 40, 60)
	dog.health = 90
	assert_eq(Economy.weekly_upkeep_cost(dog), 55, "50 training + 5 vet")


func test_totals_sum_over_the_kennel() -> void:
	var dogs: Array[DogData] = [_make_dog(120, 50, 50, 50), _make_dog(66, 50, 50, 50)]
	assert_eq(Economy.total_daily_food(dogs), 23)
	assert_eq(Economy.total_weekly_upkeep(dogs), Economy.weekly_upkeep_cost(dogs[0]) + Economy.weekly_upkeep_cost(dogs[1]))


func test_empty_kennel_costs_nothing() -> void:
	var dogs: Array[DogData] = []
	assert_eq(Economy.total_daily_food(dogs), 0)
	assert_eq(Economy.total_weekly_upkeep(dogs), 0)
