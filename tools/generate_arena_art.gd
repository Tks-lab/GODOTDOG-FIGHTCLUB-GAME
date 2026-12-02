extends SceneTree
## Art pipeline: draws the underground arena and the sewer-wall backdrop as pixel art.
## Everything is original and procedural, so it stays in one palette with the UI.
##
## Run:  godot --headless --path . -s tools/generate_arena_art.gd
## Then: godot --headless --path . --import
##
## Output (assets/tiles/backgrounds/arena/, all 640 x 360 unless noted):
##   arena_wall.png    back wall, tunnels, the bookie's box, banners, pipes, lamps and their light
##   arena_tier.png    the step and rail between the two rows of crowd (transparent)
##   arena_pit.png        the crowd barrier, the round pit (ground, mat, far half of the padded wall),
##                        the two runways and the far gate posts
##   arena_pit_front.png  the near half of the wall and the near gate posts (transparent), drawn over the fighters
##   crowd_far.png     640 x 80 strip of spectators, darker
##   crowd_near.png    640 x 80 strip of spectators, closer
##   sewer_wall.png    plain wall backdrop for menus and the kennel
##   club_wall.png     the same wall with lamps, posters and crates, for the menu and intro
##   kennel_yard.png   the kennel yard: vet corner, pens, kitchen and gym along one wall
##   actor_shadow.png  44 x 8 shadow that goes under everyone who walks the yard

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

const PAD_DARK: Color = Color("3a3547")
const PAD_BLUE: Color = Color("3f6cb0")
const PAD_RED: Color = Color("b44753")

const WALL_BOTTOM: int = 200
const GROUND_TOP: int = 238
## The pit is a circle seen from the side, so it is drawn as an ellipse.
## The fighters stand on y = 290 (see scripts/arena.gd), in front of its centre.
const PIT_CENTER: Vector2i = Vector2i(320, 276)
const PIT_FLOOR: Vector2i = Vector2i(280, 44)
const PIT_OUTER: Vector2i = Vector2i(294, 50)
const PIT_WALL: int = 20
## Pads around the whole wall; the first and last PIT_CORNER_PADS of the half you can
## see are the blue and the red corner.
const PIT_PADS: int = 22
const PIT_CORNER_PADS: int = 8
## The wall is open further than this from the centre: the blue gate on the left and the
## red gate on the right, where the dogs walk in along the runways.
const PIT_GATE: int = 262
const GATE_POST_HEIGHT: int = 34
const LAMP_XS: Array[int] = [150, 320, 490]

## The kennel yard. The staff stand on y = 252 (see data/staff/*.tres) and the dogs
## walk the floor below that (see scripts/kennel.gd).
const YARD_FLOOR: int = 232
const YARD_LAMP_XS: Array[int] = [78, 234, 404, 566]
const FLOOR_FILL: Color = Color("353146")
const FLOOR_LIGHT: Color = Color("433d55")
const FLOOR_DARK: Color = Color("2a2636")
const STRAW: Color = Color("8a7a52")
const STRAW_DARK: Color = Color("6b5f45")
const SACK: Color = Color("b9b4a3")
const SACK_DARK: Color = Color("8c8778")

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_rng.seed = 2040
	_save(_draw_arena_wall(), "arena_wall")
	_save(_draw_arena_tier(), "arena_tier")
	_save(_draw_pit(), "arena_pit")
	_save(_draw_pit_front(), "arena_pit_front")
	_save(_draw_crowd(CROWD_FAR, CROWD_FAR_RIM, 15, 11), "crowd_far")
	_save(_draw_crowd(CROWD_NEAR, CROWD_NEAR_RIM, 20, 23), "crowd_near")
	_save(_draw_sewer_wall(), "sewer_wall")
	_save(_draw_club_wall(), "club_wall")
	_save(_draw_kennel_yard(), "kennel_yard")
	_save(_draw_actor_shadow(), "actor_shadow")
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
	_banner(image, 214, 58, PAD_BLUE)
	_banner(image, 426, 58, PAD_RED)
	_bookie_box(image)
	for x: int in LAMP_XS:
		_lamp(image, x, WALL_BOTTOM)
	_vignette(image, 0.55)
	return image


## The step the back row stands on: a concrete lip and a rail, between the two rows of crowd.
func _draw_arena_tier() -> Image:
	var image: Image = _new_image()
	_rect(image, 0, 182, SIZE.x, 12, TRIM)
	_rect(image, 0, 182, SIZE.x, 2, TRIM_LIGHT)
	_rect(image, 0, 192, SIZE.x, 2, VOID)
	_rect(image, 0, 172, SIZE.x, 2, STEEL_DARK)
	_rect(image, 0, 172, SIZE.x, 1, STEEL)
	for x: int in range(18, SIZE.x, 44):
		_rect(image, x, 173, 2, 10, STEEL_DARK)
	return image


## A cloth banner hanging from the pipe, with the club paw on it.
func _banner(image: Image, cx: int, top: int, color: Color) -> void:
	_rect(image, cx - 1, 29, 2, top - 29, STEEL_DARK)
	_rect(image, cx - 19, top - 1, 38, 4, VOID)
	_rect(image, cx - 18, top, 36, 2, STEEL)
	for y: int in range(top + 2, top + 64):
		# Swallow-tail at the bottom.
		var notch: int = maxi(0, y - (top + 52))
		for x: int in range(-16, 17):
			if absi(x) < notch:
				continue
			var shade: Color = color.darkened(0.35) if (x + 16) % 8 < 2 else color.darkened(0.15)
			_px(image, cx + x, y, shade)
		_px(image, cx - 16, y, color.darkened(0.55))
		_px(image, cx + 16, y, color.darkened(0.55))
	_rect(image, cx - 16, top + 6, 33, 2, GOLD_DARK)
	_small_paw(image, cx, top + 26, GOLD)


## Where the bookie and the announcer sit: a lit window over the crowd, with the bell.
func _bookie_box(image: Image) -> void:
	var left: int = 262
	var top: int = 64
	var width: int = 116
	var height: int = 60
	_rect(image, left - 4, top - 4, width + 8, height + 12, VOID)
	_rect(image, left - 3, top - 3, width + 6, height + 10, TRIM_LIGHT)
	_rect(image, left, top, width, height, Color("4a3f2a"))
	_rect(image, left, top, width, height / 2, Color("5e5034"))
	# Striped awning.
	for stripe: int in range(0, width + 6, 12):
		_rect(image, left - 3 + stripe, top - 10, 6, 8, GOLD_DARK)
		_rect(image, left + 3 + stripe, top - 10, 6, 8, APRON)
	_rect(image, left - 4, top - 11, width + 8, 1, VOID)
	_rect(image, left - 4, top - 2, width + 8, 2, VOID)
	# The bookie (hat), the announcer (microphone) and a dog with its paws on the sill.
	_ellipse(image, left + 26, top + 30, 9, 9, VOID)
	_rect(image, left + 13, top + 20, 27, 3, VOID)
	_rect(image, left + 18, top + 13, 17, 8, VOID)
	_rect(image, left + 14, top + 38, 25, 22, VOID)
	_ellipse(image, left + 60, top + 32, 8, 8, VOID)
	_rect(image, left + 50, top + 39, 21, 21, VOID)
	_rect(image, left + 72, top + 34, 2, 16, STEEL_DARK)
	_ellipse(image, left + 73, top + 32, 2, 3, STEEL)
	_ellipse(image, left + 94, top + 36, 8, 7, VOID)
	_rect(image, left + 87, top + 25, 4, 8, VOID)
	_rect(image, left + 98, top + 25, 4, 8, VOID)
	_rect(image, left + 86, top + 42, 17, 18, VOID)
	# Sill with the gold rail, and the bell hanging under it.
	_rect(image, left - 6, top + height, width + 12, 6, TRIM)
	_rect(image, left - 6, top + height, width + 12, 2, GOLD_DARK)
	_rect(image, left - 6, top + height, width + 12, 1, GOLD)
	_rect(image, left + width / 2 - 1, top + height + 6, 2, 5, STEEL_DARK)
	_ellipse(image, left + width / 2, top + height + 16, 7, 6, VOID)
	_ellipse(image, left + width / 2, top + height + 15, 6, 5, GOLD_DARK)
	_ellipse(image, left + width / 2 - 2, top + height + 13, 2, 2, GOLD)
	_rect(image, left + width / 2 - 8, top + height + 20, 17, 2, GOLD_DARK)
	_rect(image, left + width / 2 - 1, top + height + 22, 3, 2, STEEL)


## Half the height of an ellipse at `dx` from its centre, or -1 outside it.
func _arc(dx: int, radius: Vector2i) -> int:
	var t: float = float(dx) / float(radius.x)
	if absf(t) > 1.0:
		return -1
	return roundi(radius.y * sqrt(1.0 - t * t))


## Which pad of the wall is at `dx`, counted left to right along the half you can see.
func _pad_index(dx: int, radius: Vector2i) -> int:
	var turn: float = asin(clampf(float(dx) / float(radius.x), -1.0, 1.0)) / PI + 0.5
	return clampi(floori(turn * PIT_PADS), 0, PIT_PADS - 1)


## Blue corner on the left, red on the right, dark pads between; darker where the wall turns away.
func _pad_color(dx: int, radius: Vector2i) -> Color:
	var index: int = _pad_index(dx, radius)
	var color: Color = PAD_DARK
	if index < PIT_CORNER_PADS:
		color = PAD_BLUE
	elif index >= PIT_PADS - PIT_CORNER_PADS:
		color = PAD_RED
	return color.darkened(0.45 * pow(absf(float(dx) / float(radius.x)), 4.0))


## One half of the wall's upright face: the inside of the far half or the outside of the near half.
func _pit_face(image: Image, radius: Vector2i, near: bool) -> void:
	for dx: int in range(-PIT_GATE, PIT_GATE + 1):
		var half: int = _arc(dx, radius)
		var x: int = PIT_CENTER.x + dx
		var base: int = PIT_CENTER.y + (half if near else -half)
		var top: int = base - PIT_WALL
		var color: Color = _pad_color(dx, radius)
		if not near:
			color = color.darkened(0.18)
		var seam: bool = absi(dx) < radius.x - 6 and _pad_index(dx, radius) != _pad_index(dx + 1, radius)
		for y: int in range(top, base + 1):
			_px(image, x, y, color.darkened(0.4) if seam else color)
		_px(image, x, top, color.lightened(0.18))
		_px(image, x, top + 4, GOLD_DARK if near else GOLD_DARK.darkened(0.3))
		_px(image, x, base - 3, color.darkened(0.3))
		_px(image, x, base - 2, color.darkened(0.3))
		_px(image, x, base - 1, color.darkened(0.5))
		_px(image, x, base, VOID)


## The padded top of the wall: the far half or the near half of the band between the
## mat and the outer edge, lifted by the height of the wall.
func _pit_rim(image: Image, near: bool) -> void:
	for dx: int in range(-PIT_GATE, PIT_GATE + 1):
		var outer: int = _arc(dx, PIT_OUTER)
		var inner: int = maxi(_arc(dx, PIT_FLOOR), 0)
		var x: int = PIT_CENTER.x + dx
		var color: Color = _pad_color(dx, PIT_OUTER).lightened(0.22)
		var from: int = PIT_CENTER.y - PIT_WALL + (inner if near else -outer)
		var to: int = PIT_CENTER.y - PIT_WALL + (outer if near else -inner)
		for y: int in range(from, to + 1):
			_px(image, x, y, color)
		# Light on the edge that faces up and out, a seam on the other.
		_px(image, x, from, color.lightened(0.25) if not near else color.darkened(0.25))
		if to > from:
			_px(image, x, to, color.darkened(0.25) if not near else color.lightened(0.2))


func _in_pit_floor(x: int, y: int, shrink: float = 1.0) -> bool:
	var nx: float = float(x - PIT_CENTER.x) / (PIT_FLOOR.x * shrink)
	var ny: float = float(y - PIT_CENTER.y) / (PIT_FLOOR.y * shrink)
	return nx * nx + ny * ny <= 1.0


## The pit from behind the fighters: ground, the round mat and the far half of the wall.
func _draw_pit() -> Image:
	var image: Image = _new_image()
	# Ground around the pit, with the wall's shadow on it.
	_rect(image, 0, GROUND_TOP, SIZE.x, SIZE.y - GROUND_TOP, GROUND)
	for n: int in 140:
		_px(image, _rng.randi_range(0, SIZE.x - 1), _rng.randi_range(GROUND_TOP + 4, SIZE.y - 1), GROUND_LIGHT)
	_crowd_barrier(image)
	_ellipse(image, PIT_CENTER.x, PIT_CENTER.y + 4, PIT_OUTER.x + 6, PIT_OUTER.y + 4, VOID)
	# Corner kit: a water bucket by the blue side, a crate by the red side.
	_bucket(image, 12, 322)
	_crate(image, 612, 322, 16)
	# The mat: darker at the edge and under the far wall.
	for y: int in range(PIT_CENTER.y - PIT_FLOOR.y, PIT_CENTER.y + PIT_FLOOR.y + 1):
		for x: int in range(PIT_CENTER.x - PIT_FLOOR.x, PIT_CENTER.x + PIT_FLOOR.x + 1):
			if not _in_pit_floor(x, y):
				continue
			var color: Color = CANVAS
			if not _in_pit_floor(x, y, 0.96):
				color = CANVAS_DARK
			elif y - (PIT_CENTER.y - _arc(x - PIT_CENTER.x, PIT_FLOOR)) < 5:
				color = CANVAS_DARK
			_px(image, x, y, color)
	# Lamp pools.
	for lamp_x: int in LAMP_XS:
		for y: int in range(-14, 15):
			var half: int = roundi(74.0 * sqrt(1.0 - (y * y) / 210.0))
			for dx: int in range(-half, half + 1):
				var x: int = lamp_x + dx
				var pool_y: int = PIT_CENTER.y - 8 + y
				if _in_pit_floor(x, pool_y, 0.95) and ((x + pool_y) % 2 == 0 or absi(dx) < half - 16):
					_blend(image, x, pool_y, CANVAS_LIGHT, 0.5)
	# The painted circle the dogs fight in, the two start marks and the club paw.
	for step: int in 720:
		var angle: float = TAU * step / 720.0
		var ring_x: int = PIT_CENTER.x + roundi(cos(angle) * 150.0)
		var ring_y: int = PIT_CENTER.y - 2 + roundi(sin(angle) * 23.0)
		_px(image, ring_x, ring_y, GOLD_DARK)
		_px(image, ring_x + 1, ring_y, GOLD_DARK)
	_rect(image, 222, 296, 28, 2, PAD_BLUE.lightened(0.2))
	_rect(image, 390, 296, 28, 2, PAD_RED.lightened(0.2))
	_small_paw(image, PIT_CENTER.x, PIT_CENTER.y - 6, CANVAS_DARK)
	# The runways the dogs walk in on, then the far half of the wall and its gate posts.
	_runway(image, -1, PAD_BLUE)
	_runway(image, 1, PAD_RED)
	_pit_face(image, PIT_FLOOR, false)
	_pit_rim(image, false)
	for side: int in [-1, 1]:
		var post_x: int = PIT_CENTER.x + side * PIT_GATE
		_gate_post(image, post_x, PIT_CENTER.y - _arc(PIT_GATE, PIT_FLOOR), PAD_BLUE if side < 0 else PAD_RED)
	return image


## The near half of the wall. It stands in front of the fighters but below their paws.
func _draw_pit_front() -> Image:
	var image: Image = _new_image()
	_pit_face(image, PIT_OUTER, true)
	_pit_rim(image, true)
	var paw_y: int = PIT_CENTER.y + PIT_OUTER.y - 8
	_small_paw(image, PIT_CENTER.x, paw_y, GOLD)
	_small_paw(image, PIT_CENTER.x - 60, paw_y - 1, GOLD_DARK)
	_small_paw(image, PIT_CENTER.x + 60, paw_y - 1, GOLD_DARK)
	for side: int in [-1, 1]:
		var post_x: int = PIT_CENTER.x + side * PIT_GATE
		_gate_post(image, post_x, PIT_CENTER.y + _arc(PIT_GATE, PIT_OUTER), PAD_BLUE if side < 0 else PAD_RED)
	return image


## A strip of mat from a gate out to the edge of the screen.
func _runway(image: Image, side: int, color: Color) -> void:
	var inner: int = PIT_CENTER.x + side * (PIT_GATE - 4)
	var from: int = 0 if side < 0 else inner
	var width: int = inner if side < 0 else SIZE.x - inner
	var half: int = _arc(PIT_GATE, PIT_FLOOR)
	var top: int = PIT_CENTER.y - half
	_rect(image, from, top - 1, width, half * 2 + 3, VOID)
	_rect(image, from, top, width, half * 2 + 1, CANVAS_DARK)
	_rect(image, from, top, width, 2, CANVAS_DARK.darkened(0.25))
	for dash_x: int in range(from + 4, from + width - 6, 14):
		_rect(image, dash_x, PIT_CENTER.y + 14, 8, 2, color.lightened(0.15))


## A steel post where the wall stops, with a corner-coloured pad and a lamp on top.
func _gate_post(image: Image, x: int, base: int, color: Color) -> void:
	var top: int = base - GATE_POST_HEIGHT
	_rect(image, x - 5, top - 1, 10, GATE_POST_HEIGHT + 2, VOID)
	_rect(image, x - 4, top, 8, GATE_POST_HEIGHT, STEEL_DARK)
	_rect(image, x - 4, top, 2, GATE_POST_HEIGHT, STEEL)
	_rect(image, x - 4, top + 8, 8, 18, color)
	_rect(image, x - 4, top + 8, 2, 18, color.lightened(0.25))
	_rect(image, x - 4, top + 24, 8, 2, color.darkened(0.35))
	# The lamp.
	_rect(image, x - 4, top - 7, 8, 7, VOID)
	_rect(image, x - 3, top - 6, 6, 5, color.lightened(0.45))
	_rect(image, x - 2, top - 5, 3, 2, Color.WHITE)
	for glow_y: int in range(-12, 6):
		for glow_x: int in range(-9, 10):
			if glow_x * glow_x + glow_y * glow_y < 90 and (glow_x + glow_y) % 2 == 0:
				_blend(image, x + glow_x, top - 4 + glow_y, color.lightened(0.5), 0.14)


## The low wall that keeps the front row out of the pit, with sponsor boards on it.
func _crowd_barrier(image: Image) -> void:
	_rect(image, 0, 214, SIZE.x, GROUND_TOP - 214, TRIM)
	_rect(image, 0, 214, SIZE.x, 2, STEEL_DARK)
	_rect(image, 0, 214, SIZE.x, 1, STEEL)
	_rect(image, 0, GROUND_TOP - 2, SIZE.x, 2, VOID)
	var board: int = 0
	for x: int in range(8, SIZE.x - 40, 52):
		var color: Color = [GOLD_DARK, PAD_BLUE, PAD_RED][board % 3]
		_rect(image, x, 219, 40, 15, VOID)
		_rect(image, x + 1, 220, 38, 13, color.darkened(0.45))
		_rect(image, x + 1, 220, 38, 1, color.darkened(0.15))
		for mark: int in 3:
			_rect(image, x + 8 + mark * 9, 225, 5, 3, color.darkened(0.1))
		board += 1
	for x: int in range(0, SIZE.x, 52):
		_rect(image, x + 2, 208, 2, 8, STEEL_DARK)
	_rect(image, 0, 207, SIZE.x, 2, STEEL_DARK)
	_rect(image, 0, 207, SIZE.x, 1, STEEL)


func _bucket(image: Image, x: int, bottom: int) -> void:
	_rect(image, x - 1, bottom - 15, 16, 16, VOID)
	_rect(image, x, bottom - 14, 14, 14, STEEL_DARK)
	_rect(image, x, bottom - 14, 3, 14, STEEL)
	_rect(image, x, bottom - 14, 14, 2, STEEL)
	_rect(image, x + 2, bottom - 13, 10, 1, ROPE_BLUE)
	_rect(image, x + 11, bottom - 12, 3, 12, ROPE_SHADE)
	# A towel over the side.
	_rect(image, x + 8, bottom - 16, 6, 9, ROPE_WHITE)
	_rect(image, x + 8, bottom - 8, 6, 1, ROPE_RED)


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


## A fight poster pasted on the wall.
func _poster(image: Image, x: int, y: int, w: int, h: int, band: Color) -> void:
	_rect(image, x - 1, y - 1, w + 2, h + 2, VOID)
	_rect(image, x, y, w, h, Color("b9b4a3"))
	_rect(image, x, y, w, 9, band)
	_rect(image, x + 3, y + 3, w - 6, 3, Color("f6f5ef"))
	_small_paw(image, x + w / 2, y + h / 2, band)
	_rect(image, x + 4, y + h - 12, w - 8, 2, Color("6b6658"))
	_rect(image, x + 4, y + h - 8, w - 14, 2, Color("6b6658"))
	# A torn corner and a strip of tape.
	_rect(image, x + w - 4, y + h - 3, 4, 3, BRICK_DARK)
	_rect(image, x + w / 2 - 4, y - 3, 8, 4, Color("8f96a3"))


## A wooden crate sitting on the floor.
func _crate(image: Image, x: int, bottom: int, size: int) -> void:
	var top: int = bottom - size
	_rect(image, x - 1, top - 1, size + 2, size + 2, VOID)
	_rect(image, x, top, size, size, PIPE)
	_rect(image, x, top, size, 3, PIPE_LIGHT)
	_rect(image, x, bottom - 3, size, 3, PIPE_DARK)
	_rect(image, x, top, 3, size, PIPE_LIGHT)
	_rect(image, x + size - 3, top, 3, size, PIPE_DARK)
	for n: int in range(4, size - 4):
		_px(image, x + n, top + n, PIPE_DARK)
		_px(image, x + n + 1, top + n, PIPE_DARK)


func _draw_club_wall() -> Image:
	var image: Image = _new_image()
	_bricks(image, 0, 304)
	_rect(image, 0, 290, SIZE.x, 14, TRIM)
	_rect(image, 0, 290, SIZE.x, 1, TRIM_LIGHT)
	_rect(image, 0, 304, SIZE.x, 56, GROUND)
	for n: int in 120:
		_px(image, _rng.randi_range(0, SIZE.x - 1), _rng.randi_range(306, SIZE.y - 1), GROUND_LIGHT)
	_pipe(image, 14, 11)
	_poster(image, 34, 118, 44, 58, ROPE_RED)
	_poster(image, 86, 132, 36, 48, ROPE_BLUE)
	_poster(image, 560, 122, 44, 58, GOLD_DARK)
	_poster(image, 512, 138, 36, 46, ROPE_RED)
	_crate(image, 6, 304, 34)
	_crate(image, 12, 270, 24)
	_crate(image, 598, 304, 36)
	for x: int in LAMP_XS:
		_lamp(image, x, 304)
	# Pools of light on the floor under each lamp.
	for x: int in LAMP_XS:
		for dy: int in 10:
			for dx: int in range(-80 + dy * 4, 81 - dy * 4):
				_blend(image, x + dx, 305 + dy, LAMP_GLOW, 0.07)
	_vignette(image, 0.6)
	return image


# --- The kennel yard ---


func _draw_kennel_yard() -> Image:
	var image: Image = _new_image()
	_bricks(image, 0, YARD_FLOOR)
	_pipe(image, 30, 11)
	_rect(image, 0, YARD_FLOOR - 10, SIZE.x, 10, TRIM)
	_rect(image, 0, YARD_FLOOR - 10, SIZE.x, 1, TRIM_LIGHT)
	# Concrete floor: slabs that get deeper toward the front.
	_rect(image, 0, YARD_FLOOR, SIZE.x, SIZE.y - YARD_FLOOR, FLOOR_FILL)
	var top: int = YARD_FLOOR + 3
	var depth: int = 13
	var row: int = 0
	while top < SIZE.y:
		for x: int in range(-70 + (row % 2) * 52, SIZE.x, 104):
			_rect(image, x, top, 1, depth, FLOOR_DARK)
		_rect(image, 0, top + depth, SIZE.x, 1, FLOOR_DARK)
		top += depth + 1
		depth += 7
		row += 1
	for n: int in 160:
		_px(image, _rng.randi_range(0, SIZE.x - 1), _rng.randi_range(YARD_FLOOR + 4, SIZE.y - 1), FLOOR_LIGHT)
	_rect(image, 0, YARD_FLOOR, SIZE.x, 3, FLOOR_DARK)
	_vet_corner(image)
	_pen(image, 198)
	_pen(image, 272)
	_kitchen(image)
	_gym(image)
	for x: int in YARD_LAMP_XS:
		_lamp(image, x, YARD_FLOOR)
	# Pools of light on the floor under each lamp.
	for x: int in YARD_LAMP_XS:
		for dy: int in 14:
			for dx: int in range(-92 + dy * 4, 93 - dy * 4):
				_blend(image, x + dx, YARD_FLOOR + 4 + dy, LAMP_GLOW, 0.06)
	_vignette(image, 0.45)
	return image


func _draw_actor_shadow() -> Image:
	var image: Image = _new_image(Vector2i(44, 8))
	_ellipse(image, 22, 4, 21, 3, Color(VOID, 0.5))
	return image


## A red cross, `arm` pixels thick, centred on (cx, cy).
func _cross(image: Image, cx: int, cy: int, arm: int, reach: int) -> void:
	_rect(image, cx - arm / 2, cy - reach, arm, reach * 2, ROPE_RED)
	_rect(image, cx - reach, cy - arm / 2, reach * 2, arm, ROPE_RED)


## Where Doc works: medicine cabinet, a shelf of bottles, the steel table and a bed.
func _vet_corner(image: Image) -> void:
	# Cabinet.
	_rect(image, 17, 107, 50, 44, VOID)
	_rect(image, 18, 108, 48, 42, ROPE_WHITE)
	_rect(image, 18, 108, 48, 2, Color.WHITE)
	_rect(image, 18, 146, 48, 4, SACK_DARK)
	_rect(image, 62, 110, 4, 36, SACK)
	_rect(image, 58, 126, 2, 6, STEEL_DARK)
	_cross(image, 40, 128, 6, 10)
	# Shelf of bottles.
	_rect(image, 76, 147, 50, 3, PIPE)
	_rect(image, 76, 147, 50, 1, PIPE_LIGHT)
	_rect(image, 76, 150, 50, 1, MORTAR)
	for bottle: Array in [[80, 13, MOSS_LIGHT], [89, 9, ROPE_BLUE], [99, 15, ROPE_RED], [108, 8, ROPE_WHITE], [116, 11, GOLD_DARK]]:
		var x: int = bottle[0]
		var height: int = bottle[1]
		var color: Color = bottle[2]
		_rect(image, x - 1, 146 - height, 8, height + 1, VOID)
		_rect(image, x, 147 - height, 6, height, color)
		_rect(image, x, 147 - height, 2, height, color.lightened(0.3))
		_rect(image, x + 1, 144 - height, 4, 3, STEEL)
	# A chart on the wall.
	_rect(image, 87, 85, 30, 40, VOID)
	_rect(image, 88, 86, 28, 38, SACK)
	_small_paw(image, 102, 98, ROPE_RED)
	for line: int in 4:
		_rect(image, 92, 108 + line * 4, 20 - line * 3, 2, SACK_DARK)
	# The table, with a first-aid box underneath.
	_rect(image, 99, 211, 52, 6, VOID)
	_rect(image, 100, 212, 50, 4, STEEL)
	_rect(image, 100, 212, 50, 1, Color.WHITE)
	_rect(image, 104, 209, 42, 3, PAD_BLUE)
	_rect(image, 104, 209, 42, 1, PAD_BLUE.lightened(0.3))
	for leg_x: int in [102, 145]:
		_rect(image, leg_x, 216, 3, 30, STEEL_DARK)
		_rect(image, leg_x, 216, 1, 30, STEEL)
		_rect(image, leg_x - 1, 245, 5, 2, VOID)
	_rect(image, 105, 236, 40, 2, STEEL_DARK)
	_rect(image, 115, 225, 18, 11, VOID)
	_rect(image, 116, 226, 16, 10, ROPE_WHITE)
	_cross(image, 124, 231, 2, 3)
	# A bed for whoever is feeling sorry for himself.
	_ellipse(image, 34, 246, 26, 7, VOID)
	_ellipse(image, 34, 245, 25, 6, APRON)
	_ellipse(image, 34, 244, 20, 4, APRON_LIGHT)
	_ellipse(image, 34, 244, 15, 2, Color("b5505c"))


## A kennel door: a dark arch with straw on the floor, a gold plate above and a bowl outside.
func _pen(image: Image, cx: int) -> void:
	var half_width: int = 30
	var top: int = 142
	for y: int in range(top, YARD_FLOOR):
		for x: int in range(-half_width - 5, half_width + 6):
			var inside: bool = absi(x) <= half_width
			var frame: bool = absi(x) <= half_width + 5
			if y < top + half_width:
				var dy: float = float(top + half_width - y)
				var dist: float = sqrt(float(x * x) + dy * dy)
				inside = dist <= half_width
				frame = dist <= half_width + 5
			if inside:
				_px(image, cx + x, y, VOID)
			elif frame:
				_px(image, cx + x, y, PIPE if (x + y * 3) % 11 != 0 else PIPE_DARK)
	# Planks of the back wall catch a little light, then straw on the floor.
	for x: int in range(-half_width + 6, half_width, 10):
		for y: int in range(top + 8, YARD_FLOOR - 10):
			if image.get_pixel(cx + x, y).is_equal_approx(VOID):
				_px(image, cx + x, y, BRICK_DARK)
	for y: int in range(YARD_FLOOR - 9, YARD_FLOOR):
		for x: int in range(-half_width, half_width + 1):
			var roll: float = _rng.randf()
			_px(image, cx + x, y, STRAW if roll < 0.3 else (STRAW_DARK if roll < 0.8 else PIPE_DARK))
	for n: int in 9:
		var straw_x: int = cx + _rng.randi_range(-half_width - 2, half_width + 2)
		_rect(image, straw_x, YARD_FLOOR + _rng.randi_range(0, 3), _rng.randi_range(2, 5), 1, STRAW_DARK)
	# Name plate.
	_rect(image, cx - 13, top - 15, 26, 10, VOID)
	_rect(image, cx - 12, top - 14, 24, 8, GOLD_DARK)
	_rect(image, cx - 12, top - 14, 24, 1, GOLD)
	_rect(image, cx - 8, top - 11, 16, 2, Color("7a5a1c"))
	_px(image, cx - 10, top - 12, GOLD)
	_px(image, cx + 9, top - 12, GOLD)
	# Bowl.
	var bowl_x: int = cx + half_width - 6
	_rect(image, bowl_x - 1, YARD_FLOOR + 5, 15, 6, VOID)
	_rect(image, bowl_x, YARD_FLOOR + 6, 13, 4, STEEL_DARK)
	_rect(image, bowl_x, YARD_FLOOR + 6, 13, 1, STEEL)
	_rect(image, bowl_x + 2, YARD_FLOOR + 5, 9, 1, PIPE_LIGHT)


## Where Big Stew works: a counter with the pot on, shelves of food, pans on a rail.
func _kitchen(image: Image) -> void:
	# Rail with a pan, a ladle and a string of sausages.
	_rect(image, 322, 112, 60, 2, STEEL_DARK)
	_rect(image, 322, 112, 60, 1, STEEL)
	_rect(image, 334, 114, 1, 8, STEEL_DARK)
	_ellipse(image, 334, 130, 8, 8, VOID)
	_ellipse(image, 334, 130, 7, 7, STEEL_DARK)
	_ellipse(image, 333, 129, 4, 4, STEEL_DARK.lightened(0.2))
	_rect(image, 350, 114, 1, 16, STEEL)
	_ellipse(image, 350, 133, 3, 3, STEEL)
	for link: int in 4:
		_rect(image, 362 + link * 5, 114, 1, 3, SACK_DARK)
		_ellipse(image, 362 + link * 5, 121, 2, 4, VOID)
		_ellipse(image, 362 + link * 5, 121, 1, 3, Color("b5505c"))
	# Shelf: a sack, tins and a jar.
	_rect(image, 392, 150, 74, 3, PIPE)
	_rect(image, 392, 150, 74, 1, PIPE_LIGHT)
	_rect(image, 392, 153, 74, 1, MORTAR)
	_rect(image, 395, 129, 20, 21, VOID)
	_rect(image, 396, 130, 18, 20, SACK)
	_rect(image, 396, 130, 18, 3, SACK_DARK)
	_rect(image, 400, 138, 10, 6, ROPE_RED)
	for tin: Array in [[420, ROPE_RED], [430, GOLD_DARK], [440, ROPE_BLUE]]:
		var tin_x: int = tin[0]
		var tin_color: Color = tin[1]
		_rect(image, tin_x - 1, 137, 9, 13, VOID)
		_rect(image, tin_x, 138, 7, 12, tin_color)
		_rect(image, tin_x, 141, 7, 4, ROPE_WHITE)
		_rect(image, tin_x, 138, 7, 1, STEEL)
	_rect(image, 451, 133, 12, 17, VOID)
	_rect(image, 452, 134, 10, 16, MOSS_LIGHT)
	_rect(image, 452, 134, 3, 16, MOSS_LIGHT.lightened(0.3))
	_rect(image, 452, 132, 10, 3, STEEL)
	# Counter.
	_rect(image, 395, 211, 70, 36, VOID)
	_rect(image, 396, 216, 68, 30, PIPE)
	_rect(image, 396, 212, 68, 4, PIPE_LIGHT)
	_rect(image, 396, 212, 68, 1, Color("9a7a58"))
	_rect(image, 396, 242, 68, 4, PIPE_DARK)
	for door_x: int in [400, 432]:
		_rect(image, door_x, 220, 28, 20, PIPE_DARK)
		_rect(image, door_x + 1, 221, 26, 18, PIPE)
		_rect(image, door_x + 12, 228, 4, 2, GOLD_DARK)
	# The pot, steaming, and a stack of bowls.
	_rect(image, 403, 195, 26, 17, VOID)
	_rect(image, 404, 198, 24, 14, STEEL_DARK)
	_rect(image, 404, 198, 4, 14, STEEL)
	_rect(image, 402, 196, 28, 3, STEEL)
	_rect(image, 413, 193, 6, 3, STEEL_DARK)
	for puff: Vector2i in [Vector2i(410, 186), Vector2i(416, 180), Vector2i(421, 187), Vector2i(413, 174), Vector2i(419, 170)]:
		_blend(image, puff.x, puff.y, ROPE_WHITE, 0.5)
		_blend(image, puff.x + 1, puff.y, ROPE_WHITE, 0.5)
		_blend(image, puff.x, puff.y - 1, ROPE_WHITE, 0.3)
		_blend(image, puff.x + 1, puff.y + 1, ROPE_WHITE, 0.3)
	for bowl: int in 3:
		_rect(image, 439, 207 - bowl * 4, 18, 5, VOID)
		_rect(image, 440, 208 - bowl * 4, 16, 3, ROPE_BLUE if bowl % 2 == 0 else ROPE_WHITE)
	_rect(image, 440, 200, 16, 1, ROPE_WHITE)


## Where Coach Rocco works: a blue mat, the heavy bag, a rack of weights and a clock.
func _gym(image: Image) -> void:
	# Mat on the floor.
	_rect(image, 486, YARD_FLOOR + 4, 154, 16, VOID)
	_rect(image, 487, YARD_FLOOR + 5, 153, 14, PAD_BLUE.darkened(0.45))
	_rect(image, 487, YARD_FLOOR + 5, 153, 1, PAD_BLUE.darkened(0.15))
	for seam_x: int in range(525, SIZE.x, 38):
		_rect(image, seam_x, YARD_FLOOR + 6, 1, 13, PAD_BLUE.darkened(0.6))
	# Fight poster and the round clock.
	_poster(image, 500, 104, 38, 50, ROPE_BLUE)
	_ellipse(image, 566, 118, 12, 12, VOID)
	_ellipse(image, 566, 118, 11, 11, STEEL)
	_ellipse(image, 566, 118, 9, 9, ROPE_WHITE)
	_rect(image, 566, 111, 1, 8, VOID)
	_rect(image, 566, 118, 6, 1, ROPE_RED)
	# Heavy bag on a chain from the pipe.
	for link_y: int in range(43, 138, 3):
		_rect(image, 613, link_y, 2, 2, STEEL_DARK)
	_rect(image, 602, 137, 24, 72, VOID)
	_rect(image, 603, 138, 22, 70, APRON)
	_rect(image, 603, 138, 5, 70, APRON_LIGHT)
	_rect(image, 620, 138, 5, 70, APRON_DARK)
	_rect(image, 603, 138, 22, 5, APRON_DARK)
	_rect(image, 603, 200, 22, 8, APRON_DARK)
	_rect(image, 603, 170, 22, 2, GOLD_DARK)
	_small_paw(image, 614, 182, GOLD_DARK)
	# Weights: a low rack with three dumbbells, and a kettlebell on the floor.
	_rect(image, 497, 224, 50, 4, VOID)
	_rect(image, 498, 225, 48, 2, STEEL_DARK)
	for leg_x: int in [500, 542]:
		_rect(image, leg_x, 227, 2, 19, STEEL_DARK)
		_rect(image, leg_x - 1, 245, 4, 2, VOID)
	for bell: int in 3:
		var bell_x: int = 501 + bell * 15
		_rect(image, bell_x, 215, 13, 10, VOID)
		_rect(image, bell_x + 1, 216, 3, 8, STEEL_DARK.darkened(0.2))
		_rect(image, bell_x + 9, 216, 3, 8, STEEL_DARK.darkened(0.2))
		_rect(image, bell_x + 4, 219, 5, 2, STEEL)
		_px(image, bell_x + 1, 216, STEEL)
		_px(image, bell_x + 9, 216, STEEL)
	_ellipse(image, 478, 241, 6, 5, VOID)
	_ellipse(image, 478, 241, 5, 4, STEEL_DARK.darkened(0.2))
	_rect(image, 475, 232, 7, 5, VOID)
	_rect(image, 476, 233, 5, 2, STEEL_DARK)
	_px(image, 476, 239, STEEL)
