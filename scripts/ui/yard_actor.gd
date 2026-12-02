class_name YardActor
extends Node2D
## Someone in the kennel yard: one of your dogs wandering the floor, or a member of
## staff at their station. Its position is the spot under its paws. Click it to talk.

signal clicked(actor: YardActor)

const WALK_SPEED: float = 22.0
const REST_POSES: Array[StringName] = [&"idle", &"idle", &"sit", &"bark", &"upright", &"lie"]
const GOOD_CONDITION: int = 70
const EMOTES: Dictionary[StringName, Texture2D] = {
	&"pet": preload("res://assets/ui/icons/hud_heart.png"),
	&"treat": preload("res://assets/ui/icons/hud_bone.png"),
	&"feast": preload("res://assets/ui/icons/hud_bone.png"),
	&"checkup": preload("res://assets/ui/icons/hud_cross.png"),
	&"training": preload("res://assets/ui/icons/hud_star.png"),
}
const ROLE_ICONS: Dictionary[StaffData.Role, Texture2D] = {
	StaffData.Role.VET: preload("res://assets/ui/icons/hud_cross.png"),
	StaffData.Role.COACH: preload("res://assets/ui/icons/hud_glove.png"),
	StaffData.Role.COOK: preload("res://assets/ui/icons/hud_bone.png"),
}
## Where the tag and the click area sit for a dog on all fours and for staff standing up.
const DOG_TAG_TOP: float = -88.0
const STAFF_TAG_TOP: float = -106.0
const DOG_HIT: Rect2 = Rect2(-30, -60, 60, 62)
const STAFF_HIT: Rect2 = Rect2(-18, -84, 36, 86)
const DOG_EMOTE_Y: float = -80.0
const STAFF_EMOTE_Y: float = -100.0

## Set one of these with show_dog() or show_staff().
var dog: DogData
var staff: StaffData
## The stretch of floor a dog may walk: x from, x to.
var walk_range: Vector2 = Vector2(40.0, 600.0)

var _x: float = 0.0
var _target_x: float = 0.0
var _walking: bool = false
var _wait: float = 0.0
var _selected: bool = false
var _hovered: bool = false
var _emote_tween: Tween

@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _emote: Sprite2D = %Emote
@onready var _tag: VBoxContainer = %Tag
@onready var _role_icon: TextureRect = %RoleIcon
@onready var _name_label: Label = %NameLabel
@onready var _cond_bar: ProgressBar = %CondBar
@onready var _hit: Button = %HitButton


func _ready() -> void:
	_hit.pressed.connect(_on_pressed)
	_hit.mouse_entered.connect(_on_hover.bind(true))
	_hit.mouse_exited.connect(_on_hover.bind(false))
	_x = position.x
	_wait = randf_range(0.5, 4.0)


func show_dog(new_dog: DogData) -> void:
	dog = new_dog
	staff = null
	if not is_node_ready():
		await ready
	_sprite.sprite_frames = DogSprites.frames_for(dog.breed)
	_sprite.play(&"idle")
	_role_icon.hide()
	_cond_bar.show()
	_place_parts(DOG_TAG_TOP, DOG_HIT, DOG_EMOTE_Y)
	_hit.tooltip_text = ""
	refresh()


func show_staff(member: StaffData) -> void:
	staff = member
	dog = null
	if not is_node_ready():
		await ready
	position = Vector2(member.station)
	_x = position.x
	_sprite.sprite_frames = member.sprite_frames()
	_sprite.flip_h = member.faces_right
	_sprite.play(&"idle")
	_role_icon.texture = ROLE_ICONS[member.role]
	_role_icon.show()
	_cond_bar.hide()
	_name_label.text = member.display_name
	_place_parts(STAFF_TAG_TOP, STAFF_HIT, STAFF_EMOTE_Y)
	_hit.tooltip_text = member.role_name()
	_update_tag_style()


## Call after the dog's numbers change.
func refresh() -> void:
	if dog == null or not is_node_ready():
		return
	_name_label.text = dog.name
	_cond_bar.value = dog.health
	if dog.health >= GOOD_CONDITION:
		_cond_bar.theme_type_variation = &"GreenBar"
	elif dog.health >= GameState.MIN_FIGHT_CONDITION:
		_cond_bar.theme_type_variation = &"OrangeBar"
	else:
		_cond_bar.theme_type_variation = &"RedBar"
	_update_tag_style()
	if _is_worn_out() and _sprite.animation != &"lie":
		_walking = false
		_sprite.play(&"lie")


func set_selected(on: bool) -> void:
	_selected = on
	if is_node_ready():
		_update_tag_style()


## A little show after being looked after: an icon floats up and the actor cheers.
func react(care: StringName) -> void:
	if not is_node_ready():
		return
	if EMOTES.has(care):
		_emote.texture = EMOTES[care]
		var rest_y: float = STAFF_EMOTE_Y if staff != null else DOG_EMOTE_Y
		_emote.position.y = rest_y
		_emote.modulate.a = 1.0
		_emote.show()
		if _emote_tween != null:
			_emote_tween.kill()
		_emote_tween = create_tween()
		_emote_tween.tween_property(_emote, "position:y", rest_y - 12.0, 0.5)
		_emote_tween.tween_property(_emote, "modulate:a", 0.0, 0.4)
		_emote_tween.tween_callback(_emote.hide)
	_walking = false
	_wait = 1.4
	if staff != null or not _is_worn_out():
		_sprite.play(&"run" if care == &"training" else &"cheer")


func _process(delta: float) -> void:
	if staff != null:
		_idle_staff(delta)
	elif dog != null:
		_wander(delta)


func _idle_staff(delta: float) -> void:
	if _sprite.animation == &"idle":
		return
	_wait -= delta
	if _wait <= 0.0:
		_sprite.play(&"idle")


## Dogs stand about for a few seconds, then stroll to another spot on their lane.
func _wander(delta: float) -> void:
	if _walking:
		_x = move_toward(_x, _target_x, WALK_SPEED * delta)
		position.x = roundf(_x)
		if is_equal_approx(_x, _target_x):
			_walking = false
			_wait = randf_range(2.0, 6.0)
			_sprite.play(REST_POSES[randi() % REST_POSES.size()])
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _is_worn_out():
		_wait = 2.0
		if _sprite.animation != &"lie":
			_sprite.play(&"lie")
		return
	_target_x = randf_range(walk_range.x, walk_range.y)
	# The sheets face left.
	_sprite.flip_h = _target_x > _x
	_sprite.play(&"walk")
	_walking = true


func _is_worn_out() -> bool:
	return dog != null and (dog.is_injured() or dog.health < GameState.MIN_FIGHT_CONDITION)


func _place_parts(tag_top: float, hit: Rect2, emote_y: float) -> void:
	var tag_height: float = _tag.size.y
	_tag.position.y = tag_top
	_tag.size.y = tag_height
	_hit.position = hit.position
	_hit.size = hit.size
	_emote.position.y = emote_y


func _update_tag_style() -> void:
	var gold: bool = _selected or _hovered or staff != null
	_name_label.theme_type_variation = &"GoldTagLabel" if gold else &"TagLabel"


func _on_hover(inside: bool) -> void:
	_hovered = inside
	_update_tag_style()


func _on_pressed() -> void:
	if staff != null:
		_wait = 0.9
		_sprite.play(&"cheer")
	clicked.emit(self)


## Sends a dog that is outside its walk range strolling back into it.
func come_into_range() -> void:
	if dog == null or _is_worn_out() or (_x >= walk_range.x and _x <= walk_range.y):
		return
	_target_x = randf_range(lerpf(walk_range.x, walk_range.y, 0.5), walk_range.y)
	_sprite.flip_h = _target_x > _x
	_sprite.play(&"walk")
	_walking = true
