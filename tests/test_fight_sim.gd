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


func _count(result: FightResult, kind: FightEvent.Kind) -> int:
	var count: int = 0
	for event: FightEvent in result.events:
		if event.kind == kind:
			count += 1
	return count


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
	assert_eq(first.duration, second.duration)


func test_a_watched_fight_ends_like_an_instant_one() -> void:
	var a: DogData = _make_dog(90, 60, 60, 60)
	var b: DogData = _make_dog(95, 55, 70, 70, DogData.Archetype.SPEEDSTER)
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = 7
	rng_b.seed = 7
	var instant: FightResult = FightSim.simulate(a, b, rng_a)
	var live: FightSim = FightSim.start(a, b, rng_b)
	var seen: int = 0
	var frames: int = 0
	# Uneven frame times, like a real screen.
	while not live.finished and frames < 100000:
		seen += live.advance(0.013 if frames % 3 == 0 else 0.021).size()
		frames += 1
	assert_true(live.finished)
	assert_eq(live.result.winner, instant.winner)
	assert_eq(live.result.final_hp, instant.final_hp)
	assert_eq(live.result.duration, instant.duration)
	assert_eq(seen, instant.events.size(), "every event is handed out exactly once")
	assert_eq(live.advance(1.0).size(), 0, "a finished fight has nothing more to say")


func test_result_is_consistent() -> void:
	for n: int in 50:
		var result: FightResult = FightSim.simulate(_make_dog(90, 60, 60, 60), _make_dog(85, 55, 70, 75), _rng)
		assert_between(result.winner, 0, 1)
		assert_between(result.duration, FightSim.TICK, FightSim.FIGHT_SECONDS + FightSim.TICK)
		assert_between(result.hype, 0.0, FightSim.HYPE_MAX)
		if result.knockout:
			assert_eq(result.final_hp[result.loser()], 0, "a knocked-out dog has no HP left")
		else:
			assert_gt(result.final_hp[0], 0)
			assert_gt(result.final_hp[1], 0)
		var last: FightEvent = result.events.back()
		assert_true(last.kind == FightEvent.Kind.KNOCKOUT or last.kind == FightEvent.Kind.DECISION, "fight ends with a verdict")
		assert_eq(last.actor, result.winner)
		assert_eq(result.events.front().kind, FightEvent.Kind.START)


func test_event_log_tracks_hp_and_time() -> void:
	var result: FightResult = FightSim.simulate(_make_dog(90, 60, 60, 60), _make_dog(90, 60, 60, 60), _rng)
	var hp: Array[int] = result.start_hp.duplicate()
	var clock: float = 0.0
	for event: FightEvent in result.events:
		if event.kind == FightEvent.Kind.ATTACK and event.outcome != FightEvent.Outcome.MISS:
			hp[event.target()] = maxi(0, hp[event.target()] - event.damage)
			assert_gt(event.damage, 0)
		elif event.kind == FightEvent.Kind.SECOND_WIND:
			hp[event.actor] = event.hp[event.actor]
		assert_eq(event.hp, hp, "event HP matches the running total")
		assert_gte(event.time, clock, "events come in order")
		clock = event.time


func test_fighters_stay_on_the_floor_and_keep_a_nose_apart() -> void:
	for n: int in 20:
		var sim: FightSim = FightSim.start(_make_dog(90, 70, 60, 80), _make_dog(110, 60, 60, 50), _rng)
		while not sim.finished:
			sim.advance(FightSim.TICK)
			var on_the_floor: bool = true
			for i: int in 2:
				on_the_floor = on_the_floor and FightSim.on_floor(sim.pos[i]).distance_to(sim.pos[i]) < 0.01
			if not on_the_floor or sim.gap() < FightSim.MIN_GAP - 0.5:
				assert_true(on_the_floor, "both dogs stay inside the pit")
				assert_gte(sim.gap(), FightSim.MIN_GAP - 0.5, "the dogs keep a nose apart")
				return
	pass_test("on the floor and apart for 20 fights")


func test_the_floor_is_a_round_pit() -> void:
	var middle: Vector2 = Vector2(FightSim.FLOOR_WIDTH * 0.5, 0.0)
	assert_eq(FightSim.on_floor(middle), middle, "the middle is on the floor")
	assert_eq(FightSim.on_floor(Vector2(-30.0, 0.0)), Vector2(0.0, 0.0), "the ends are walls")
	var deep: Vector2 = FightSim.on_floor(middle + Vector2(0.0, 80.0))
	assert_almost_eq(deep.y, FightSim.FLOOR_DEPTH, 0.01, "so is the near side")
	var corner: Vector2 = FightSim.on_floor(Vector2(FightSim.FLOOR_WIDTH, FightSim.FLOOR_DEPTH))
	assert_lt(corner.x, FightSim.FLOOR_WIDTH, "a round pit has no corners")
	assert_lt(corner.y, FightSim.FLOOR_DEPTH)


func test_dogs_move_and_tire_during_a_fight() -> void:
	var sim: FightSim = FightSim.start(_make_dog(140, 40, 40, 60), _make_dog(140, 40, 40, 60), _rng)
	var closest: float = sim.gap()
	var lowest_energy: float = FightSim.ENERGY_MAX
	while not sim.finished:
		sim.advance(FightSim.TICK)
		closest = minf(closest, sim.gap())
		lowest_energy = minf(lowest_energy, minf(sim.energy[0], sim.energy[1]))
	assert_lt(closest, FightSim.REACH, "the dogs close in to bite")
	assert_lt(lowest_energy, 50.0, "a long fight wears the dogs out")


func test_dogs_use_the_whole_pit_not_one_line() -> void:
	var deepest: float = 0.0
	var diagonal_steps: int = 0
	for n: int in 5:
		var sim: FightSim = FightSim.start(_make_dog(140, 40, 60, 60), _make_dog(140, 40, 60, 60), _rng)
		while not sim.finished:
			sim.advance(FightSim.TICK)
			for i: int in 2:
				deepest = maxf(deepest, absf(sim.pos[i].y))
				var step: Vector2 = sim.pos[i] - sim.prev_pos[i]
				if absf(step.x) > 0.2 and absf(step.y) > 0.2:
					diagonal_steps += 1
	assert_gt(deepest, 8.0, "they move up and down the pit")
	assert_gt(diagonal_steps, 50, "and across it at an angle")


func test_dogs_always_face_each_other() -> void:
	for n: int in 10:
		var sim: FightSim = FightSim.start(_make_dog(120, 50, 60, 70), _make_dog(120, 50, 60, 50), _rng)
		while not sim.finished:
			sim.advance(FightSim.TICK)
			var across: float = sim.pos[1].x - sim.pos[0].x
			if is_equal_approx(sim.facing[0], sim.facing[1]):
				fail_test("both dogs look the same way")
				return
			if absf(across) > FightSim.TURN_GAP + 1.0 and signf(across) != sim.facing[0]:
				fail_test("a dog has its back to the other one")
				return
	pass_test("face to face for 10 fights")


func test_the_bell_ends_a_fight_nobody_can_finish() -> void:
	var result: FightResult = FightSim.simulate(_make_dog(200, 5, 60, 60), _make_dog(200, 5, 60, 60), _rng)
	assert_false(result.knockout)
	assert_almost_eq(result.duration, FightSim.FIGHT_SECONDS, FightSim.TICK)
	assert_eq(result.events.back().kind, FightEvent.Kind.DECISION)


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
		var result: FightResult = FightSim.simulate(loyal, _make_dog(110, 80, 60, 70), _rng)
		var down: bool = false
		for event: FightEvent in result.events:
			if event.kind == FightEvent.Kind.KNOCKDOWN:
				down = true
				assert_eq(event.actor, 0)
				assert_eq(event.hp[0], 0)
			elif event.kind == FightEvent.Kind.SECOND_WIND:
				rallies += 1
				assert_true(down, "a dog goes down before it gets back up")
				assert_eq(event.actor, 0)
				assert_gt(event.hp[0], 0)
		assert_lte(_count(result, FightEvent.Kind.KNOCKDOWN), 1, "a dog gets up once at most")
	assert_gt(rallies, 0, "a loyal dog sometimes gets a second wind")


func _bites_under_order(stance: FightSim.Stance) -> int:
	var bites: int = 0
	for n: int in 40:
		var sim: FightSim = FightSim.start(_make_dog(200, 20, 80, 60), _make_dog(200, 20, 80, 60), _rng)
		sim.order(0, stance)
		sim.run_to_end()
		for event: FightEvent in sim.result.events:
			if event.kind == FightEvent.Kind.ATTACK and event.actor == 0:
				bites += 1
	return bites


func test_corner_orders_change_how_a_dog_fights() -> void:
	var pressing: int = _bites_under_order(FightSim.Stance.PRESS)
	var guarding: int = _bites_under_order(FightSim.Stance.GUARD)
	assert_gt(float(pressing), guarding * 1.3, "a dog told to press bites far more than one told to cover up")


func test_a_loyal_dog_listens_sooner() -> void:
	var loyal: DogData = _make_dog(90, 60, 60, 60)
	loyal.loyalty = 100
	var stubborn: DogData = _make_dog(90, 60, 60, 60)
	stubborn.loyalty = 0
	var sim: FightSim = FightSim.start(loyal, stubborn, _rng)
	sim.order(0, FightSim.Stance.GUARD)
	sim.order(1, FightSim.Stance.GUARD)
	assert_almost_eq(sim.obey_delay(0), FightSim.OBEY_FASTEST, 0.001)
	assert_almost_eq(sim.obey_delay(1), FightSim.OBEY_SLOWEST, 0.001)
	sim.advance(FightSim.OBEY_FASTEST + FightSim.TICK * 2.0)
	assert_eq(sim.stance[0], FightSim.Stance.GUARD, "the loyal dog is already covering up")
	assert_ne(sim.stance[1], FightSim.Stance.GUARD, "the stubborn one has not heard yet")
	sim.advance(FightSim.OBEY_SLOWEST)
	assert_eq(sim.stance[1], FightSim.Stance.GUARD)


func test_purse_grows_with_class_and_hype() -> void:
	var middle: int = FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, true, 0.0)
	var heavy: int = FightRewards.purse(BreedData.WeightClass.HEAVYWEIGHT, true, 0.0)
	assert_eq(middle, 150)
	assert_gt(heavy, middle)
	assert_eq(FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, true, 100.0), 225, "full hype adds half again")
	assert_eq(FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, false, 100.0), 53, "the loser gets a share, no hype bonus")


func test_tougher_rivals_draw_bigger_purses() -> void:
	var rookie: int = FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, true, 0.0, 1)
	var veteran: int = FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, true, 0.0, 6)
	assert_eq(rookie, 150)
	assert_eq(veteran, 210, "8% more for each level above 1")
	assert_gt(FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, false, 0.0, 6), FightRewards.purse(BreedData.WeightClass.MIDDLEWEIGHT, false, 0.0, 1))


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
