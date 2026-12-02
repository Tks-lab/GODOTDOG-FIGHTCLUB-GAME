extends SceneTree
## Art pipeline: dresses three breed sheets up as the kennel staff.
## It takes the "upright" and "cheer" frames of a breed (row 7 of its sheet) and
## draws a hat on the head in every frame, so the hat moves with the dog.
##
## Run after generate_breed_sprites.gd:
##   godot --headless --path . -s tools/generate_staff_sprites.gd
## Then: godot --headless --path . --import
##
## Output: assets/sprites/staff/<id>.png, a strip of 8 frames of 72 x 56
## (6 standing, 2 cheering), dog facing left. See StaffData.sprite_frames().

enum Hat { VET, COACH, COOK }

const BREED_DIR: String = "res://assets/sprites/dogs/breeds"
const OUT_DIR: String = "res://assets/sprites/staff"
const FRAME: Vector2i = Vector2i(72, 56)
const UPRIGHT_ROW: int = 7
const FRAME_COUNT: int = 8

## Edit this table to change who works in the yard: id -> [breed sheet, hat].
const STAFF: Dictionary[String, Array] = {
	"doc": ["labrador_retriever", Hat.VET],
	"coach": ["rottweiler", Hat.COACH],
	"cook": ["bullmastiff", Hat.COOK],
}

const OUTLINE: Color = Color("141013")
const WHITE: Color = Color("f6f5ef")
const WHITE_SHADE: Color = Color("c9c7bd")
const RED: Color = Color("d95763")
const RED_DARK: Color = Color("9a3a47")
const GOLD: Color = Color("fac84b")

## Hats as rows of letters, drawn with the bottom row on the dog's head.
## o outline, w white, s white shade, r red, d dark red, g gold, . nothing
const HATS: Dictionary[Hat, Array] = {
	Hat.VET: [
		"..ooooooo..",
		".owwwrwwwo.",
		".owwrrrwso.",
		".owwwrwwso.",
		".ooooooooo.",
	],
	Hat.COACH: [
		"....ooooo..",
		"...orrgrro.",
		"..orrrrrdo.",
		"oooorrrrdo.",
		"orrrrddddo.",
		"oooooooooo.",
	],
	Hat.COOK: [
		"..ooooooo..",
		".owwwwwwso.",
		"owwwwwwwsso",
		"owwwwwwwsso",
		".owwwwwsso.",
		"..owwwsso..",
		"..owwwsso..",
		"..ooooooo..",
	],
}
const INK: Dictionary[String, Color] = {
	"o": OUTLINE, "w": WHITE, "s": WHITE_SHADE, "r": RED, "d": RED_DARK, "g": GOLD,
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for id: String in STAFF:
		var breed: String = STAFF[id][0]
		var sheet: Image = Image.load_from_file(ProjectSettings.globalize_path("%s/%s.png" % [BREED_DIR, breed]))
		if sheet == null:
			push_error("No breed sheet for %s" % breed)
			continue
		sheet.convert(Image.FORMAT_RGBA8)
		var strip: Image = Image.create_empty(FRAME.x * FRAME_COUNT, FRAME.y, false, Image.FORMAT_RGBA8)
		for n: int in FRAME_COUNT:
			var source: Rect2i = Rect2i(n * FRAME.x, UPRIGHT_ROW * FRAME.y, FRAME.x, FRAME.y)
			strip.blit_rect(sheet, source, Vector2i(n * FRAME.x, 0))
			_put_hat(strip, n * FRAME.x, STAFF[id][1] as Hat)
		strip.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, id]))
		print("wrote staff/", id)
	quit()


## Finds the top of the head in one frame and sits the hat on it.
func _put_hat(strip: Image, frame_x: int, hat: Hat) -> void:
	var top: int = -1
	for y: int in FRAME.y:
		for x: int in FRAME.x:
			if strip.get_pixel(frame_x + x, y).a > 0.0:
				top = y
				break
		if top >= 0:
			break
	if top < 0:
		return
	# The skull is the widest run of pixels just under the ear tips.
	var left: int = FRAME.x
	var right: int = -1
	for y: int in range(top + 2, top + 6):
		for x: int in FRAME.x:
			if strip.get_pixel(frame_x + x, y).a > 0.0:
				left = mini(left, x)
				right = maxi(right, x)
	if right < 0:
		return
	var rows: Array = HATS[hat]
	var width: int = (rows[0] as String).length()
	var hat_x: int = frame_x + (left + right) / 2 - width / 2
	var hat_y: int = top + 3 - rows.size()
	for row: int in rows.size():
		var line: String = rows[row]
		for column: int in line.length():
			var key: String = line[column]
			if INK.has(key):
				var x: int = hat_x + column
				var y: int = hat_y + row
				if x >= frame_x and x < frame_x + FRAME.x and y >= 0:
					strip.set_pixel(x, y, INK[key])
