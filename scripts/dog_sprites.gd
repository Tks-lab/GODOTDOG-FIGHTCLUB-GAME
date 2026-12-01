class_name DogSprites
extends RefCounted
## Turns a breed sprite sheet into SpriteFrames. Every breed sheet shares one layout:
## 8 columns x 9 rows of 72 x 56 frames, dog facing left.

const FRAME: Vector2i = Vector2i(72, 56)
## Row of the frame the paws stand on; use it to line dogs up on a floor.
const FEET_Y: int = 54
const FALLBACK_BREED: String = "res://data/breeds/labrador_retriever.tres"

## name: [sheet row, first column, frame count, fps, loops]
const ANIMATIONS: Dictionary[StringName, Array] = {
	&"idle": [0, 0, 6, 6.0, true],
	&"bark": [0, 6, 2, 6.0, true],
	&"sit": [1, 0, 6, 6.0, true],
	&"lie": [2, 0, 6, 5.0, true],
	&"run": [3, 0, 8, 12.0, true],
	&"walk": [4, 0, 8, 8.0, true],
	&"attack": [5, 0, 8, 16.0, false],
	&"upright": [7, 0, 6, 6.0, true],
	&"cheer": [7, 6, 2, 5.0, true],
	&"sleep": [8, 0, 4, 3.0, true],
}

static var _cache: Dictionary[Texture2D, SpriteFrames] = {}


static func frames_for(breed: BreedData) -> SpriteFrames:
	var sheet: Texture2D = sheet_for(breed)
	if _cache.has(sheet):
		return _cache[sheet]
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation(&"default")
	for anim: StringName in ANIMATIONS:
		var spec: Array = ANIMATIONS[anim]
		frames.add_animation(anim)
		frames.set_animation_speed(anim, spec[3] as float)
		frames.set_animation_loop(anim, spec[4] as bool)
		for n: int in spec[2] as int:
			var atlas: AtlasTexture = AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(Vector2(((spec[1] as int) + n) * FRAME.x, (spec[0] as int) * FRAME.y), FRAME)
			frames.add_frame(anim, atlas)
	_cache[sheet] = frames
	return frames


static func sheet_for(breed: BreedData) -> Texture2D:
	if breed != null and breed.sprite_sheet != null:
		return breed.sprite_sheet
	return (load(FALLBACK_BREED) as BreedData).sprite_sheet


static func portrait_for(breed: BreedData) -> Texture2D:
	if breed != null and breed.portrait != null:
		return breed.portrait
	return (load(FALLBACK_BREED) as BreedData).portrait
