class_name DogTile
extends Button
## A dog standing in its stall, with the facts you need at a glance:
## name, level, breed, weight class, record and condition. Used as a toggle
## button wherever dogs are picked (kennel pens, market listings).

const SPRITE_SCALE: int = 2
const FLOOR_MARGIN: int = 8
const POSES: Array[StringName] = [&"idle", &"idle", &"sit", &"bark", &"upright", &"lie"]
const PEN_BACK: Texture2D = preload("res://assets/ui/club/pen_back.png")
const PEN_EMPTY: Texture2D = preload("res://assets/ui/club/pen_empty.png")
const CLASS_COLORS: Dictionary[BreedData.WeightClass, Color] = {
	BreedData.WeightClass.MIDDLEWEIGHT: Color("8db4ee"),
	BreedData.WeightClass.HEAVYWEIGHT: Color("efa35a"),
	BreedData.WeightClass.SUPER_HEAVYWEIGHT: Color("f08a8f"),
}
const GOOD_CONDITION: int = 70
const PRICE_OK_COLOR: Color = Color("8fd98a")
const PRICE_HIGH_COLOR: Color = Color("f08a8f")

## The dog on show, or null for an empty stall.
var dog: DogData

@onready var _stage: Control = %Stage
@onready var _back: TextureRect = %Back
@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _info: VBoxContainer = %Info
@onready var _name_label: Label = %NameLabel
@onready var _level_label: Label = %LevelLabel
@onready var _breed_label: Label = %BreedLabel
@onready var _class_chip: PanelContainer = %ClassChip
@onready var _class_label: Label = %ClassLabel
@onready var _style_label: Label = %StyleLabel
@onready var _trophy_icon: TextureRect = %TrophyIcon
@onready var _cond_bar: ProgressBar = %CondBar
@onready var _cond_label: Label = %CondLabel
@onready var _tag_label: Label = %TagLabel
@onready var _price_chip: PanelContainer = %PriceChip
@onready var _price_label: Label = %PriceLabel
@onready var _empty_label: Label = %EmptyLabel
@onready var _pose_timer: Timer = %PoseTimer


func _ready() -> void:
	_stage.resized.connect(_place_sprite)
	_pose_timer.wait_time = randf_range(2.5, 5.5)
	_pose_timer.timeout.connect(_change_pose)
	_place_sprite()
	if dog == null:
		show_empty(_empty_label.text)


## `status` replaces the record line with a warning (an injury). A `price` of 0 or more
## hangs a price tag on the stall, red when it is more than the player has.
func show_dog(new_dog: DogData, status: String = "", price: int = -1, affordable: bool = true) -> void:
	if new_dog == null:
		show_empty(_empty_label.text if is_node_ready() else "")
		return
	dog = new_dog
	if not is_node_ready():
		await ready
	disabled = false
	_empty_label.hide()
	_info.show()
	_back.texture = PEN_BACK
	_sprite.show()
	_sprite.sprite_frames = DogSprites.frames_for(dog.breed)
	_sprite.play(&"lie" if _is_worn_out() else &"idle")
	_name_label.text = dog.name
	_level_label.text = "Lv %d" % dog.level
	_breed_label.text = dog.breed_name()
	_class_label.text = dog.weight_class_short()
	if dog.breed != null:
		_class_chip.self_modulate = CLASS_COLORS[dog.breed.weight_class]
	_style_label.text = dog.archetype_name()
	_cond_bar.value = dog.health
	_cond_label.text = "%d%%" % dog.health
	if dog.health >= GOOD_CONDITION:
		_cond_bar.theme_type_variation = &"GreenBar"
	elif dog.health >= GameState.MIN_FIGHT_CONDITION:
		_cond_bar.theme_type_variation = &"OrangeBar"
	else:
		_cond_bar.theme_type_variation = &"RedBar"
	_trophy_icon.visible = status == ""
	_tag_label.text = status if status != "" else "%s   OVR %d" % [dog.record_text(), dog.overall_rating()]
	_tag_label.theme_type_variation = &"BadLabel" if status != "" else &""
	_price_chip.visible = price >= 0
	_price_label.text = "$%d" % price
	_price_chip.self_modulate = PRICE_OK_COLOR if affordable else PRICE_HIGH_COLOR
	tooltip_text = "Injuries: %s" % ", ".join(dog.injuries) if dog.is_injured() else ""


func show_empty(text: String) -> void:
	dog = null
	if not is_node_ready():
		await ready
	disabled = true
	set_pressed_no_signal(false)
	_sprite.hide()
	_price_chip.hide()
	_info.hide()
	_back.texture = PEN_EMPTY
	_empty_label.text = text
	_empty_label.show()
	tooltip_text = ""


func _is_worn_out() -> bool:
	return dog != null and (dog.is_injured() or dog.health < GameState.MIN_FIGHT_CONDITION)


## Stands the dog's paws on the stall floor, centred.
func _place_sprite() -> void:
	var floor_y: float = _stage.size.y - FLOOR_MARGIN
	var paws_below_centre: float = (DogSprites.FEET_Y - DogSprites.FRAME.y / 2.0) * SPRITE_SCALE
	_sprite.position = Vector2(roundf(_stage.size.x / 2.0), floor_y - paws_below_centre)


func _change_pose() -> void:
	if dog == null or not _sprite.visible or _sprite.sprite_frames == null or _is_worn_out():
		return
	_sprite.play(POSES[randi() % POSES.size()])
