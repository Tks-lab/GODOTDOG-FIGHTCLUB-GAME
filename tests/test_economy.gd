extends GutTest


func _make_dog(strength: int, speed: int, stamina: int, bite: int) -> DogData:
	var dog: DogData = DogData.new()
	dog.strength = strength
	dog.speed = speed
	dog.stamina = stamina
	dog.bite = bite
	return dog


func test_daily_food_cost_scales_with_size() -> void:
	assert_eq(Economy.daily_food_cost(_make_dog(80, 50, 80, 50)), 13, "5 + 160/20")
	assert_eq(Economy.daily_food_cost(_make_dog(20, 50, 20, 50)), 7, "5 + 40/20")


func test_weekly_training_cost_scales_with_rating() -> void:
	assert_eq(Economy.weekly_training_cost(_make_dog(80, 40, 60, 20)), 45, "20 + rating 50 / 2")


func test_healthy_dog_has_no_vet_bill() -> void:
	assert_eq(Economy.weekly_vet_cost(_make_dog(50, 50, 50, 50)), 0)


func test_vet_cost_counts_injuries_and_lost_health() -> void:
	var dog: DogData = _make_dog(50, 50, 50, 50)
	dog.health = 80
	dog.injuries = ["Sprained paw", "Black eye"]
	assert_eq(Economy.weekly_vet_cost(dog), 40, "2 * 15 + 20 / 2")


func test_weekly_upkeep_is_training_plus_vet() -> void:
	var dog: DogData = _make_dog(80, 40, 60, 20)
	dog.health = 90
	assert_eq(Economy.weekly_upkeep_cost(dog), 50, "45 training + 5 vet")


func test_totals_sum_over_the_kennel() -> void:
	var dogs: Array[DogData] = [_make_dog(80, 50, 80, 50), _make_dog(20, 50, 20, 50)]
	assert_eq(Economy.total_daily_food(dogs), 20)
	assert_eq(Economy.total_weekly_upkeep(dogs), Economy.weekly_upkeep_cost(dogs[0]) + Economy.weekly_upkeep_cost(dogs[1]))


func test_empty_kennel_costs_nothing() -> void:
	var dogs: Array[DogData] = []
	assert_eq(Economy.total_daily_food(dogs), 0)
	assert_eq(Economy.total_weekly_upkeep(dogs), 0)
