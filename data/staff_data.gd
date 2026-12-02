class_name StaffData
extends Resource
## Someone who works in the kennel yard: the vet, the coach or the cook.
## Staff are dogs too. Their sprites come from tools/generate_staff_sprites.gd.

enum Role { VET, COACH, COOK }

const ROLE_NAMES: Dictionary[Role, String] = {
	Role.VET: "Vet",
	Role.COACH: "Coach",
	Role.COOK: "Cook",
}
const FRAME: Vector2i = Vector2i(72, 56)
## name: [first frame, frame count, fps]
const ANIMATIONS: Dictionary[StringName, Array] = {
	&"idle": [0, 6, 5.0],
	&"cheer": [6, 2, 5.0],
}

@export var id: StringName
@export var display_name: String = ""
@export var role: Role = Role.VET
## Strip of 8 frames of 72 x 56, facing left: 6 standing, 2 cheering.
@export var sprites: Texture2D
## Where they stand in the yard, in screen pixels (the spot under their paws).
@export var station: Vector2i = Vector2i.ZERO
@export var faces_right: bool = false
## What they say when you walk up to them.
@export_multiline var greeting: String = ""
## What they offer, in one line.
@export var offer: String = ""

static var _cache: Dictionary[Texture2D, SpriteFrames] = {}


func role_name() -> String:
	return ROLE_NAMES[role]


func sprite_frames() -> SpriteFrames:
	if sprites == null:
		return null
	if _cache.has(sprites):
		return _cache[sprites]
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim: StringName in ANIMATIONS:
		var spec: Array = ANIMATIONS[anim]
		frames.add_animation(anim)
		frames.set_animation_speed(anim, spec[2] as float)
		frames.set_animation_loop(anim, true)
		for n: int in spec[1] as int:
			var atlas: AtlasTexture = AtlasTexture.new()
			atlas.atlas = sprites
			atlas.region = Rect2(Vector2(((spec[0] as int) + n) * FRAME.x, 0), FRAME)
			frames.add_frame(anim, atlas)
	_cache[sprites] = frames
	return frames
