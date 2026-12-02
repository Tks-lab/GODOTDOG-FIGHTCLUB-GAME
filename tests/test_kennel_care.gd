extends GutTest
## Care in the yard: the pure rules in KennelCare, then how GameState rations them.

const DAY: float = WeekClock.SECONDS_PER_DAY


func _dog(health: int = 60, level: int = 1) -> DogData:
	var dog: DogData = DogData.new()
	dog.name = "Test"
	dog.max_hp = 90
	dog.damage = 50
	dog.stamina = 50
	dog.speed = 50
	dog.loyalty = 50
	dog.health = health
	dog.level = level
	return dog


func before_each() -> void:
	GameState.new_game(2040)
	GameState.events_enabled = false


func after_all() -> void:
	GameState.new_game(2040)
	GameState.events_enabled = true


# --- Pure rules ---


func test_a_pat_only_raises_loyalty() -> void:
	var dog: DogData = _dog()
	KennelCare.pet(dog)
	assert_eq(dog.loyalty, 50 + KennelCare.PET_LOYALTY)
	assert_eq(dog.health, 60)


func test_loyalty_and_condition_never_pass_the_top() -> void:
	var dog: DogData = _dog(98)
	dog.loyalty = DogData.STAT_MAX
	KennelCare.pet(dog)
	KennelCare.give_treat(dog)
	assert_eq(dog.loyalty, DogData.STAT_MAX)
	assert_eq(dog.health, 100)


func test_a_treat_brings_a_little_condition_back() -> void:
	var dog: DogData = _dog(60)
	KennelCare.give_treat(dog)
	assert_eq(dog.health, 60 + KennelCare.TREAT_CONDITION)


func test_a_checkup_treats_injuries_and_costs_more_for_each() -> void:
	var dog: DogData = _dog(50)
	assert_eq(KennelCare.checkup_cost(dog), KennelCare.CHECKUP_BASE)
	dog.injuries = ["Sprained paw", "Black eye"]
	assert_eq(KennelCare.checkup_cost(dog), KennelCare.CHECKUP_BASE + 2 * KennelCare.CHECKUP_PER_INJURY)
	KennelCare.checkup(dog)
	assert_false(dog.is_injured())
	assert_eq(dog.health, 50 + KennelCare.CHECKUP_CONDITION)


func test_a_fit_dog_does_not_need_the_vet() -> void:
	assert_false(KennelCare.needs_checkup(_dog(100)))
	assert_true(KennelCare.needs_checkup(_dog(99)))


func test_training_raises_one_stat_and_tires_the_dog() -> void:
	var dog: DogData = _dog(80)
	var gain: int = KennelCare.train(dog, KennelCare.Stat.DAMAGE)
	assert_eq(gain, KennelCare.TRAINING_GAIN[KennelCare.Stat.DAMAGE])
	assert_eq(dog.damage, 50 + gain)
	assert_eq(dog.speed, 50)
	assert_eq(dog.health, 80 - KennelCare.TRAINING_CONDITION_COST)


func test_hp_training_gains_more_than_the_other_stats() -> void:
	var dog: DogData = _dog(80)
	assert_eq(KennelCare.train(dog, KennelCare.Stat.HP), 3)
	assert_eq(dog.max_hp, 93)


func test_training_stops_at_the_cap() -> void:
	var dog: DogData = _dog(80)
	dog.speed = DogData.STAT_MAX - 1
	assert_eq(KennelCare.train(dog, KennelCare.Stat.SPEED), 1)
	assert_false(KennelCare.can_train(dog, KennelCare.Stat.SPEED))
	assert_true(KennelCare.can_train(dog, KennelCare.Stat.DAMAGE))


func test_a_sore_or_hurt_dog_cannot_train() -> void:
	assert_false(KennelCare.can_train(_dog(KennelCare.TRAINING_MIN_CONDITION - 1), KennelCare.Stat.HP))
	var hurt: DogData = _dog(90)
	hurt.injuries = ["Sprained paw"]
	assert_false(KennelCare.can_train(hurt, KennelCare.Stat.HP))


func test_training_costs_more_for_higher_levels() -> void:
	assert_eq(KennelCare.training_cost(_dog(80, 1)), KennelCare.TRAINING_BASE)
	assert_eq(KennelCare.training_cost(_dog(80, 4)), KennelCare.TRAINING_BASE + 3 * KennelCare.TRAINING_PER_LEVEL)


func test_steak_night_feeds_every_dog() -> void:
	var dogs: Array[DogData] = [_dog(50), _dog(95)]
	assert_eq(KennelCare.feast_cost(dogs), 2 * KennelCare.FEAST_PER_DOG)
	KennelCare.feast(dogs)
	assert_eq(dogs[0].health, 60)
	assert_eq(dogs[1].health, 100)


# --- GameState: who has had what ---


func test_a_dog_is_petted_once_a_day() -> void:
	var dog: DogData = GameState.owned_dogs[0]
	var loyalty: int = dog.loyalty
	watch_signals(GameState)
	assert_true(GameState.pet_dog(dog))
	assert_false(GameState.pet_dog(dog))
	assert_eq(dog.loyalty, mini(DogData.STAT_MAX, loyalty + KennelCare.PET_LOYALTY))
	assert_signal_emit_count(GameState, "dog_cared", 1)
	GameState.paused = false
	GameState.advance_time(DAY)
	assert_true(GameState.can_pet(dog))


func test_a_treat_costs_money_and_is_once_a_day() -> void:
	var dog: DogData = GameState.owned_dogs[0]
	dog.health = 50
	var money: int = GameState.money
	assert_true(GameState.give_treat(dog))
	assert_eq(GameState.money, money - KennelCare.TREAT_COST)
	assert_eq(dog.health, 50 + KennelCare.TREAT_CONDITION)
	assert_false(GameState.give_treat(dog))
	assert_eq(GameState.money, money - KennelCare.TREAT_COST)


func test_no_treat_without_the_money() -> void:
	GameState.money = KennelCare.TREAT_COST - 1
	assert_false(GameState.give_treat(GameState.owned_dogs[0]))


func test_the_vet_sees_a_dog_once_a_week() -> void:
	var dog: DogData = GameState.owned_dogs[0]
	dog.health = 30
	var money: int = GameState.money
	assert_true(GameState.checkup_dog(dog))
	assert_eq(dog.health, 60)
	assert_eq(GameState.money, money - KennelCare.CHECKUP_BASE)
	assert_false(GameState.can_checkup(dog))


func test_the_vet_turns_a_fit_dog_away() -> void:
	var dog: DogData = GameState.owned_dogs[0]
	dog.health = 100
	assert_false(GameState.checkup_dog(dog))


func test_a_dog_trains_once_a_week() -> void:
	var dog: DogData = GameState.owned_dogs[0]
	dog.health = 100
	var damage: int = dog.damage
	var money: int = GameState.money
	assert_eq(GameState.train_dog(dog, KennelCare.Stat.DAMAGE), 2)
	assert_eq(dog.damage, damage + 2)
	assert_eq(GameState.money, money - KennelCare.training_cost(dog))
	assert_eq(GameState.train_dog(dog, KennelCare.Stat.SPEED), 0)
	assert_eq(GameState.money, money - KennelCare.training_cost(dog))


func test_steak_night_is_once_a_week_and_charges_per_dog() -> void:
	for dog: DogData in GameState.owned_dogs:
		dog.health = 50
	var money: int = GameState.money
	assert_true(GameState.serve_feast())
	assert_eq(GameState.money, money - KennelCare.FEAST_PER_DOG * GameState.owned_dogs.size())
	for dog: DogData in GameState.owned_dogs:
		assert_eq(dog.health, 60)
	assert_false(GameState.serve_feast())


func test_weekly_care_opens_again_after_fight_night() -> void:
	var dog: DogData = GameState.owned_dogs[0]
	dog.health = 100
	GameState.train_dog(dog, KennelCare.Stat.HP)
	GameState.serve_feast()
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)
	GameState.finish_fight_card()
	assert_false(dog in GameState.trained_this_week)
	assert_false(GameState.feast_served)


func test_nobody_cares_for_a_dog_that_is_not_in_the_kennel() -> void:
	var stranger: DogData = _dog(50)
	assert_false(GameState.pet_dog(stranger))
	assert_false(GameState.give_treat(stranger))
	assert_false(GameState.checkup_dog(stranger))
	assert_eq(GameState.train_dog(stranger, KennelCare.Stat.HP), 0)


func test_every_staff_member_loads_with_sprites_and_a_station() -> void:
	var staff: Array[StaffData] = StaffCatalog.all()
	assert_eq(staff.size(), 3)
	var roles: Dictionary[StaffData.Role, bool] = {}
	for member: StaffData in staff:
		roles[member.role] = true
		assert_ne(member.display_name, "")
		assert_ne(member.greeting, "")
		assert_not_null(member.sprite_frames(), "%s has no sprites" % member.id)
		assert_gt(member.station.x, 0)
	assert_eq(roles.size(), 3)
