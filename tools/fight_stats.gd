extends SceneTree
## Dev tool: how fights tend to go. Prints knockout share, average length and hype per weight class.
## Run: godot --headless --path . -s tools/fight_stats.gd

const FIGHTS: int = 1500


func _initialize() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2040
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
		var knockouts: int = 0
		var attacks: int = 0
		var hype: float = 0.0
		var rounds: Array[int] = [0, 0, 0, 0, 0]
		for n: int in FIGHTS:
			var a: DogData = DogFactory.create(breeds[rng.randi_range(0, breeds.size() - 1)], "A", rng)
			var b: DogData = DogFactory.create(breeds[rng.randi_range(0, breeds.size() - 1)], "B", rng)
			var result: FightResult = FightSim.simulate(a, b, rng)
			if result.knockout:
				knockouts += 1
				rounds[result.rounds] += 1
			hype += result.hype
			for event: FightEvent in result.events:
				if event.kind == FightEvent.Kind.ATTACK:
					attacks += 1
		print("%-18s KO %4.1f%%  (by round: %s)  attacks/fight %4.1f  hype %4.1f" % [
			BreedData.WEIGHT_CLASS_NAMES[weight_class], knockouts * 100.0 / FIGHTS, str(rounds.slice(1)),
			attacks / float(FIGHTS), hype / FIGHTS,
		])
	quit()
