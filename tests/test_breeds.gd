extends GutTest
## Roster and balance checks for the breed data. See docs/BREEDS.md.

const BREEDS_PER_CLASS: int = 5
const BalanceTool: GDScript = preload("res://tools/balance_breeds.gd")
## Fights per pairing in the balance test. Enough to be stable, quick enough to run every time.
const BALANCE_FIGHTS: int = 250
## Every breed must win between 42% and 58% of its fights inside its class.
const WIN_RATE_BAND: float = 0.08


func test_all_fifteen_breeds_load() -> void:
	var breeds: Array[BreedData] = BreedCatalog.all()
	assert_eq(breeds.size(), 15)
	var ids: Dictionary[StringName, bool] = {}
	for breed: BreedData in breeds:
		assert_ne(breed.breed_name, "", "breed has a name")
		assert_ne(breed.description, "", "%s has a description" % breed.breed_name)
		assert_not_null(breed.sprite_sheet, "%s has a sprite sheet" % breed.breed_name)
		assert_not_null(breed.portrait, "%s has a portrait" % breed.breed_name)
		ids[breed.id] = true
	assert_eq(ids.size(), 15, "breed ids are unique")


func test_by_id_finds_a_breed() -> void:
	assert_eq(BreedCatalog.by_id(&"kangal").breed_name, "Kangal")
	assert_null(BreedCatalog.by_id(&"poodle"))


func test_each_class_has_five_breeds_and_every_style() -> void:
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
		assert_eq(breeds.size(), BREEDS_PER_CLASS, BreedData.WEIGHT_CLASS_NAMES[weight_class])
		var styles: Dictionary[int, bool] = {}
		for breed: BreedData in breeds:
			styles[breed.archetype] = true
		assert_eq(styles.size(), 3, "%s offers all three styles" % BreedData.WEIGHT_CLASS_NAMES[weight_class])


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
		assert_between(breed.base_hp, 50, 160, "%s HP" % breed.breed_name)
		assert_between(breed.base_damage, 20, 99, "%s damage" % breed.breed_name)
		assert_between(breed.base_stamina, 20, 99, "%s stamina" % breed.breed_name)
		assert_between(breed.base_speed, 20, 99, "%s speed" % breed.breed_name)


func test_breeds_win_about_half_their_fights_inside_their_class() -> void:
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var breeds: Array[BreedData] = BreedCatalog.in_class(weight_class)
		var rates: Dictionary[StringName, float] = BalanceTool.win_rates(breeds, BALANCE_FIGHTS, 12345)
		for breed: BreedData in breeds:
			assert_almost_eq(rates[breed.id], 0.5, WIN_RATE_BAND, "%s win rate in class" % breed.breed_name)


func test_heavier_classes_have_more_hp_and_damage() -> void:
	var previous_hp: float = 0.0
	var previous_damage: float = 0.0
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var hp: float = 0.0
		var damage: float = 0.0
		for breed: BreedData in BreedCatalog.in_class(weight_class):
			hp += breed.base_hp / float(BREEDS_PER_CLASS)
			damage += breed.base_damage / float(BREEDS_PER_CLASS)
		assert_gt(hp, previous_hp, "%s average HP" % BreedData.WEIGHT_CLASS_NAMES[weight_class])
		assert_gt(damage, previous_damage, "%s average damage" % BreedData.WEIGHT_CLASS_NAMES[weight_class])
		previous_hp = hp
		previous_damage = damage


func test_stats_follow_the_real_dogs() -> void:
	var husky: BreedData = BreedCatalog.by_id(&"siberian_husky")
	var caucasian: BreedData = BreedCatalog.by_id(&"caucasian_shepherd")
	var doberman: BreedData = BreedCatalog.by_id(&"doberman")
	var bully: BreedData = BreedCatalog.by_id(&"american_bully")
	assert_gt(caucasian.base_hp, husky.base_hp, "the giant has more HP than the sled dog")
	assert_gt(caucasian.base_damage, husky.base_damage, "and hits harder")
	assert_gt(husky.base_stamina, caucasian.base_stamina, "the sled dog outlasts the giant")
	assert_gt(doberman.base_speed, bully.base_speed, "the Doberman outruns the Bully")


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


func test_sprite_frames_have_every_animation() -> void:
	var frames: SpriteFrames = DogSprites.frames_for(BreedCatalog.by_id(&"great_dane"))
	for animation: StringName in DogSprites.ANIMATIONS:
		assert_true(frames.has_animation(animation), "animation %s" % animation)
		assert_gt(frames.get_frame_count(animation), 0, "%s has frames" % animation)
	assert_eq(DogSprites.frames_for(BreedCatalog.by_id(&"great_dane")), frames, "frames are cached per breed")
