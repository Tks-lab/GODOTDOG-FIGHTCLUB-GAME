extends SceneTree
## Art pipeline: draws the underground arena and the sewer-wall backdrop as pixel art.
## Everything is original and procedural, so it stays in one palette with the UI.
##
## Run:  godot --headless --path . -s tools/generate_arena_art.gd
## Then: godot --headless --path . --import
##
## Output (assets/tiles/backgrounds/arena/, all 640 x 360 unless noted):
##   arena_wall.png    back wall, tunnels, pipes, lamps and their light
##   arena_ring.png    ring platform, posts, back ropes, ground (transparent above)
##   arena_ropes.png   front ropes (transparent), drawn faintly over the fighters
##   arena_posts.png   front corner posts (transparent), drawn over the fighters
##   crowd_far.png     640 x 80 strip of spectators, darker
##   crowd_near.png    640 x 80 strip of spectators, closer
##   sewer_wall.png    plain wall backdrop for menus and the kennel

const OUT_DIR: String = "res://assets/tiles/backgrounds/arena"
const SIZE: Vector2i = Vector2i(640, 360)

const BRICK: Color = Color("2a2733")
const BRICK_LIGHT: Color = Color("332f3f")
const BRICK_DARK: Color = Color("221f2a")
const MORTAR: Color = Color("191720")
const TRIM: Color = Color("1f1c27")
const TRIM_LIGHT: Color = Color("3a3547")
const MOSS: Color = Color("3d5a45")
const MOSS_LIGHT: Color = Color("55785a")
const VOID: Color = Color("0d0c12")
const BAR: Color = Color("2c2936")
const SLIME: Color = Color("3f7d4d")
const PIPE: Color = Color("5b4636")
const PIPE_LIGHT: Color = Color("7d5f45")
const PIPE_DARK: Color = Color("382a22")
const STEEL: Color = Color("8f96a3")
const STEEL_DARK: Color = Color("565c68")
const GOLD: Color = Color("fac84b")
const GOLD_DARK: Color = Color("b98a2c")
const LAMP_GLOW: Color = Color("ffe9a6")
const CANVAS: Color = Color("5c6479")
const CANVAS_LIGHT: Color = Color("6f7891")
const CANVAS_DARK: Color = Color("495066")
const APRON: Color = Color("7c2b37")
const APRON_DARK: Color = Color("571d28")
const APRON_LIGHT: Color = Color("9a3a47")
const GROUND: Color = Color("17151d")
const GROUND_LIGHT: Color = Color("211e29")
const ROPE_RED: Color = Color("d95763")
const ROPE_WHITE: Color = Color("e9e6dc")
const ROPE_BLUE: Color = Color("4f86d6")
const ROPE_SHADE: Color = Color("15131b")
const CROWD_FAR: Color = Color("1b1823")
const CROWD_FAR_RIM: Color = Color("39344a")
const CROWD_NEAR: Color = Color("262232")
const CROWD_NEAR_RIM: Color = Color("4d4663")

const WALL_BOTTOM: int = 200
const RING_LEFT: int = 36
const RING_RIGHT: int = 604
const CANVAS_TOP: int = 232
const CANVAS_BOTTOM: int = 304
const APRON_BOTTOM: int = 338
const LAMP_XS: Array[int] = [150, 320, 490]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_rng.seed = 2040
	_save(_draw_arena_wall(), "arena_wall")
	_save(_draw_ring(), "arena_ring")
	_save(_draw_front_ropes(), "arena_ropes")
	_save(_draw_front_posts(), "arena_posts")
	_save(_draw_crowd(CROWD_FAR, CROWD_FAR_RIM, 15, 11), "crowd_far")
	_save(_draw_crowd(CROWD_NEAR, CROWD_NEAR_RIM, 20, 23), "crowd_near")
	_save(_draw_sewer_wall(), "sewer_wall")
	quit()


func _save(image: Image, file_name: String) -> void:
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, file_name]))
	print("wrote ", file_name)


func _new_image(size: Vector2i = SIZE) -> Image:
	return Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)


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


func _ellipse(image: Image, cx: int, cy: int, rx: int, ry: int, color: Color) -> void:
	for y: int in range(-ry, ry + 1):
		for x: int in range(-rx, rx + 1):
			var nx: float = float(x) / (rx + 0.5)
			var ny: float = float(y) / (ry + 0.5)
			if nx * nx + ny * ny <= 1.0:
				_px(image, cx + x, cy + y, color)


## Running-bond bricks, 16 x 8, with a few lighter, darker and mossy ones.
func _bricks(image: Image, top: int, bottom: int) -> void:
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
			if roll > 0.3 and roll < 0.34:
				# Chipped corner.
				_px(image, x, y, MORTAR)
				_px(image, x + 1, y, MORTAR)
			if _rng.randf() < 0.05:
				_rect(image, x + _rng.randi_range(0, 8), y + 5, _rng.randi_range(3, 7), 2, MOSS)
		row += 1


func _pipe(image: Image, y: int, thickness: int) -> void:
	_rect(image, 0, y, image.get_width(), thickness, PIPE)
	_rect(image, 0, y, image.get_width(), 2, PIPE_LIGHT)
	_rect(image, 0, y + thickness - 3, image.get_width(), 3, PIPE_DARK)
	_rect(image, 0, y + thickness, image.get_width(), 2, MORTAR)
	for x: int in range(40, image.get_width(), 112):
		_rect(image, x, y - 2, 8, thickness + 4, STEEL_DARK)
		_rect(image, x, y - 2, 8, 2, STEEL)
		_px(image, x + 2, y + 3, STEEL)
		_px(image, x + 5, y + thickness - 4, STEEL)
		# Rust streak and drip under each joint.
		var drip: int = _rng.randi_range(10, 34)
		for d: int in drip:
			_blend(image, x + 4, y + thickness + 2 + d, PIPE_DARK, 0.5 - 0.4 * d / float(drip))


## A dark tunnel mouth with iron bars and a glow of slime at the bottom.
func _tunnel(image: Image, cx: int, half_width: int, top: int, bottom: int) -> void:
	var radius: int = half_width
	for y: int in range(top, bottom):
		for x: int in range(-half_width - 5, half_width + 6):
			var inside: bool = absi(x) <= half_width
			var ring: bool = absi(x) <= half_width + 5
			if y < top + radius:
				var dy: float = float(top + radius - y)
				var dist: float = sqrt(float(x * x) + dy * dy)
				inside = dist <= radius
				ring = dist <= radius + 5
			if inside:
				_px(image, cx + x, y, VOID)
			elif ring:
				_px(image, cx + x, y, TRIM_LIGHT if (x + y) % 9 != 0 else MORTAR)
	for x: int in range(-half_width + 8, half_width, 12):
		for y: int in range(top, bottom):
			if image.get_pixel(cx + x, y).is_equal_approx(VOID):
				_px(image, cx + x, y, BAR)
				_px(image, cx + x + 1, y, BAR.darkened(0.3))
	for y: int in range(bottom - 18, bottom):
		var strength: float = 0.5 * (y - (bottom - 18)) / 18.0
		for x: int in range(-half_width, half_width + 1):
			if image.get_pixel(cx + x, y).is_equal_approx(VOID):
				_blend(image, cx + x, y, SLIME, strength)


## Faded club emblem painted on the wall.
func _paw_emblem(image: Image, cx: int, cy: int) -> void:
	var stamp: Image = _new_image(Vector2i(80, 80))
	_ellipse(stamp, 40, 50, 18, 14, Color.WHITE)
	for toe: Vector2i in [Vector2i(17, 30), Vector2i(31, 19), Vector2i(49, 19), Vector2i(63, 30)]:
		_ellipse(stamp, toe.x, toe.y, 6, 8, Color.WHITE)
	for y: int in 80:
		for x: int in 80:
			if stamp.get_pixel(x, y).a > 0.0 and not image.get_pixel(cx - 40 + x, cy - 40 + y).is_equal_approx(MORTAR):
				_blend(image, cx - 40 + x, cy - 40 + y, GOLD_DARK, 0.32 if (x * 7 + y * 13) % 11 != 0 else 0.1)


## Hanging lamp plus a stepped cone of warm light down to `reach`.
func _lamp(image: Image, x: int, reach: int) -> void:
	for y: int in range(52, reach):
		var t: float = float(y - 52) / float(reach - 52)
		var half: int = roundi(lerpf(10.0, 96.0, t))
		for dx: int in range(-half, half + 1):
			var edge: float = absf(dx) / float(half)
			var amount: float = 0.0
			if edge < 0.45:
				amount = 0.16
			elif edge < 0.75:
				amount = 0.1
			else:
				amount = 0.05 if (x + dx + y) % 2 == 0 else 0.0
			_blend(image, x + dx, y, LAMP_GLOW, amount * (1.0 - 0.45 * t))
	_rect(image, x, 0, 1, 42, MORTAR)
	_rect(image, x - 7, 42, 15, 3, STEEL_DARK)
	_rect(image, x - 10, 45, 21, 5, STEEL_DARK.darkened(0.25))
	_rect(image, x - 10, 45, 21, 1, STEEL)
	_rect(image, x - 6, 50, 13, 2, LAMP_GLOW)
	_rect(image, x - 3, 52, 7, 1, GOLD)


func _vignette(image: Image, strength: float) -> void:
	var w: int = image.get_width()
	var h: int = image.get_height()
	for y: int in h:
		for x: int in w:
			var nx: float = absf(x - w * 0.5) / (w * 0.5)
			var ny: float = absf(y - h * 0.5) / (h * 0.5)
			var d: float = maxf(nx * nx, ny * ny)
			# Three flat steps keep it looking like pixel art.
			var steps: float = floorf(d * 4.0) / 4.0
			if steps > 0.0:
				_blend(image, x, y, VOID, steps * strength)


# --- Images ---


func _draw_arena_wall() -> Image:
	var image: Image = _new_image()
	_bricks(image, 0, WALL_BOTTOM)
	_rect(image, 0, WALL_BOTTOM - 14, SIZE.x, 14, TRIM)
	_rect(image, 0, WALL_BOTTOM - 14, SIZE.x, 1, TRIM_LIGHT)
	_rect(image, 0, WALL_BOTTOM, SIZE.x, SIZE.y - WALL_BOTTOM, GROUND)
	_tunnel(image, 96, 52, 66, WALL_BOTTOM - 14)
	_tunnel(image, 544, 52, 66, WALL_BOTTOM - 14)
	_pipe(image, 18, 11)
	_paw_emblem(image, 320, 108)
	for x: int in LAMP_XS:
		_lamp(image, x, WALL_BOTTOM)
	_vignette(image, 0.55)
	return image


func _draw_ring() -> Image:
	var image: Image = _new_image()
	# Ground in front of and beside the ring.
	_rect(image, 0, CANVAS_TOP + 6, SIZE.x, SIZE.y - CANVAS_TOP - 6, GROUND)
	for n: int in 90:
		_px(image, _rng.randi_range(0, SIZE.x - 1), _rng.randi_range(APRON_BOTTOM, SIZE.y - 1), GROUND_LIGHT)
	# Canvas: lighter at the back, with a centre line and lamp pools.
	_rect(image, RING_LEFT, CANVAS_TOP, RING_RIGHT - RING_LEFT, CANVAS_BOTTOM - CANVAS_TOP, CANVAS)
	_rect(image, RING_LEFT, CANVAS_TOP, RING_RIGHT - RING_LEFT, 3, CANVAS_LIGHT)
	_rect(image, RING_LEFT, CANVAS_BOTTOM - 6, RING_RIGHT - RING_LEFT, 6, CANVAS_DARK)
	for x: int in LAMP_XS:
		for y: int in range(CANVAS_TOP + 3, CANVAS_BOTTOM - 6):
			var half: int = 78 - absi(y - (CANVAS_TOP + 34)) * 2
			for dx: int in range(-half, half + 1):
				if (x + dx + y) % 2 == 0 or absi(dx) < half - 14:
					_blend(image, x + dx, y, CANVAS_LIGHT, 0.5)
	_rect(image, 318, CANVAS_TOP + 3, 4, CANVAS_BOTTOM - CANVAS_TOP - 9, CANVAS_DARK)
	# Apron: the cloth skirt on the front of the platform.
	_rect(image, RING_LEFT - 4, CANVAS_BOTTOM, RING_RIGHT - RING_LEFT + 8, APRON_BOTTOM - CANVAS_BOTTOM, APRON)
	_rect(image, RING_LEFT - 4, CANVAS_BOTTOM, RING_RIGHT - RING_LEFT + 8, 2, APRON_LIGHT)
	_rect(image, RING_LEFT - 4, CANVAS_BOTTOM + 6, RING_RIGHT - RING_LEFT + 8, 2, GOLD)
	_rect(image, RING_LEFT - 4, APRON_BOTTOM - 8, RING_RIGHT - RING_LEFT + 8, 2, GOLD_DARK)
	_rect(image, RING_LEFT - 4, APRON_BOTTOM - 4, RING_RIGHT - RING_LEFT + 8, 4, APRON_DARK)
	for x: int in range(RING_LEFT + 20, RING_RIGHT, 44):
		_rect(image, x, CANVAS_BOTTOM + 8, 1, APRON_BOTTOM - CANVAS_BOTTOM - 16, APRON_DARK)
	_small_paw(image, 320, CANVAS_BOTTOM + 19, GOLD)
	_small_paw(image, 150, CANVAS_BOTTOM + 19, GOLD_DARK)
	_small_paw(image, 490, CANVAS_BOTTOM + 19, GOLD_DARK)
	_rect(image, RING_LEFT - 4, APRON_BOTTOM, RING_RIGHT - RING_LEFT + 8, 3, VOID)
	# Back ropes and back posts.
	var rope_ys: Array[int] = [170, 188, 206]
	var rope_colors: Array[Color] = [ROPE_RED, ROPE_WHITE, ROPE_BLUE]
	for n: int in 3:
		_rect(image, RING_LEFT + 30, rope_ys[n], RING_RIGHT - RING_LEFT - 60, 2, rope_colors[n].darkened(0.35))
		_rect(image, RING_LEFT + 30, rope_ys[n] + 2, RING_RIGHT - RING_LEFT - 60, 1, ROPE_SHADE)
	_post(image, RING_LEFT + 26, 160, CANVAS_TOP + 2, 6, ROPE_BLUE.darkened(0.3))
	_post(image, RING_RIGHT - 32, 160, CANVAS_TOP + 2, 6, ROPE_RED.darkened(0.3))
	return image


func _draw_front_ropes() -> Image:
	var image: Image = _new_image()
	var rope_ys: Array[int] = [196, 226, 256]
	var rope_colors: Array[Color] = [ROPE_RED, ROPE_WHITE, ROPE_BLUE]
	for n: int in 3:
		_rect(image, RING_LEFT + 4, rope_ys[n], RING_RIGHT - RING_LEFT - 8, 2, rope_colors[n])
		_rect(image, RING_LEFT + 4, rope_ys[n] + 2, RING_RIGHT - RING_LEFT - 8, 1, ROPE_SHADE)
	return image


func _draw_front_posts() -> Image:
	var image: Image = _new_image()
	_post(image, RING_LEFT - 2, 182, CANVAS_BOTTOM + 2, 10, ROPE_BLUE)
	_post(image, RING_RIGHT - 8, 182, CANVAS_BOTTOM + 2, 10, ROPE_RED)
	return image


func _post(image: Image, x: int, top: int, bottom: int, width: int, pad: Color) -> void:
	_rect(image, x, top, width, bottom - top, STEEL_DARK)
	_rect(image, x, top, 2, bottom - top, STEEL)
	_rect(image, x + width - 1, top, 1, bottom - top, ROPE_SHADE)
	_rect(image, x - 2, top - 4, width + 4, 4, STEEL)
	_rect(image, x - 2, top, width + 4, 1, ROPE_SHADE)
	# Corner pad.
	_rect(image, x - 1, top + 8, width + 2, 44, pad)
	_rect(image, x - 1, top + 8, 2, 44, pad.lightened(0.25))
	_rect(image, x - 1, top + 50, width + 2, 2, pad.darkened(0.35))


func _small_paw(image: Image, cx: int, cy: int, color: Color) -> void:
	_ellipse(image, cx, cy + 3, 5, 4, color)
	for toe: Vector2i in [Vector2i(-7, -3), Vector2i(-3, -6), Vector2i(3, -6), Vector2i(7, -3)]:
		_ellipse(image, cx + toe.x, cy + toe.y, 1, 2, color)


## A strip of spectators: people and dogs, some with caps, some with a paw in the air.
func _draw_crowd(fill: Color, rim: Color, spacing: int, phase: int) -> Image:
	var image: Image = _new_image(Vector2i(SIZE.x, 80))
	var x: int = -6 + phase % spacing
	while x < SIZE.x + 12:
		var head_y: int = _rng.randi_range(18, 34)
		var head_rx: int = _rng.randi_range(5, 6)
		var head_ry: int = _rng.randi_range(5, 7)
		var shoulders: int = _rng.randi_range(10, 13)
		# Body.
		for y: int in range(head_y + head_ry - 1, 80):
			var widen: int = mini(shoulders, 4 + (y - head_y - head_ry) * 2)
			_rect(image, x - widen, y, widen * 2 + 1, 1, fill)
		_ellipse(image, x, head_y, head_rx, head_ry, fill)
		var kind: float = _rng.randf()
		if kind < 0.4:
			# Dog ears.
			for side: int in [-1, 1]:
				for k: int in 5:
					_rect(image, x + side * (head_rx - 1) - (1 if side > 0 else 0) - k / 2 * side, head_y - head_ry - 3 + k, 2 + k / 2, 1, fill)
		elif kind < 0.6:
			# Flat cap.
			_rect(image, x - head_rx - 1, head_y - head_ry, head_rx * 2 + 3, 3, fill)
			_rect(image, x - head_rx - 5, head_y - head_ry + 2, 6, 2, fill)
		if _rng.randf() < 0.22:
			# Raised arm.
			var side: int = -1 if _rng.randf() < 0.5 else 1
			var arm_x: int = x + side * (shoulders - 1)
			_rect(image, arm_x, head_y - 12, 4, 24, fill)
			_ellipse(image, arm_x + 1, head_y - 14, 3, 3, fill)
		# Lamp light catching the top edges.
		for dx: int in range(-shoulders - 6, shoulders + 7):
			for y: int in 80:
				var here: Color = image.get_pixel(clampi(x + dx, 0, SIZE.x - 1), y)
				if here.a > 0.0:
					if here.is_equal_approx(fill) and (x + dx) % 3 != 0:
						_px(image, x + dx, y, rim)
					break
		x += spacing + _rng.randi_range(-3, 4)
	return image


func _draw_sewer_wall() -> Image:
	var image: Image = _new_image()
	_bricks(image, 0, 304)
	_rect(image, 0, 290, SIZE.x, 14, TRIM)
	_rect(image, 0, 290, SIZE.x, 1, TRIM_LIGHT)
	_rect(image, 0, 304, SIZE.x, 56, GROUND)
	for n: int in 120:
		_px(image, _rng.randi_range(0, SIZE.x - 1), _rng.randi_range(306, SIZE.y - 1), GROUND_LIGHT)
	_pipe(image, 14, 11)
	_paw_emblem(image, 320, 150)
	_vignette(image, 0.7)
	return image
