class_name BreedData
extends Resource
## One dog breed: real-world reference figures plus the balanced base stats
## every fighter of that breed starts from. See docs/BREEDS.md for the method.

enum WeightClass { MIDDLEWEIGHT, HEAVYWEIGHT, SUPER_HEAVYWEIGHT }

const WEIGHT_CLASS_NAMES: Dictionary[WeightClass, String] = {
	WeightClass.MIDDLEWEIGHT: "Middleweight",
	WeightClass.HEAVYWEIGHT: "Heavyweight",
	WeightClass.SUPER_HEAVYWEIGHT: "Super Heavyweight",
}
const WEIGHT_CLASS_SHORT: Dictionary[WeightClass, String] = {
	WeightClass.MIDDLEWEIGHT: "MW",
	WeightClass.HEAVYWEIGHT: "HW",
	WeightClass.SUPER_HEAVYWEIGHT: "SHW",
}
const ARCHETYPE_NAMES: Array[String] = ["Tank", "Biter", "Speedster"]

@export var id: StringName = &""
@export var breed_name: String = ""
@export var weight_class: WeightClass = WeightClass.MIDDLEWEIGHT
## Default fighting style. Same values as DogData.Archetype.
@export_enum("Tank", "Biter", "Speedster") var archetype: int = 0
@export_multiline var description: String = ""

@export_group("Art")
## 8 x 9 frames of 72 x 56, built by tools/generate_breed_sprites.gd. See DogSprites for the layout.
@export var sprite_sheet: Texture2D
## 24 x 24 head icon.
@export var portrait: Texture2D

@export_group("Real-world reference (adult male)")
@export var origin: String = ""
@export var role: String = ""
@export var weight_kg_min: int = 0
@export var weight_kg_max: int = 0
@export var height_cm_min: int = 0
@export var height_cm_max: int = 0
## Approximate sprint speed.
@export var top_speed_kmh: int = 0
## 1 = short bursts only, 5 = bred to work all day.
@export_range(1, 5) var endurance: int = 3
## 0 = lean, 1 = strong, 2 = heavy head and jaw.
@export_range(0, 2) var build: int = 0

@export_group("Base stats")
@export_range(1, 200) var base_hp: int = 80
@export_range(1, 100) var base_damage: int = 50
@export_range(1, 100) var base_stamina: int = 50
@export_range(1, 100) var base_speed: int = 50


func weight_class_name() -> String:
	return WEIGHT_CLASS_NAMES[weight_class]


func weight_class_short() -> String:
	return WEIGHT_CLASS_SHORT[weight_class]


func archetype_name() -> String:
	return ARCHETYPE_NAMES[archetype]


## Midpoint of the adult male weight range.
func weight_kg() -> float:
	return (weight_kg_min + weight_kg_max) / 2.0


func base_rating() -> int:
	return DogData.rating_of(base_hp, base_damage, base_stamina, base_speed)
