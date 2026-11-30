extends GutTest
## Roster and balance checks for the breed data. See docs/BREEDS.md.

const BREEDS_PER_CLASS: int = 5
## No breed's rating may sit further than this from its class average.
const RATING_BAND: float = 0.08


func test_all_fifteen_breeds_load() -> void:
	var breeds: Array[BreedData] = BreedCatalog.all()
	assert_eq(breeds.size(), 15)
	var ids: Dictionary[StringName, bool] = {}
	for breed: BreedData in breeds:
		assert_ne(breed.breed_name, "", "breed has a name")
		assert_ne(breed.description, "", "%s has a description" % breed.breed_name)
		ids[breed.id] = true
	assert_eq(ids.size(), 15, "breed ids are unique")


func test_by_id_finds_a_breed() -> void:
	assert_eq(BreedCatalog.by_id(&"kangal").breed_name, "Kangal")
	assert_null(BreedCatalog.by_id(&"poodle"))


func test_each_class_has_five_breeds_and_every_archetype() -> void:
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
		assert_eq(breeds.size(), BREEDS_PER_CLASS, BreedData.WEIGHT_CLASS_NAMES[weight_class])
		var archetypes: Dictionary[int, bool] = {}
		for breed: BreedData in breeds:
			archetypes[breed.archetype] = true
		assert_eq(archetypes.size(), 3, "%s offers all three archetypes" % BreedData.WEIGHT_CLASS_NAMES[weight_class])


func test_classes_are_split_by_real_weight() -> void:
	var heaviest_so_far: float = 0.0
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var lightest: float = INF
		var heaviest: float = 0.0
		for breed: BreedData in BreedCatalog.in_class(weight_class):
			lightest = minf(lightest, breed.weight_kg())
			heaviest = maxf(heaviest, breed.weight_kg())
		assert_gt(lightest, heaviest_so_far, "%s starts above the class below" % BreedData.WEIGHT_CLASS_NAMES[weight_class])
		heaviest_so_far = heaviest


func test_base_stats_are_in_range() -> void:
	for breed: BreedData in BreedCatalog.all():
		assert_between(breed.base_hp, 50, 150, "%s HP" % breed.breed_name)
		assert_between(breed.base_damage, 20, 95, "%s damage" % breed.breed_name)
		assert_between(breed.base_stamina, 20, 95, "%s stamina" % breed.breed_name)
		assert_between(breed.base_speed, 20, 95, "%s speed" % breed.breed_name)


func test_breeds_are_balanced_inside_their_class() -> void:
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
		var average: float = _average_rating(breeds)
		for breed: BreedData in breeds:
			assert_almost_eq(float(breed.base_rating()), average, average * RATING_BAND, "%s rating vs class average" % breed.breed_name)


func test_heavier_classes_are_stronger_overall() -> void:
	var middle: float = _average_rating(BreedCatalog.in_class(BreedData.WeightClass.MIDDLEWEIGHT))
	var heavy: float = _average_rating(BreedCatalog.in_class(BreedData.WeightClass.HEAVYWEIGHT))
	var super_heavy: float = _average_rating(BreedCatalog.in_class(BreedData.WeightClass.SUPER_HEAVYWEIGHT))
	assert_gt(heavy, middle)
	assert_gt(super_heavy, heavy)


func test_stats_follow_the_real_dogs() -> void:
	var husky: BreedData = BreedCatalog.by_id(&"siberian_husky")
	var caucasian: BreedData = BreedCatalog.by_id(&"caucasian_shepherd")
	var doberman: BreedData = BreedCatalog.by_id(&"doberman")
	var bully: BreedData = BreedCatalog.by_id(&"american_bully")
	assert_gt(caucasian.base_hp, husky.base_hp, "the heaviest dog has the most HP")
	assert_gt(caucasian.base_damage, husky.base_damage, "and hits hardest")
	assert_gt(husky.base_stamina, caucasian.base_stamina, "the sled dog outlasts the giant")
	assert_gt(doberman.base_speed, bully.base_speed, "the Doberman outruns the Bully")
	for breed: BreedData in BreedCatalog.all():
		assert_lte(breed.base_hp, caucasian.base_hp, "the Caucasian Shepherd has the most HP")


func test_factory_builds_a_dog_near_its_breed() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2040
	var breed: BreedData = BreedCatalog.by_id(&"rottweiler")
	for i: int in 20:
		var dog: DogData = DogFactory.create(breed, "Test", rng)
		assert_eq(dog.breed, breed)
		assert_eq(dog.archetype, DogData.Archetype.TANK)
		assert_almost_eq(float(dog.max_hp), float(breed.base_hp), breed.base_hp * 0.1 + 1.0)
		assert_almost_eq(float(dog.damage), float(breed.base_damage), breed.base_damage * 0.1 + 1.0)
		assert_eq(dog.value, DogFactory.value_of(dog))


func test_factory_is_repeatable_with_the_same_seed() -> void:
	var breed: BreedData = BreedCatalog.by_id(&"doberman")
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = 7
	rng_b.seed = 7
	var a: DogData = DogFactory.create(breed, "A", rng_a)
	var b: DogData = DogFactory.create(breed, "B", rng_b)
	assert_eq([a.max_hp, a.damage, a.stamina, a.speed], [b.max_hp, b.damage, b.stamina, b.speed])


func _average_rating(breeds: Array[BreedData]) -> float:
	var total: float = 0.0
	for breed: BreedData in breeds:
		total += breed.base_rating()
	return total / breeds.size()
