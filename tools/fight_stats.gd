extends SceneTree
## Dev tool: how fights tend to go. Prints knockout share, how long fights last,
## bites per fight and hype per weight class, and how long one simulated fight takes.
## Run: godot --headless --path . -s tools/fight_stats.gd

const FIGHTS: int = 600


func _initialize() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2040
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
		var knockouts: int = 0
		var attacks: int = 0
		var landed: int = 0
		var knockdowns: int = 0
		var hype: float = 0.0
		var durations: Array[float] = []
		var started: int = Time.get_ticks_usec()
		for n: int in FIGHTS:
			var a: DogData = DogFactory.create(breeds[rng.randi_range(0, breeds.size() - 1)], "A", rng)
			var b: DogData = DogFactory.create(breeds[rng.randi_range(0, breeds.size() - 1)], "B", rng)
			var result: FightResult = FightSim.simulate(a, b, rng)
			if result.knockout:
				knockouts += 1
			hype += result.hype
			durations.append(result.duration)
			for event: FightEvent in result.events:
				if event.kind == FightEvent.Kind.ATTACK:
					attacks += 1
					if event.outcome != FightEvent.Outcome.MISS:
						landed += 1
				elif event.kind == FightEvent.Kind.KNOCKDOWN:
					knockdowns += 1
		var spent: float = (Time.get_ticks_usec() - started) / 1000.0 / FIGHTS
		durations.sort()
		var total: float = 0.0
		for seconds: float in durations:
			total += seconds
		print("%-18s KO %4.1f%%  seconds: mean %4.1f  10%% %4.1f  median %4.1f  90%% %4.1f  bites/fight %4.1f (%2.0f%% land)  knockdowns %3d  hype %4.1f  %.2f ms/fight" % [
			BreedData.WEIGHT_CLASS_NAMES[weight_class], knockouts * 100.0 / FIGHTS,
			total / FIGHTS, durations[FIGHTS / 10], durations[FIGHTS / 2], durations[FIGHTS * 9 / 10],
			attacks / float(FIGHTS), landed * 100.0 / maxf(attacks, 1.0), knockdowns, hype / FIGHTS, spent,
		])
	quit()
