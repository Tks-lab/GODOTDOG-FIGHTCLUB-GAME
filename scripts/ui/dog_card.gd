class_name DogCard
extends PanelContainer
## Shows one dog (or a breed's baseline) with its animated sprite and stat bars.

const SPRITE_SCALE: int = 2
const FLOOR_MARGIN: int = 8
const HP_BAR_MAX: int = 160
const IDLE_ANIMATIONS: Array[StringName] = [&"idle", &"idle", &"sit", &"bark", &"upright", &"lie"]
const INJURED_COLOR: Color = Color("ff8c66")
const FINE_COLOR: Color = Color("8fd98a")

var _dog: DogData

@onready var _stage: Control = %Stage
@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _name_label: Label = %NameLabel
@onready var _sub_label: Label = %SubLabel
@onready var _level_label: Label = %LevelLabel
@onready var _xp_bar: ProgressBar = %XpBar
@onready var _hp_bar: StatBar = %HpBar
@onready var _damage_bar: StatBar = %DamageBar
@onready var _stamina_bar: StatBar = %StaminaBar
@onready var _speed_bar: StatBar = %SpeedBar
@onready var _condition_bar: StatBar = %ConditionBar
@onready var _info_label: Label = %InfoLabel
@onready var _status_label: Label = %StatusLabel
@onready var _pose_timer: Timer = %PoseTimer


func _ready() -> void:
	_stage.resized.connect(_place_sprite)
	_pose_timer.timeout.connect(_change_pose)
	_place_sprite()
	if _dog == null:
		clear()


func show_dog(dog: DogData) -> void:
	_dog = dog
	if not is_node_ready():
		await ready
	if dog == null:
		clear()
		return
	_sprite.show()
	_sprite.sprite_frames = DogSprites.frames_for(dog.breed)
	_sprite.play(&"idle")
	_name_label.text = dog.name
	_sub_label.text = "%s\n%s  %s" % [
		dog.breed_name(),
		dog.breed.weight_class_name() if dog.breed != null else "No class",
		dog.archetype_name(),
	]
	_level_label.text = "Lv %d" % dog.level
	_xp_bar.max_value = DogProgress.XP_PER_LEVEL
	_xp_bar.value = dog.xp
	_hp_bar.set_stat(dog.max_hp, HP_BAR_MAX)
	_damage_bar.set_stat(dog.damage)
	_stamina_bar.set_stat(dog.stamina)
	_speed_bar.set_stat(dog.speed)
	_condition_bar.set_stat(dog.health)
	_info_label.text = "Record %s   Rating %d   $%d" % [dog.record_text(), dog.overall_rating(), dog.value]
	if dog.is_injured():
		_status_label.text = ", ".join(dog.injuries)
		_status_label.add_theme_color_override("font_color", INJURED_COLOR)
	else:
		_status_label.text = "Temper %d   Loyalty %d" % [dog.temper, dog.loyalty]
		_status_label.remove_theme_color_override("font_color")


## Shows what a typical dog of this breed looks like, at base stats.
func show_breed(breed: BreedData) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var sample: DogData = DogFactory.create(breed, breed.breed_name, rng, 0.0)
	sample.temper = 50
	sample.loyalty = 50
	await show_dog(sample)
	_sub_label.text = "%s\n%s  %s" % [breed.role, breed.weight_class_name(), breed.archetype_name()]
	_level_label.text = "Base"
	_info_label.text = "%d-%d kg   %d-%d cm   %d km/h" % [
		breed.weight_kg_min, breed.weight_kg_max, breed.height_cm_min, breed.height_cm_max, breed.top_speed_kmh,
	]
	_status_label.text = "From %s" % breed.origin


func clear() -> void:
	_dog = null
	_sprite.hide()
	_name_label.text = "No dog selected"
	_sub_label.text = "\n"
	_level_label.text = "Lv -"
	_xp_bar.value = 0
	for bar: StatBar in [_hp_bar, _damage_bar, _stamina_bar, _speed_bar, _condition_bar]:
		bar.set_stat(0)
	_info_label.text = ""
	_status_label.text = ""


func play(animation: StringName) -> void:
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(animation):
		_sprite.play(animation)


## Stands the dog's paws on the stage floor, centred.
func _place_sprite() -> void:
	var floor_y: float = _stage.size.y - FLOOR_MARGIN
	var paws_below_centre: float = (DogSprites.FEET_Y - DogSprites.FRAME.y / 2.0) * SPRITE_SCALE
	_sprite.position = Vector2(roundf(_stage.size.x / 2.0), floor_y - paws_below_centre)


func _change_pose() -> void:
	if _dog == null or not _sprite.visible:
		return
	play(IDLE_ANIMATIONS[randi() % IDLE_ANIMATIONS.size()])
