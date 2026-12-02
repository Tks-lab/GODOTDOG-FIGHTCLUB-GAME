extends SceneTree
## Art pipeline for the whole interface, in the game's palette and outline style.
##
## Run:  godot --headless --path . -s tools/generate_ui_art.gd
## Then: godot --headless --path . --import
##
## Output:
##   assets/ui/club/    9-slice frames for the theme (panels, tiles, buttons),
##                      dog stalls, the fight-night face-off stage, the trophy
##   assets/ui/icons/   24 x 24 event icons and 12 x 12 HUD icons

const ICON_DIR: String = "res://assets/ui/icons"
const CLUB_DIR: String = "res://assets/ui/club"

const OUTLINE: Color = Color("141013")
const EDGE: Color = Color("0d0c12")
const CLEAR: Color = Color(0, 0, 0, 0)
const RED: Color = Color("d95763")
const RED_LIGHT: Color = Color("f08a8f")
const RED_DARK: Color = Color("9a3a47")
const BLUE: Color = Color("4f86d6")
const GOLD: Color = Color("fac84b")
const GOLD_LIGHT: Color = Color("ffe9a6")
const GOLD_DARK: Color = Color("b98a2c")
const GOLD_DEEP: Color = Color("7a5a1c")
const BONE: Color = Color("f6f5ef")
const BONE_SHADE: Color = Color("c9c7bd")
const WHITE: Color = Color("f6f5ef")
const STEEL: Color = Color("8f96a3")
const STEEL_DARK: Color = Color("565c68")

const PANEL_FILL: Color = Color("23212d")
const PANEL_LIGHT: Color = Color("5d5873")
const PANEL_DARK: Color = Color("353145")
const HEADER_FILL: Color = Color("191720")
const INSET_FILL: Color = Color("15131b")
const INSET_LIGHT: Color = Color("3a3547")
const TILE_FILL: Color = Color("2b2838")
const TILE_EDGE: Color = Color("4d4663")
const TILE_HOVER_FILL: Color = Color("332f42")
const TILE_HOVER_EDGE: Color = Color("7a7494")
const TILE_ON_FILL: Color = Color("383246")
const DARK_FACE: Color = Color("3a3547")
const DARK_LIGHT: Color = Color("5d5873")
const DARK_LIP: Color = Color("211e29")

const BRICK: Color = Color("2a2733")
const BRICK_LIGHT: Color = Color("332f3f")
const BRICK_DARK: Color = Color("221f2a")
const MORTAR: Color = Color("191720")
const PLANK: Color = Color("4a3a30")
const PLANK_LIGHT: Color = Color("5b4636")
const PLANK_DARK: Color = Color("382a22")
const STRAW: Color = Color("4a4234")
const STRAW_LIGHT: Color = Color("6b5f45")
const LAMP_GLOW: Color = Color("ffe9a6")
const CANVAS: Color = Color("5c6479")
const CANVAS_LIGHT: Color = Color("6f7891")
const CANVAS_DARK: Color = Color("495066")
const APRON: Color = Color("7c2b37")
const CROWD: Color = Color("211e2b")
const CROWD_RIM: Color = Color("4d4663")
const CROWD_FAR: Color = Color("17151d")
const CROWD_FAR_RIM: Color = Color("332f3f")
const ROPE_WHITE: Color = Color("e9e6dc")

## Letters used by the 12 x 12 icons below.
const INK: Dictionary[String, Color] = {
	"G": GOLD, "L": GOLD_LIGHT, "D": GOLD_DARK, "W": BONE, "S": BONE_SHADE,
	"R": RED, "r": RED_LIGHT, "d": RED_DARK, "K": OUTLINE, "B": BLUE, "T": STEEL,
}
const HUD_ICONS: Dictionary[String, Array] = {
	"coin": [
		"", "....GGGG", "...GLLGGG", "..GLGGGGDG", "..GLGDDGDG", "..GGGDGGDG",
		"..GGGDDGDG", "..GGGGGGDG", "...GGGDDG", "....GGGG",
	],
	"calendar": [
		"", "...T....T", "..RRRRRRRR", "..RRRRRRRR", "..WWWWWWWW", "..WKWKWKWW",
		"..WWWWWWWW", "..WKWKWKWW", "..WWWWWWWW", "..SSSSSSSS",
	],
	"bone": [
		"", "", "", ".WW......WW", ".WWW....WWW", "..WWWWWWWW", "..WWWWWWWW", ".WWS....SWW", ".WS......SW",
	],
	"cross": [
		"", "", "..WWWWWWWW", "..WWWRRWWW", "..WWWRRWWW", "..WRRRRRRW",
		"..WRRRRRRW", "..WWWRRWWW", "..WWWRRWWW", "..SSSSSSSS",
	],
	"glove": [
		"", "....RRRR", "...RrrRRR", "..RRrRRRRR", ".RRRRRRRRR", ".RRRRRRRRR",
		"..RRRRRRRR", "...dddddd", "...WWWWWW", "...SSSSSS",
	],
	"heart": [
		"", "", "..RR...RR", ".RrRR.RRRR", ".RrRRRRRRR", ".RRRRRRRRR", "..RRRRRRR", "...RRRRR", "....RRR", ".....R",
	],
	"trophy": [
		"", "..GGGGGGGG", ".GGLGGGGGGG", ".G.GLGGGG.G", ".GGGLGGGGGG", "...GGGGGG",
		"....GGGG", ".....GG", ".....GG", "...DDDDDD", "...DDDDDD",
	],
	"paw": [
		"", "....G..G", ".G..G..G..G", ".GG.G..G.GG", ".GG......GG", "....GGGG",
		"...GGGGGG", "..GGGGGGGG", "..GGGGGGGG", "...GG..GG",
	],
	"star": [
		"", ".....GG", ".....GG", "....GLGG", ".GGGGLGGGGG", "..GGGGGGGG",
		"...GGGGGG", "...GGGGGG", "..GGG..GGG", "..GG....GG",
	],
	"tag": [
		"", "", "...GGGGGGG", "..GGGGGGGG", ".GGKGGGGGG", ".GGGGGGGGG", "..GGGGGGGG", "...DDDDDDD",
	],
	"clock": [
		"", "....WWWW", "..WWWWWWWW", "..WWWKWWWW", ".WWWWKWWWWW", ".WWWWKKKWWW",
		".WWWWWWWWWW", "..WWWWWWWW", "..SWWWWWWS", "....SSSS",
	],
}

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	for dir: String in [ICON_DIR, CLUB_DIR]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_rng.seed = 2040
	# Event icons.
	_save_icon(_bookie(), "event_bookie")
	_save_icon(_rival(), "event_rival")
	_save_icon(_kennel(), "event_kennel")
	for icon_name: String in HUD_ICONS:
		_save_icon(_from_rows(HUD_ICONS[icon_name], 12), "hud_" + icon_name)
	_save_icon(_trophy(), "trophy_big")
	# Theme frames.
	_save(_frame(PANEL_FILL, PANEL_LIGHT, PANEL_DARK, true, true), "panel")
	_save(_frame(HEADER_FILL, PANEL_LIGHT, PANEL_DARK, false, true, GOLD_DARK), "panel_header")
	_save(_frame(INSET_FILL, EDGE, INSET_LIGHT, false, false), "inset")
	_save(_frame(TILE_FILL, TILE_EDGE, TILE_EDGE.darkened(0.3), false, false), "tile")
	_save(_frame(TILE_HOVER_FILL, TILE_HOVER_EDGE, TILE_EDGE, false, false), "tile_hover")
	_save(_frame(TILE_ON_FILL, GOLD, GOLD_DARK, false, false), "tile_selected")
	_save(_frame(Color(INSET_FILL, 0.7), INSET_LIGHT, INSET_LIGHT.darkened(0.3), false, false), "tile_empty")
	_save(_button(GOLD, GOLD_LIGHT, GOLD_DARK, false), "button")
	_save(_button(Color("ffd768"), Color("fff3c9"), GOLD_DARK, false), "button_hover")
	_save(_button(Color("e0ac35"), GOLD_DEEP, GOLD_DARK, true), "button_pressed")
	_save(_button(Color("45414f"), Color("57526a"), Color("2c2936"), false), "button_disabled")
	_save(_button(DARK_FACE, DARK_LIGHT, DARK_LIP, false), "button_dark")
	_save(_button(Color("48425a"), Color("7a7494"), DARK_LIP, false), "button_dark_hover")
	_save(_chip(), "chip")
	# Scenery behind the dogs.
	_save(_stall(96, 76, false), "pen_back")
	_save(_stall(96, 76, true), "pen_empty")
	_save(_stall(204, 160, false), "card_stage")
	_save(_matchup_stage(474, 124), "matchup_stage")
	quit()


func _save(image: Image, file_name: String) -> void:
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [CLUB_DIR, file_name]))
	print("wrote club/", file_name)


func _save_icon(image: Image, file_name: String) -> void:
	_outline(image)
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [ICON_DIR, file_name]))
	print("wrote icons/", file_name)


func _new(width: int, height: int) -> Image:
	return Image.create_empty(width, height, false, Image.FORMAT_RGBA8)


# --- Drawing helpers ---


func _px(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, color)


func _blend(image: Image, x: int, y: int, color: Color, amount: float) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		var under: Color = image.get_pixel(x, y)
		if under.a > 0.0:
			image.set_pixel(x, y, Color(under.lerp(color, amount), under.a))


func _rect(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(Vector2i.ZERO, image.get_size())), color)


func _ellipse(image: Image, cx: float, cy: float, rx: float, ry: float, color: Color) -> void:
	for y: int in image.get_height():
		for x: int in image.get_width():
			var nx: float = (x - cx) / rx
			var ny: float = (y - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				image.set_pixel(x, y, color)


## Dark outline around every shape, like the dog sprites.
func _outline(image: Image) -> void:
	var source: Image = image.duplicate() as Image
	for y: int in image.get_height():
		for x: int in image.get_width():
			if source.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < image.get_width() and ny < image.get_height() and source.get_pixel(nx, ny).a > 0.0:
					image.set_pixel(x, y, OUTLINE)
					break


## Builds a small icon from rows of letters (see INK). Short rows are padded.
func _from_rows(rows: Array, size: int) -> Image:
	var image: Image = _new(size, size)
	for y: int in mini(rows.size(), size):
		var row: String = rows[y]
		for x: int in mini(row.length(), size):
			var letter: String = row[x]
			if INK.has(letter):
				image.set_pixel(x, y, INK[letter])
	return image


func _clear_corners(image: Image) -> void:
	var w: int = image.get_width()
	var h: int = image.get_height()
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		image.set_pixel(corner.x, corner.y, CLEAR)


# --- Theme frames (9-slices) ---


## A bevelled 16 x 16 frame: dark outline, light top-left edge, darker bottom-right edge.
## `studs` adds gold rivets in the corners, `lip` a shadow row underneath,
## `underline` a coloured line along the bottom inside edge.
func _frame(fill: Color, light: Color, dark: Color, studs: bool, lip: bool, underline: Color = CLEAR) -> Image:
	var size: int = 16
	var image: Image = _new(size, size + (1 if lip else 0))
	_rect(image, 0, 0, size, size, EDGE)
	_rect(image, 1, 1, size - 2, size - 2, dark)
	_rect(image, 1, 1, size - 3, size - 3, light)
	_rect(image, 2, 2, size - 4, size - 4, fill)
	if underline.a > 0.0:
		_rect(image, 2, size - 3, size - 4, 1, underline)
	if studs:
		for stud: Vector2i in [Vector2i(3, 3), Vector2i(size - 4, 3), Vector2i(3, size - 4), Vector2i(size - 4, size - 4)]:
			image.set_pixel(stud.x, stud.y, GOLD_DARK)
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(size - 1, 0), Vector2i(0, size - 1), Vector2i(size - 1, size - 1)]:
		image.set_pixel(corner.x, corner.y, CLEAR)
	if lip:
		_rect(image, 1, size, size - 2, 1, Color(0, 0, 0, 0.45))
	return image


## A 16 x 16 button: bright top edge, flat face, darker lip. Pressed sits one pixel lower.
func _button(face: Color, light: Color, lip: Color, pressed: bool) -> Image:
	var image: Image = _new(16, 16)
	if pressed:
		_rect(image, 0, 1, 16, 15, EDGE)
		_rect(image, 1, 2, 14, 13, face)
		_rect(image, 1, 2, 14, 1, light)
		image.set_pixel(0, 1, CLEAR)
		image.set_pixel(15, 1, CLEAR)
		image.set_pixel(0, 15, CLEAR)
		image.set_pixel(15, 15, CLEAR)
		return image
	_rect(image, 0, 0, 16, 16, EDGE)
	_rect(image, 1, 1, 14, 14, face)
	_rect(image, 1, 1, 14, 1, light)
	_rect(image, 1, 12, 14, 3, lip)
	_clear_corners(image)
	return image


## White pill for badges; tinted per node with self_modulate.
func _chip() -> Image:
	var image: Image = _new(8, 8)
	_rect(image, 0, 0, 8, 8, Color.WHITE)
	_clear_corners(image)
	return image


# --- Scenery ---


func _brick_wall(image: Image, top: int, bottom: int) -> void:
	_rect(image, 0, top, image.get_width(), bottom - top, MORTAR)
	var row: int = 0
	for y: int in range(top, bottom, 8):
		var shift: int = 8 if row % 2 == 1 else 0
		for x: int in range(-shift, image.get_width(), 16):
			var roll: float = _rng.randf()
			var color: Color = BRICK
			if roll < 0.14:
				color = BRICK_LIGHT
			elif roll < 0.3:
				color = BRICK_DARK
			_rect(image, x, y, 15, mini(7, bottom - y), color)
		row += 1


## A cone of warm light from the top of the image, widening downwards.
func _light_cone(image: Image, cx: int, top: int, bottom: int, half_top: float, half_bottom: float, strength: float) -> void:
	for y: int in range(top, bottom):
		var t: float = float(y - top) / float(maxi(1, bottom - top))
		var half: int = roundi(lerpf(half_top, half_bottom, t))
		for dx: int in range(-half, half + 1):
			var edge: float = absf(dx) / float(maxi(1, half))
			var amount: float = strength if edge < 0.5 else strength * 0.55
			if edge > 0.8 and (cx + dx + y) % 2 == 1:
				amount = 0.0
			_blend(image, cx + dx, y, LAMP_GLOW, amount * (1.0 - 0.4 * t))


## A dog's stall: brick wall, lamp light, a plank kickboard, straw floor and a bowl.
## The floor line (where paws stand) is 8 px above the bottom edge.
func _stall(w: int, h: int, empty: bool) -> Image:
	var image: Image = _new(w, h)
	var floor_top: int = h - 12
	_brick_wall(image, 0, floor_top)
	_light_cone(image, w / 2, 0, floor_top, w * 0.12, w * 0.42, 0.14)
	# Kickboard.
	_rect(image, 0, floor_top - 16, w, 16, PLANK)
	_rect(image, 0, floor_top - 16, w, 1, PLANK_LIGHT)
	for x: int in range(_rng.randi_range(4, 10), w, 14):
		_rect(image, x, floor_top - 15, 1, 15, PLANK_DARK)
	for n: int in w / 10:
		_px(image, _rng.randi_range(1, w - 2), _rng.randi_range(floor_top - 13, floor_top - 2), PLANK_DARK)
	# Floor with straw.
	_rect(image, 0, floor_top, w, 12, STRAW)
	_rect(image, 0, floor_top, w, 1, STRAW_LIGHT)
	for n: int in w / 2:
		var sx: int = _rng.randi_range(0, w - 3)
		var sy: int = _rng.randi_range(floor_top + 2, h - 2)
		_rect(image, sx, sy, _rng.randi_range(2, 3), 1, GOLD_DARK if n % 3 == 0 else STRAW_LIGHT)
	if not empty:
		# Food bowl.
		var bx: int = w - 20
		_rect(image, bx, floor_top - 5, 12, 6, RED_DARK)
		_rect(image, bx, floor_top - 5, 12, 1, RED_LIGHT)
		_rect(image, bx + 1, floor_top - 4, 10, 2, RED)
		_rect(image, bx + 2, floor_top - 7, 8, 2, PLANK_LIGHT)
	# Side shadows.
	for x: int in 8:
		for y: int in h:
			var amount: float = (8 - x) * 0.07
			_blend(image, x, y, EDGE, amount)
			_blend(image, w - 1 - x, y, EDGE, amount)
	if empty:
		for y: int in h:
			for x: int in w:
				_blend(image, x, y, EDGE, 0.5)
	return image


## Fight night: a strip of the ring with two spotlights, the crowd and the ropes.
## Paws stand 8 px above the bottom edge; blue corner on the left, red on the right.
func _matchup_stage(w: int, h: int) -> Image:
	var image: Image = _new(w, h)
	var floor_top: int = h - 14
	_brick_wall(image, 0, floor_top)
	for y: int in range(0, floor_top):
		for x: int in w:
			_blend(image, x, y, EDGE, 0.3)
	# Two rows of crowd: a far one, then a nearer one.
	for row: Array in [[floor_top - 52, CROWD_FAR, CROWD_FAR_RIM, 3, 5], [floor_top - 36, CROWD, CROWD_RIM, 4, 6]]:
		var x: int = _rng.randi_range(-6, 0)
		while x < w + 8:
			var head: int = _rng.randi_range(row[3], row[4])
			var top: int = (row[0] as int) + _rng.randi_range(-4, 4)
			_ellipse(image, x, top, head, head, row[2])
			_ellipse(image, x, top + 1, head, head, row[1])
			_rect(image, x - head - 2, top + head - 1, head * 2 + 5, floor_top - top, row[1])
			if _rng.randf() < 0.25:
				# A paw in the air.
				_rect(image, x + head + 1, top - 5, 2, 8, row[1])
				_rect(image, x + head, top - 7, 4, 3, row[2])
			x += _rng.randi_range(10, 15)
	_light_cone(image, w / 4, 0, floor_top, 10.0, 70.0, 0.2)
	_light_cone(image, w - w / 4, 0, floor_top, 10.0, 70.0, 0.2)
	# The round pit: dark ground, the mat, and the far half of the padded wall
	# (blue corner on the left, red on the right), like the arena.
	var center: Vector2i = Vector2i(w / 2, floor_top + 6)
	var radius: Vector2i = Vector2i(w / 2 - 8, 20)
	var pads: int = 22
	_rect(image, 0, floor_top, w, h - floor_top, EDGE)
	for dx: int in range(-radius.x, radius.x + 1):
		var t: float = float(dx) / radius.x
		var x: int = center.x + dx
		var back: int = center.y - roundi(radius.y * sqrt(1.0 - t * t))
		var index: int = floori((asin(t) / PI + 0.5) * pads)
		var next_index: int = floori((asin(minf(float(dx + 1) / radius.x, 1.0)) / PI + 0.5) * pads)
		var pad: Color = DARK_FACE
		if index < 8:
			pad = BLUE.darkened(0.2)
		elif index >= pads - 8:
			pad = RED.darkened(0.2)
		pad = pad.darkened(0.45 * pow(absf(t), 4.0))
		_rect(image, x, back, 1, h - back, CANVAS)
		_rect(image, x, back, 1, 3, CANVAS_DARK)
		_rect(image, x, back - 12, 1, 12, pad.darkened(0.4) if index != next_index and absi(dx) < radius.x - 4 else pad)
		_px(image, x, back - 9, GOLD_DARK)
		_px(image, x, back - 1, pad.darkened(0.5))
		_rect(image, x, back - 15, 1, 3, pad.lightened(0.22))
		_px(image, x, back - 15, pad.lightened(0.45))
		_px(image, x, back - 16, EDGE)
	# The painted circle on the mat.
	for step: int in 720:
		var angle: float = TAU * step / 720.0
		var ring: Vector2i = Vector2i(center.x + roundi(cos(angle) * 160.0), center.y + 3 + roundi(sin(angle) * 11.0))
		if ring.y < h - 1:
			_px(image, ring.x, ring.y, GOLD_DARK)
	_rect(image, 0, h - 1, w, 1, CANVAS_DARK)
	return image


# --- Icons ---


## A gold coin stamped with the club's paw.
func _bookie() -> Image:
	var image: Image = _new(24, 24)
	_ellipse(image, 11.5, 11.5, 9.0, 9.0, GOLD_DARK)
	_ellipse(image, 11.5, 11.0, 8.0, 8.0, GOLD)
	_ellipse(image, 9.5, 8.0, 3.0, 2.0, GOLD_LIGHT)
	_ellipse(image, 11.5, 13.5, 3.2, 2.6, GOLD_DARK)
	for toe: Vector2 in [Vector2(7.0, 10.0), Vector2(10.0, 8.0), Vector2(13.0, 8.0), Vector2(16.0, 10.0)]:
		_ellipse(image, toe.x, toe.y, 1.1, 1.4, GOLD_DARK)
	return image


## A red boxing glove.
func _rival() -> Image:
	var image: Image = _new(24, 24)
	_ellipse(image, 12.5, 9.5, 7.0, 6.5, RED)
	_ellipse(image, 6.5, 12.0, 3.0, 3.5, RED)
	_rect(image, 8, 13, 10, 4, RED)
	_ellipse(image, 10.5, 6.5, 2.5, 1.5, RED_LIGHT)
	_rect(image, 8, 15, 10, 1, RED_DARK)
	_px(image, 8, 12, RED_DARK)
	_px(image, 9, 13, RED_DARK)
	_rect(image, 8, 17, 10, 4, WHITE)
	_rect(image, 8, 20, 10, 1, BONE_SHADE)
	return image


## A bone.
func _kennel() -> Image:
	var image: Image = _new(24, 24)
	_rect(image, 6, 10, 12, 4, BONE)
	for knob: Vector2 in [Vector2(5.0, 9.0), Vector2(5.0, 14.0), Vector2(18.0, 9.0), Vector2(18.0, 14.0)]:
		_ellipse(image, knob.x, knob.y, 2.6, 2.6, BONE)
	_rect(image, 6, 13, 12, 1, BONE_SHADE)
	_px(image, 4, 16, BONE_SHADE)
	_px(image, 5, 16, BONE_SHADE)
	_px(image, 18, 16, BONE_SHADE)
	_px(image, 19, 16, BONE_SHADE)
	return image


## The Annual Championship cup, 32 x 32.
func _trophy() -> Image:
	var image: Image = _new(32, 32)
	# Handles.
	for side: int in [-1, 1]:
		var hx: int = 16 + side * 10
		_rect(image, mini(hx, hx - side * 3), 7, 4, 2, GOLD_DARK)
		_rect(image, hx - (0 if side > 0 else 1), 7, 2, 8, GOLD_DARK)
		_rect(image, mini(hx, hx - side * 4), 13, 5, 2, GOLD_DARK)
	# Cup.
	_rect(image, 9, 5, 14, 9, GOLD)
	_ellipse(image, 15.5, 13.0, 7.0, 6.5, GOLD)
	_rect(image, 8, 4, 16, 2, GOLD_LIGHT)
	_rect(image, 11, 7, 2, 8, GOLD_LIGHT)
	_rect(image, 19, 7, 2, 9, GOLD_DARK)
	# Stem and base.
	_rect(image, 14, 19, 4, 4, GOLD_DARK)
	_rect(image, 11, 23, 10, 2, GOLD)
	_rect(image, 9, 25, 14, 3, GOLD_DARK)
	_rect(image, 9, 25, 14, 1, GOLD)
	return image
