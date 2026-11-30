class_name BreedCatalog
extends RefCounted
## Every breed in the game, lightest class first.

const BREED_PATHS: Array[String] = [
	"res://data/breeds/siberian_husky.tres",
	"res://data/breeds/belgian_malinois.tres",
	"res://data/breeds/labrador_retriever.tres",
	"res://data/breeds/german_shepherd.tres",
	"res://data/breeds/american_bully.tres",
	"res://data/breeds/alaskan_malamute.tres",
	"res://data/breeds/doberman.tres",
	"res://data/breeds/dogo_argentino.tres",
	"res://data/breeds/cane_corso.tres",
	"res://data/breeds/rottweiler.tres",
	"res://data/breeds/american_akita.tres",
	"res://data/breeds/bullmastiff.tres",
	"res://data/breeds/kangal.tres",
	"res://data/breeds/great_dane.tres",
	"res://data/breeds/caucasian_shepherd.tres",
]


static func all() -> Array[BreedData]:
	var breeds: Array[BreedData] = []
	for path: String in BREED_PATHS:
		var breed: BreedData = load(path) as BreedData
		if breed == null:
			push_error("Breed missing or not a BreedData: %s" % path)
			continue
		breeds.append(breed)
	return breeds


static func in_class(weight_class: BreedData.WeightClass) -> Array[BreedData]:
	var breeds: Array[BreedData] = []
	for breed: BreedData in all():
		if breed.weight_class == weight_class:
			breeds.append(breed)
	return breeds


static func by_id(id: StringName) -> BreedData:
	for breed: BreedData in all():
		if breed.id == id:
			return breed
	return null
