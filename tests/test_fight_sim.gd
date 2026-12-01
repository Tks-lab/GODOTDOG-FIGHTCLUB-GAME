extends GutTest

const SAMPLES: int = 400

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 2040


func _make_dog(max_hp: int, damage: int, stamina: int, speed: int, style: DogData.Archetype = DogData.Archetype.TANK) -> DogData:
	var dog: DogData = DogData.new()
	dog.name = "Test"
	dog.max_hp = max_hp
	dog.damage = damage
	dog.stamina = stamina
	dog.speed = speed
	dog.archetype = style
	dog.temper = 50
	dog.loyalty = 0
	return dog


func _win_rate(a: DogData, b: DogData) -> float:
	var wins: int = 0
	for n: int in SAMPLES:
		if FightSim.simulate(a, b, _rng).winner == 0:
			wins += 1
	return wins / float(SAMPLES)


func test_same_seed_gives_the_same_fight() -> void:
	var a: DogData = _make_dog(90, 60, 60, 60)
	var b: DogData = _make_dog(90, 60, 60, 60)
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = 99
	rng_b.seed = 99
	var first: FightResult = FightSim.simulate(a, b, rng_a)
	var second: FightResult = FightSim.simulate(a, b, rng_b)
	assert_eq(first.winner, second.winner)
	assert_eq(first.events.size(), second.events.size())
	assert_eq(first.final_hp, second.final_hp)


func test_result_is_consistent() -> void:
	for n: int in 50:
		var result: FightResult = FightSim.simulate(_make_dog(90, 60, 60, 60), _make_dog(85, 55, 70, 75), _rng)
		assert_between(result.winner, 0, 1)
		assert_between(result.rounds, 1, FightSim.ROUNDS)
		assert_between(result.hype, 0.0, FightSim.HYPE_MAX)
		if result.knockout:
			assert_eq(result.final_hp[result.loser()], 0, "a knocked-out dog has no HP left")
		else:
			assert_gt(result.final_hp[0], 0)
			assert_gt(result.final_hp[1], 0)
		var last: FightEvent = result.events.back()
		assert_true(last.kind == FightEvent.Kind.KNOCKOUT or last.kind == FightEvent.Kind.DECISION, "fight ends with a verdict")
		assert_eq(last.actor, result.winner)
		assert_eq(result.events.front().kind, FightEvent.Kind.ROUND_START)


func test_event_log_tracks_hp() -> void:
	var result: FightResult = FightSim.simulate(_make_dog(90, 60, 60, 60), _make_dog(90, 60, 60, 60), _rng)
	var hp: Array[int] = result.start_hp.duplicate()
	for event: FightEvent in result.events:
		if event.kind == FightEvent.Kind.ATTACK and event.outcome != FightEvent.Outcome.MISS:
			hp[event.target()] = maxi(0, hp[event.target()] - event.damage)
			assert_gt(event.damage, 0)
		elif event.kind == FightEvent.Kind.SECOND_WIND:
			hp[event.actor] = event.hp[event.actor]
		assert_eq(event.hp, hp, "event HP matches the running total")


func test_even_dogs_split_their_fights() -> void:
	assert_almost_eq(_win_rate(_make_dog(90, 60, 60, 60), _make_dog(90, 60, 60, 60)), 0.5, 0.08)


func test_each_stat_helps() -> void:
	var base: DogData = _make_dog(90, 60, 60, 60)
	assert_gt(_win_rate(_make_dog(120, 60, 60, 60), base), 0.6, "more HP wins more")
	assert_gt(_win_rate(_make_dog(90, 80, 60, 60), base), 0.6, "more damage wins more")
	assert_gt(_win_rate(_make_dog(90, 60, 95, 60), base), 0.55, "more stamina wins more")
	assert_gt(_win_rate(_make_dog(90, 60, 60, 85), base), 0.6, "more speed wins more")


func test_hurt_dog_starts_with_less_hp() -> void:
	var hurt: DogData = _make_dog(100, 60, 60, 60)
	hurt.health = 50
	var result: FightResult = FightSim.simulate(hurt, _make_dog(100, 60, 60, 60), _rng)
	assert_eq(result.start_hp[0], 50)
	assert_eq(result.start_hp[1], 100)


func test_styles_show_up_in_the_log() -> void:
	var blocks: int = 0
	var follow_ups: int = 0
	var biter_crits: int = 0
	var plain_crits: int = 0
	for n: int in 60:
		var tank_fight: FightResult = FightSim.simulate(_make_dog(90, 60, 60, 60), _make_dog(90, 60, 60, 60, DogData.Archetype.TANK), _rng)
		for event: FightEvent in tank_fight.events:
			if event.outcome == FightEvent.Outcome.BLOCK:
				blocks += 1
			if event.outcome == FightEvent.Outcome.CRIT:
				plain_crits += 1
		var style_fight: FightResult = FightSim.simulate(
			_make_dog(90, 60, 60, 60, DogData.Archetype.SPEEDSTER), _make_dog(90, 60, 60, 60, DogData.Archetype.BITER), _rng
		)
		for event: FightEvent in style_fight.events:
			if event.follow_up:
				follow_ups += 1
				assert_eq(event.actor, 0, "only the Speedster follows up")
			if event.outcome == FightEvent.Outcome.CRIT and event.actor == 1:
				biter_crits += 1
	assert_gt(blocks, 0, "Tanks block")
	assert_gt(follow_ups, 0, "Speedsters follow up")
	assert_gt(biter_crits, plain_crits / 2, "Biters crit more than a plain dog does")


func test_loyal_dog_can_get_back_up() -> void:
	var loyal: DogData = _make_dog(60, 40, 60, 60)
	loyal.loyalty = 100
	var rallies: int = 0
	for n: int in 100:
		for event: FightEvent in FightSim.simulate(loyal, _make_dog(110, 80, 60, 70), _rng).events:
			if event.kind == FightEvent.Kind.SECOND_WIND:
				rallies += 1
				assert_eq(event.actor, 0)
				assert_gt(event.hp[0], 0)
	assert_gt(rallies, 0, "a loyal dog sometimes gets a second wind")


func test_purse_grows_with_class_and_hype() -> void:
	var middle: int = FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, true, 0.0)
	var heavy: int = FightRewards.purse(BreedData.WeightClass.HEAVYWEIGHT, true, 0.0)
	assert_eq(middle, 150)
	assert_gt(heavy, middle)
	assert_eq(FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, true, 100.0), 225, "full hype adds half again")
	assert_eq(FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, false, 100.0), 38, "the loser gets a quarter, no hype bonus")


func test_odds_reward_backing_the_underdog() -> void:
	assert_eq(FightRewards.odds_for(0.5), 1.85, "even fight pays a little under double")
	assert_gt(FightRewards.odds_for(0.25), FightRewards.odds_for(0.75))
	assert_eq(FightRewards.odds_for(0.99), FightRewards.ODDS_MIN)
	assert_eq(FightRewards.odds_for(0.01), FightRewards.ODDS_MAX)
	assert_eq(FightRewards.payout(100, 1.85), 185)


func test_bookie_estimate_follows_the_stronger_dog() -> void:
	var strong: DogData = _make_dog(120, 80, 70, 70)
	var weak: DogData = _make_dog(80, 50, 60, 60)
	assert_gt(FightRewards.estimate_win_chance(strong, weak, _rng), 0.8)
	assert_lt(FightRewards.estimate_win_chance(weak, strong, _rng), 0.2)


func test_xp_condition_and_injuries() -> void:
	assert_eq(FightRewards.xp_for(true, true), 50)
	assert_eq(FightRewards.xp_for(true, false), 40)
	assert_eq(FightRewards.xp_for(false, true), 15)
	assert_eq(FightRewards.condition_after(100, 1.0), 65)
	assert_eq(FightRewards.condition_after(100, 0.0), 100)
	assert_eq(FightRewards.condition_after(20, 1.0), FightRewards.CONDITION_FLOOR)
	var injuries: int = 0
	for n: int in 300:
		if FightRewards.roll_injury(false, 1.0, _rng) != "":
			injuries += 1
	assert_between(injuries, 90, 180, "a beaten loser is hurt about 45% of the time")


func test_levelling_up() -> void:
	var dog: DogData = _make_dog(90, 60, 60, 60, DogData.Archetype.BITER)
	dog.value = 300
	assert_eq(DogProgress.add_xp(dog, 60), 0)
	assert_eq(dog.level, 1)
	assert_eq(DogProgress.add_xp(dog, 60), 1)
	assert_eq(dog.level, 2)
	assert_eq(dog.xp, 20)
	assert_eq(dog.max_hp, 93)
	assert_eq(dog.damage, 62, "a Biter gets extra damage")
	assert_eq(dog.speed, 61)
	assert_eq(dog.value, 340)
	assert_eq(DogProgress.add_xp(dog, 250), 2, "enough experience can give several levels")
	assert_eq(dog.level, 4)
