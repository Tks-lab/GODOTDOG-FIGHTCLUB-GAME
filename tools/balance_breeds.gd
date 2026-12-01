extends SceneTree
## Balance tool: every breed fights every other breed in its weight class many
## times in FightSim, then HP and Damage are nudged until win rates level out.
##
## Report only:      godot --headless --path . -s tools/balance_breeds.gd
## Tune and save:    godot --headless --path . -s tools/balance_breeds.gd -- --apply
## Options: --fights=N (per pairing, default 600), --passes=N (default 25)

const TARGET_BAND: float = 0.03
const STEP: float = 0.35


func _initialize() -> void:
	var fights: int = 600
	var passes: int = 25
	var apply: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--apply":
			apply = true
		elif arg.begins_with("--fights="):
			fights = arg.get_slice("=", 1).to_int()
		elif arg.begins_with("--passes="):
			passes = arg.get_slice("=", 1).to_int()

	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
		print("\n== %s ==" % BreedData.WEIGHT_CLASS_NAMES[weight_class])
		var rates: Dictionary[StringName, float] = win_rates(breeds, fights, 1)
		_print_rates("before", breeds, rates)
		if not apply:
			continue
		for pass_number: int in passes:
			var worst: float = 0.0
			for breed: BreedData in breeds:
				var rate: float = rates[breed.id]
				worst = maxf(worst, absf(rate - 0.5))
				var factor: float = pow(0.5 / clampf(rate, 0.05, 0.95), STEP * 0.5)
				breed.base_hp = clampi(roundi(breed.base_hp * factor), 40, 160)
				breed.base_damage = clampi(roundi(breed.base_damage * factor), 20, 99)
			if worst <= TARGET_BAND:
				break
			rates = win_rates(breeds, fights, pass_number + 2)
		rates = win_rates(breeds, fights * 2, 99)
		_print_rates("after", breeds, rates)
		for breed: BreedData in breeds:
			ResourceSaver.save(breed, breed.resource_path)
	quit()


## Round-robin inside one class. Returns each breed's share of fights won.
static func win_rates(breeds: Array[BreedData], fights_per_pair: int, seed_value: int) -> Dictionary[StringName, float]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var wins: Dictionary[StringName, int] = {}
	var dogs: Array[DogData] = []
	for breed: BreedData in breeds:
		wins[breed.id] = 0
		dogs.append(DogFactory.create(breed, breed.breed_name, rng, 0.0))
		dogs.back().temper = 50
		dogs.back().loyalty = 50
	for a: int in dogs.size():
		for b: int in range(a + 1, dogs.size()):
			for n: int in fights_per_pair:
				var result: FightResult = FightSim.simulate(dogs[a], dogs[b], rng)
				wins[breeds[a if result.winner == 0 else b].id] += 1
	var rates: Dictionary[StringName, float] = {}
	var total: float = fights_per_pair * (breeds.size() - 1)
	for breed: BreedData in breeds:
		rates[breed.id] = wins[breed.id] / total
	return rates


func _print_rates(label: String, breeds: Array[BreedData], rates: Dictionary[StringName, float]) -> void:
	for breed: BreedData in breeds:
		print("%-7s %-20s win %4.1f%%  HP %3d DMG %2d STA %2d SPD %2d" % [
			label, breed.breed_name, rates[breed.id] * 100.0,
			breed.base_hp, breed.base_damage, breed.base_stamina, breed.base_speed,
		])
