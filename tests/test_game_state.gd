extends GutTest
## GameState rules that are not covered by the pure-class tests: market, kennel, fight night.

const DAY: float = WeekClock.SECONDS_PER_DAY


func before_each() -> void:
	GameState.new_game(2040)
	# Random events have their own tests; here they would only add noise.
	GameState.events_enabled = false


func after_all() -> void:
	GameState.new_game(2040)
	GameState.events_enabled = true


func _reach_fight_night() -> void:
	GameState.paused = false
	GameState.advance_time(DAY * 6.0)


func test_new_game_is_repeatable_with_a_seed() -> void:
	var first: Array[String] = []
	for dog: DogData in GameState.market_stock:
		first.append("%s %s %d" % [dog.name, dog.breed_name(), dog.max_hp])
	GameState.new_game(2040)
	var second: Array[String] = []
	for dog: DogData in GameState.market_stock:
		second.append("%s %s %d" % [dog.name, dog.breed_name(), dog.max_hp])
	assert_eq(first, second)


func test_market_offers_every_weight_class() -> void:
	assert_eq(GameState.market_stock.size(), GameState.MARKET_SIZE)
	var classes: Dictionary[BreedData.WeightClass, bool] = {}
	for dog: DogData in GameState.market_stock:
		classes[dog.breed.weight_class] = true
	assert_eq(classes.size(), 3)


func test_buying_needs_money_and_space() -> void:
	var dog: DogData = GameState.market_stock[0]
	GameState.money = GameState.buy_price(dog) - 1
	assert_false(GameState.buy_dog(dog), "cannot buy without the money")
	GameState.money = 10000
	assert_true(GameState.buy_dog(dog))
	assert_true(dog in GameState.owned_dogs)
	assert_false(dog in GameState.market_stock)
	assert_eq(GameState.money, 10000 - GameState.buy_price(dog))
	while GameState.has_kennel_space():
		GameState.add_dog(DogData.new())
	assert_false(GameState.can_buy(GameState.market_stock[0]), "cannot buy into a full kennel")


func test_buying_costs_more_than_selling_returns() -> void:
	var dog: DogData = GameState.owned_dogs[0]
	assert_gt(GameState.buy_price(dog), dog.value)
	assert_lt(GameState.sell_price(dog), dog.value)
	dog.health = 50
	var hurt_price: int = GameState.sell_price(dog)
	dog.health = 100
	assert_lt(hurt_price, GameState.sell_price(dog), "hurt dogs sell for less")


func test_selling_pays_out_but_keeps_one_dog() -> void:
	var before: int = GameState.money
	var dog: DogData = GameState.owned_dogs[0]
	var price: int = GameState.sell_price(dog)
	assert_true(GameState.sell_dog(dog))
	assert_eq(GameState.money, before + price)
	GameState.sell_dog(GameState.owned_dogs[0])
	assert_eq(GameState.owned_dogs.size(), 1)
	assert_false(GameState.sell_dog(GameState.owned_dogs[0]), "the last dog cannot be sold")


func test_fight_night_builds_a_card_for_owned_classes() -> void:
	_reach_fight_night()
	assert_true(GameState.clock.fight_card_pending)
	assert_eq(GameState.bouts.size(), 3, "three middleweights get three bouts")
	for bout: Bout in GameState.bouts:
		assert_eq(bout.weight_class, BreedData.WeightClass.MIDDLEWEIGHT)
		assert_eq(bout.opponent.breed.weight_class, bout.weight_class, "opponent is in the bout's class")
		assert_ne(bout.opponent_kennel, "")


func test_a_dog_can_only_fight_once_per_night_and_only_when_fit() -> void:
	_reach_fight_night()
	var dog: DogData = GameState.owned_dogs[0]
	GameState.enter_bout(GameState.bouts[0], dog, 0)
	assert_false(GameState.can_fight(dog, GameState.bouts[1]), "already entered elsewhere")
	assert_true(GameState.can_fight(dog, GameState.bouts[0]))
	var tired: DogData = GameState.owned_dogs[1]
	tired.health = GameState.MIN_FIGHT_CONDITION - 1
	assert_false(GameState.can_fight(tired, GameState.bouts[1]), "too hurt to fight")


func test_resolving_a_bout_applies_every_consequence() -> void:
	_reach_fight_night()
	var bout: Bout = GameState.bouts[0]
	var dog: DogData = GameState.owned_dogs[0]
	GameState.enter_bout(bout, dog, 100)
	var money: int = GameState.money
	var fights: int = dog.wins + dog.losses
	var result: FightResult = GameState.resolve_bout(bout)
	assert_not_null(result)
	assert_true(bout.is_done())
	assert_eq(dog.wins + dog.losses, fights + 1)
	assert_eq(GameState.money, money + bout.net_money())
	if bout.player_won():
		assert_eq(bout.bet_return, FightRewards.payout(100, bout.odds))
	else:
		assert_eq(bout.bet_return, 0)
		assert_eq(bout.net_money(), bout.purse_won - 100)
	assert_gt(bout.xp_gained, 0)
	assert_eq(GameState.resolve_bout(bout), result, "a bout cannot be fought twice")
	assert_eq(dog.wins + dog.losses, fights + 1)


func test_declining_a_bout_costs_nothing_and_frees_the_dog() -> void:
	_reach_fight_night()
	var bout: Bout = GameState.bouts[0]
	var dog: DogData = GameState.owned_dogs[0]
	GameState.enter_bout(bout, dog, 100)
	var money: int = GameState.money
	var fights: int = dog.wins + dog.losses
	var left: int = GameState.bouts_left()
	assert_true(GameState.decline_bout(bout))
	assert_true(bout.declined)
	assert_false(bout.is_open())
	assert_false(bout.is_done(), "a declined bout was never fought")
	assert_eq(GameState.money, money, "no purse, no bet")
	assert_eq(bout.net_money(), 0)
	assert_eq(dog.wins + dog.losses, fights)
	assert_eq(GameState.bouts_left(), left - 1)
	assert_null(bout.player_dog, "the dog is free again")
	assert_null(GameState.start_bout(bout), "a declined bout cannot be fought")
	assert_null(GameState.resolve_bout(bout))
	assert_false(GameState.decline_bout(bout), "it can only be declined once")


func test_a_fought_bout_cannot_be_declined() -> void:
	_reach_fight_night()
	var bout: Bout = GameState.bouts[0]
	GameState.enter_bout(bout, GameState.owned_dogs[0], 0)
	GameState.resolve_bout(bout)
	assert_false(GameState.decline_bout(bout))
	assert_false(bout.declined)
	assert_false(GameState.decline_bout(Bout.new()), "only bouts on tonight's card")


func test_declining_fight_night_skips_to_next_week() -> void:
	_reach_fight_night()
	var dogs: Array[DogData] = GameState.owned_dogs
	var records: Array[int] = []
	for dog: DogData in dogs:
		records.append(dog.wins + dog.losses)
	var money: int = GameState.money
	var bills: int = Economy.total_daily_food(dogs) + Economy.total_weekly_upkeep(dogs)
	GameState.decline_fight_night()
	assert_eq(GameState.week, 2)
	assert_eq(GameState.day, 1)
	assert_true(GameState.bouts.is_empty())
	assert_eq(GameState.money, money - bills, "only the usual bills: no purses, no bets")
	for i: int in dogs.size():
		assert_eq(dogs[i].wins + dogs[i].losses, records[i], "nobody fought")
	GameState.decline_fight_night()
	assert_eq(GameState.week, 2, "nothing to decline outside fight night")


func test_ending_the_night_starts_a_fresh_week() -> void:
	_reach_fight_night()
	GameState.owned_dogs[0].injuries.append("Black eye")
	var old_stock: DogData = GameState.market_stock[0]
	GameState.finish_fight_card()
	assert_eq(GameState.week, 2)
	assert_eq(GameState.day, 1)
	assert_true(GameState.bouts.is_empty())
	assert_true(GameState.owned_dogs[0].injuries.is_empty(), "the vet clears injuries")
	assert_false(old_stock in GameState.market_stock, "the market restocks")


func test_dogs_recover_condition_each_day() -> void:
	var dog: DogData = GameState.owned_dogs[0]
	dog.health = 50
	GameState.paused = false
	GameState.advance_time(DAY * 2.0)
	assert_eq(dog.health, 50 + GameState.DAILY_RECOVERY * 2)


func test_the_first_cards_are_against_rookies() -> void:
	_reach_fight_night()
	assert_gt(GameState.bouts.size(), 0)
	for bout: Bout in GameState.bouts:
		assert_eq(bout.opponent.level, 1, "week 1 rivals are level 1")


func test_rivals_are_matched_to_your_dogs_not_the_calendar() -> void:
	# A long-running kennel whose dogs never levelled still gets level 1-2 rivals...
	GameState.clock.week = 30
	_reach_fight_night()
	for bout: Bout in GameState.bouts:
		assert_lte(bout.opponent.level, 2, "rivals stay near a level 1 dog")
	GameState.finish_fight_card()
	# ...and a kennel of level 6 dogs gets rivals around level 6.
	for dog: DogData in GameState.owned_dogs:
		DogProgress.add_xp(dog, 5 * DogProgress.XP_PER_LEVEL)
	_reach_fight_night()
	for bout: Bout in GameState.bouts:
		assert_between(bout.opponent.level, 5, 7, "rivals are within a level of your dogs")


func test_a_tougher_rival_means_a_bigger_purse() -> void:
	GameState.clock.week = 10
	for dog: DogData in GameState.owned_dogs:
		DogProgress.add_xp(dog, 5 * DogProgress.XP_PER_LEVEL)
	_reach_fight_night()
	var bout: Bout = GameState.bouts[0]
	assert_gt(GameState.listed_purse(bout), FightRewards.PURSE_WIN[bout.weight_class])
