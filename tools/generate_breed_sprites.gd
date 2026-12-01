extends SceneTree
## Art pipeline: builds one sprite sheet per breed from Benvictus' Pixel Dogs.
##
## The source pack is a single dog body in several colourways. This tool gives
## each breed its own coat, markings, muzzle, ears, leg length and build, then
## writes assets/sprites/dogs/breeds/<breed_id>.png (8 x 9 frames of 72 x 56).
##
## Run:  godot --headless --path . -s tools/generate_breed_sprites.gd [-- <preview.png>]
## Then: godot --headless --path . --import
##
## Source sheets (credit Benvictus, see CREDITS.md):
##   dogs_remastered_10.png  solid coat, used for shape and shading
##   dogs_remastered_12.png  patched coat, used as the markings mask

const SRC_SOLID: String = "res://assets/sprites/dogs/benvictus_pixel_dogs/dogs_remastered_10.png"
const SRC_PATCHED: String = "res://assets/sprites/dogs/benvictus_pixel_dogs/dogs_remastered_12.png"
const OUT_DIR: String = "res://assets/sprites/dogs/breeds"

const SRC_FRAME: Vector2i = Vector2i(64, 48)
const PAD: Vector2i = Vector2i(4, 6)
const OUT_FRAME: Vector2i = Vector2i(72, 56)
const COLS: int = 8
const ROWS: int = 9
## Sheet rows where the dog is on its feet, so legs can be lengthened or shortened.
const STANDING_ROWS: Array[int] = [0, 3, 4, 5, 6]

const C_OUTLINE: Color = Color("141013")
const C_EYE: Color = Color("e3e6ff")
const C_LIGHT: Color = Color("dbdbdb")
const C_BASE: Color = Color("b3b3b3")
const C_SHADOW: Color = Color("7c7c7c")
const PATCH_COLORS: Array[Color] = [Color("71413b"), Color("322b28"), Color("bb7547")]

enum Kind { NONE, OUTLINE, COAT, FIXED }
enum Shade { LIGHT, BASE, SHADOW }
enum Region { BODY, MARK, MUZZLE }

# Colour ramps: [light, base, shadow].
const WHITE: Array[String] = ["f6f5ef", "dddcd4", "a8a9ae"]
const CREAM: Array[String] = ["f3dfae", "e2bd78", "ad8449"]
const YELLOW: Array[String] = ["f1cf85", "dba851", "a37233"]
const FAWN: Array[String] = ["dba567", "bb7c46", "7c4a2e"]
const TAN: Array[String] = ["d9a562", "bb7547", "71413b"]
const RED: Array[String] = ["dd9150", "b9682f", "773c1f"]
const PALE_FAWN: Array[String] = ["ead2a2", "d3b480", "997a53"]
const BLACK: Array[String] = ["51515e", "33333f", "201f27"]
const CHARCOAL: Array[String] = ["747885", "50545f", "30323a"]
const SABLE: Array[String] = ["94877d", "6b5f58", "423a36"]
const BLUE_GREY: Array[String] = ["a3acbd", "737b92", "4b5466"]
const SLATE: Array[String] = ["626774", "41454f", "282a31"]
const AGOUTI: Array[String] = ["bfb3a5", "95897c", "615850"]
const AGOUTI_DARK: Array[String] = ["83766b", "5b5049", "39322e"]
const RUST: Array[String] = ["cf8245", "a85a2c", "6f3820"]
const MASK: Array[String] = ["54433f", "342927", "201c20"]

## Per breed: body ramp, mark ramp (patches on head, rump and one paw),
## muzzle ramp ([] = none), prick ears, legs (+ longer, - shorter), bulk (outline growth).
const BREEDS: Dictionary[String, Dictionary] = {
	"siberian_husky": {"body": WHITE, "mark": CHARCOAL, "muzzle": [], "prick": true, "legs": 0, "bulk": 1},
	"belgian_malinois": {"body": FAWN, "mark": FAWN, "muzzle": MASK, "prick": true, "legs": 0, "bulk": 0},
	"labrador_retriever": {"body": YELLOW, "mark": YELLOW, "muzzle": [], "prick": false, "legs": 0, "bulk": 0},
	"german_shepherd": {"body": TAN, "mark": BLACK, "muzzle": MASK, "prick": true, "legs": 0, "bulk": 0},
	"american_bully": {"body": BLUE_GREY, "mark": WHITE, "muzzle": [], "prick": false, "legs": -3, "bulk": 1},
	"alaskan_malamute": {"body": WHITE, "mark": SABLE, "muzzle": [], "prick": true, "legs": 1, "bulk": 2},
	"doberman": {"body": BLACK, "mark": BLACK, "muzzle": RUST, "prick": true, "legs": 2, "bulk": 0},
	"dogo_argentino": {"body": WHITE, "mark": WHITE, "muzzle": [], "prick": false, "legs": 1, "bulk": 1},
	"cane_corso": {"body": SLATE, "mark": SLATE, "muzzle": [], "prick": true, "legs": 1, "bulk": 1},
	"rottweiler": {"body": BLACK, "mark": BLACK, "muzzle": RUST, "prick": false, "legs": 0, "bulk": 1},
	"american_akita": {"body": WHITE, "mark": RED, "muzzle": MASK, "prick": true, "legs": 1, "bulk": 1},
	"bullmastiff": {"body": RED, "mark": RED, "muzzle": MASK, "prick": false, "legs": 0, "bulk": 1},
	"kangal": {"body": PALE_FAWN, "mark": PALE_FAWN, "muzzle": MASK, "prick": false, "legs": 3, "bulk": 1},
	"great_dane": {"body": WHITE, "mark": BLACK, "muzzle": [], "prick": false, "legs": 5, "bulk": 0},
	"caucasian_shepherd": {"body": AGOUTI, "mark": AGOUTI_DARK, "muzzle": MASK, "prick": false, "legs": 2, "bulk": 2},
}

var _kind: PackedByteArray
var _shade: PackedByteArray
var _region: PackedByteArray
var _fixed: PackedColorArray


func _initialize() -> void:
	var solid: Image = _load(SRC_SOLID)
	var patched: Image = _load(SRC_PATCHED)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var preview_tiles: Array[Image] = []
	for breed_id: String in BREEDS:
		var sheet: Image = _build_sheet(solid, patched, BREEDS[breed_id])
		sheet.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, breed_id]))
		_save_head(sheet, "%s/%s_head.png" % [OUT_DIR, breed_id])
		print("wrote ", breed_id)
		for cell: Vector2i in [Vector2i(0, 0), Vector2i(6, 0), Vector2i(2, 3), Vector2i(0, 7), Vector2i(0, 2), Vector2i(0, 1)]:
			preview_tiles.append(sheet.get_region(Rect2i(cell * OUT_FRAME, OUT_FRAME)))
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_save_preview(preview_tiles, 6, args[0])
	quit()


func _load(path: String) -> Image:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	return image


func _build_sheet(solid: Image, patched: Image, spec: Dictionary) -> Image:
	var sheet: Image = Image.create_empty(OUT_FRAME.x * COLS, OUT_FRAME.y * ROWS, false, Image.FORMAT_RGBA8)
	for row: int in ROWS:
		for col: int in COLS:
			if not _read_frame(solid, patched, col, row):
				continue
			var legs: int = spec["legs"]
			if legs != 0 and row in STANDING_ROWS:
				_resize_legs(legs)
			var eye: Vector2i = _find_eye()
			if eye.x >= 0:
				if spec["prick"]:
					_flatten_floppy_ear(eye)
					_add_prick_ear(eye)
				if not (spec["muzzle"] as Array).is_empty():
					_mark_muzzle(eye)
			for i: int in spec["bulk"] as int:
				_grow()
			_outline_exposed_coat()
			_write_frame(sheet, col, row, spec)
	return sheet


func _index(x: int, y: int) -> int:
	return y * OUT_FRAME.x + x


func _inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < OUT_FRAME.x and y < OUT_FRAME.y


func _kind_at(x: int, y: int) -> int:
	return _kind[_index(x, y)] if _inside(x, y) else Kind.NONE


## Loads one source frame into the working maps. Returns false for empty frames.
func _read_frame(solid: Image, patched: Image, col: int, row: int) -> bool:
	var size: int = OUT_FRAME.x * OUT_FRAME.y
	_kind = PackedByteArray()
	_kind.resize(size)
	_shade = PackedByteArray()
	_shade.resize(size)
	_region = PackedByteArray()
	_region.resize(size)
	_fixed = PackedColorArray()
	_fixed.resize(size)
	var any: bool = false
	for y: int in SRC_FRAME.y:
		for x: int in SRC_FRAME.x:
			var sx: int = col * SRC_FRAME.x + x
			var sy: int = row * SRC_FRAME.y + y
			var c: Color = solid.get_pixel(sx, sy)
			if c.a < 0.5:
				continue
			any = true
			var i: int = _index(x + PAD.x, y + PAD.y)
			if c.is_equal_approx(C_OUTLINE):
				_kind[i] = Kind.OUTLINE
			elif c.is_equal_approx(C_LIGHT) or c.is_equal_approx(C_BASE) or c.is_equal_approx(C_SHADOW):
				_kind[i] = Kind.COAT
				_shade[i] = Shade.LIGHT if c.is_equal_approx(C_LIGHT) else (Shade.BASE if c.is_equal_approx(C_BASE) else Shade.SHADOW)
				var p: Color = patched.get_pixel(sx, sy)
				for patch: Color in PATCH_COLORS:
					if p.is_equal_approx(patch):
						_region[i] = Region.MARK
			else:
				_kind[i] = Kind.FIXED
				_fixed[i] = c
	return any


func _find_eye() -> Vector2i:
	for y: int in OUT_FRAME.y:
		for x: int in OUT_FRAME.x:
			var i: int = _index(x, y)
			if _kind[i] == Kind.FIXED and _fixed[i].is_equal_approx(C_EYE):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _lowest_row() -> int:
	for y: int in range(OUT_FRAME.y - 1, -1, -1):
		for x: int in OUT_FRAME.x:
			if _kind[_index(x, y)] != Kind.NONE:
				return y
	return -1


## Longer legs repeat one row of the lower leg; shorter legs drop rows there.
func _resize_legs(amount: int) -> void:
	var base: int = _lowest_row()
	if base < 8:
		return
	var cut: int = base - 4
	var kind: PackedByteArray = _kind.duplicate()
	var shade: PackedByteArray = _shade.duplicate()
	var region: PackedByteArray = _region.duplicate()
	var fixed: PackedColorArray = _fixed.duplicate()
	for y: int in OUT_FRAME.y:
		var src_y: int = y
		if amount > 0:
			if y <= cut and y >= cut - amount:
				src_y = cut
			elif y < cut - amount:
				src_y = y + amount
		elif y <= cut:
			src_y = y + amount
		for x: int in OUT_FRAME.x:
			var i: int = _index(x, y)
			if src_y < 0 or src_y >= OUT_FRAME.y:
				_kind[i] = Kind.NONE
				continue
			var s: int = _index(x, src_y)
			_kind[i] = kind[s]
			_shade[i] = shade[s]
			_region[i] = region[s]
			_fixed[i] = fixed[s]


## Turns the drop ear's inner outline into soft shading so a prick ear can replace it.
func _flatten_floppy_ear(eye: Vector2i) -> void:
	for y: int in range(eye.y - 1, eye.y + 6):
		for x: int in range(eye.x + 2, eye.x + 9):
			if _kind_at(x, y) != Kind.OUTLINE:
				continue
			var enclosed: bool = true
			var neighbour: int = -1
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var k: int = _kind_at(x + d.x, y + d.y)
				if k == Kind.NONE:
					enclosed = false
				elif k == Kind.COAT:
					neighbour = _index(x + d.x, y + d.y)
			if enclosed and neighbour >= 0:
				var i: int = _index(x, y)
				_kind[i] = Kind.COAT
				_shade[i] = Shade.SHADOW
				_region[i] = _region[neighbour]


## Builds a small upright triangle on top of the skull, behind the eye.
func _add_prick_ear(eye: Vector2i) -> void:
	var heights: Array[int] = [2, 4, 3, 1]
	for n: int in heights.size():
		var x: int = eye.x + 4 + n
		var top: int = -1
		for y: int in range(eye.y - 7, eye.y + 3):
			if _kind_at(x, y) != Kind.NONE:
				top = y
				break
		if top < 0:
			continue
		var source_region: int = Region.BODY
		for y: int in range(top, top + 4):
			if _kind_at(x, y) == Kind.COAT:
				source_region = _region[_index(x, y)]
				break
		for k: int in heights[n]:
			var y: int = top - k
			if not _inside(x, y):
				continue
			var i: int = _index(x, y)
			_kind[i] = Kind.COAT
			_shade[i] = Shade.SHADOW if n == 1 and k > 0 and k < heights[n] - 1 else Shade.BASE
			_region[i] = source_region


## Everything in front of the eye becomes the muzzle region.
func _mark_muzzle(eye: Vector2i) -> void:
	for y: int in range(eye.y - 3, eye.y + 6):
		for x: int in range(eye.x - 10, eye.x + 2):
			if x >= eye.x and y < eye.y + 2:
				continue
			if _kind_at(x, y) == Kind.COAT:
				_region[_index(x, y)] = Region.MUZZLE


## Thickens the silhouette by one pixel: the old outline becomes coat, a new outline goes around it.
func _grow() -> void:
	var kind: PackedByteArray = _kind.duplicate()
	for y: int in OUT_FRAME.y:
		for x: int in OUT_FRAME.x:
			var i: int = _index(x, y)
			if kind[i] == Kind.NONE:
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if _inside(x + d.x, y + d.y) and kind[_index(x + d.x, y + d.y)] != Kind.NONE:
						_kind[i] = Kind.OUTLINE
						break
			elif kind[i] == Kind.OUTLINE:
				var exposed: bool = false
				var coat: int = -1
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if not _inside(x + d.x, y + d.y):
						continue
					var j: int = _index(x + d.x, y + d.y)
					if kind[j] == Kind.NONE:
						exposed = true
					elif kind[j] == Kind.COAT:
						coat = j
				if exposed and coat >= 0:
					_kind[i] = Kind.COAT
					_shade[i] = _shade[coat]
					_region[i] = _region[coat]


## Any coat pixel touching empty space gets an outline pixel next to it.
func _outline_exposed_coat() -> void:
	var kind: PackedByteArray = _kind.duplicate()
	for y: int in OUT_FRAME.y:
		for x: int in OUT_FRAME.x:
			if kind[_index(x, y)] != Kind.NONE:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if _inside(x + d.x, y + d.y) and kind[_index(x + d.x, y + d.y)] == Kind.COAT:
					_kind[_index(x, y)] = Kind.OUTLINE
					break


func _write_frame(sheet: Image, col: int, row: int, spec: Dictionary) -> void:
	var ramps: Array[Array] = [spec["body"], spec["mark"], spec["muzzle"]]
	for y: int in OUT_FRAME.y:
		for x: int in OUT_FRAME.x:
			var i: int = _index(x, y)
			var color: Color
			match _kind[i]:
				Kind.NONE:
					continue
				Kind.OUTLINE:
					color = C_OUTLINE
				Kind.FIXED:
					color = _fixed[i]
				_:
					var ramp: Array = ramps[_region[i]]
					if ramp.is_empty():
						ramp = ramps[Region.BODY]
					color = Color(ramp[_shade[i]] as String)
			sheet.set_pixel(col * OUT_FRAME.x + x, row * OUT_FRAME.y + y, color)


## Head-and-shoulders crop of the first idle frame, used as a list icon.
func _save_head(sheet: Image, path: String) -> void:
	var size: Vector2i = Vector2i(24, 24)
	var eye: Vector2i = Vector2i(16, 28)
	for y: int in OUT_FRAME.y:
		for x: int in OUT_FRAME.x:
			if sheet.get_pixel(x, y).is_equal_approx(C_EYE):
				eye = Vector2i(x, y)
	var origin: Vector2i = Vector2i(clampi(eye.x - 11, 0, OUT_FRAME.x - size.x), clampi(eye.y - 13, 0, OUT_FRAME.y - size.y))
	sheet.get_region(Rect2i(origin, size)).save_png(ProjectSettings.globalize_path(path))


func _save_preview(tiles: Array[Image], per_row: int, path: String) -> void:
	var scale: int = 3
	var rows: int = ceili(tiles.size() / float(per_row))
	var preview: Image = Image.create_empty(OUT_FRAME.x * per_row, OUT_FRAME.y * rows, false, Image.FORMAT_RGBA8)
	preview.fill(Color("4a4f5c"))
	for n: int in tiles.size():
		var at: Vector2i = Vector2i(n % per_row, n / per_row) * OUT_FRAME
		preview.blend_rect(tiles[n], Rect2i(Vector2i.ZERO, OUT_FRAME), at)
	preview.resize(preview.get_width() * scale, preview.get_height() * scale, Image.INTERPOLATE_NEAREST)
	preview.save_png(path)
	print("preview ", path)
