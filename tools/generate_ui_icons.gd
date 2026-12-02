extends SceneTree
## Art pipeline: draws the 24 x 24 event icons in the game's palette and outline style.
##
## Run:  godot --headless --path . -s tools/generate_ui_icons.gd
## Then: godot --headless --path . --import
## Output: assets/ui/icons/event_police.png, event_bookie.png, event_rival.png, event_kennel.png

const OUT_DIR: String = "res://assets/ui/icons"
const SIZE: int = 24
const OUTLINE: Color = Color("141013")
const RED: Color = Color("d95763")
const RED_LIGHT: Color = Color("f08a8f")
const RED_DARK: Color = Color("9a3a47")
const BLUE: Color = Color("4f86d6")
const BLUE_LIGHT: Color = Color("8db4ee")
const STEEL: Color = Color("8f96a3")
const STEEL_DARK: Color = Color("565c68")
const GOLD: Color = Color("fac84b")
const GOLD_LIGHT: Color = Color("ffe9a6")
const GOLD_DARK: Color = Color("b98a2c")
const BONE: Color = Color("f6f5ef")
const BONE_SHADE: Color = Color("c9c7bd")
const WHITE: Color = Color("f6f5ef")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_save(_police(), "event_police")
	_save(_bookie(), "event_bookie")
	_save(_rival(), "event_rival")
	_save(_kennel(), "event_kennel")
	quit()


func _new() -> Image:
	return Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)


func _save(image: Image, file_name: String) -> void:
	_outline(image)
	image.save_png(ProjectSettings.globalize_path("%s/%s.png" % [OUT_DIR, file_name]))
	print("wrote ", file_name)


func _px(image: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		image.set_pixel(x, y, color)


func _rect(image: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(0, 0, SIZE, SIZE)), color)


func _ellipse(image: Image, cx: float, cy: float, rx: float, ry: float, color: Color) -> void:
	for y: int in SIZE:
		for x: int in SIZE:
			var nx: float = (x - cx) / rx
			var ny: float = (y - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				image.set_pixel(x, y, color)


## Dark outline around every shape, like the dog sprites.
func _outline(image: Image) -> void:
	var source: Image = image.duplicate() as Image
	for y: int in SIZE:
		for x: int in SIZE:
			if source.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < SIZE and ny < SIZE and source.get_pixel(nx, ny).a > 0.0:
					image.set_pixel(x, y, OUTLINE)
					break


## A siren: half red, half blue, with flash marks.
func _police() -> Image:
	var image: Image = _new()
	_ellipse(image, 11.5, 13.0, 6.5, 7.0, RED)
	for y: int in SIZE:
		for x: int in range(12, SIZE):
			if image.get_pixel(x, y).a > 0.0:
				image.set_pixel(x, y, BLUE)
	_rect(image, 0, 15, SIZE, 9, Color(0, 0, 0, 0))
	_rect(image, 7, 9, 2, 4, RED_LIGHT)
	_rect(image, 14, 9, 2, 4, BLUE_LIGHT)
	_rect(image, 4, 15, 16, 3, STEEL)
	_rect(image, 4, 17, 16, 1, STEEL_DARK)
	_rect(image, 3, 18, 18, 3, STEEL_DARK)
	# Flash marks.
	_rect(image, 11, 2, 2, 3, GOLD)
	_px(image, 4, 5, GOLD)
	_px(image, 5, 6, GOLD)
	_px(image, 19, 5, GOLD)
	_px(image, 18, 6, GOLD)
	return image


## A gold coin stamped with the club's paw.
func _bookie() -> Image:
	var image: Image = _new()
	_ellipse(image, 11.5, 11.5, 9.0, 9.0, GOLD_DARK)
	_ellipse(image, 11.5, 11.0, 8.0, 8.0, GOLD)
	_ellipse(image, 9.5, 8.0, 3.0, 2.0, GOLD_LIGHT)
	_ellipse(image, 11.5, 13.5, 3.2, 2.6, GOLD_DARK)
	for toe: Vector2 in [Vector2(7.0, 10.0), Vector2(10.0, 8.0), Vector2(13.0, 8.0), Vector2(16.0, 10.0)]:
		_ellipse(image, toe.x, toe.y, 1.1, 1.4, GOLD_DARK)
	return image


## A red boxing glove.
func _rival() -> Image:
	var image: Image = _new()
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
	var image: Image = _new()
	_rect(image, 6, 10, 12, 4, BONE)
	for knob: Vector2 in [Vector2(5.0, 9.0), Vector2(5.0, 14.0), Vector2(18.0, 9.0), Vector2(18.0, 14.0)]:
		_ellipse(image, knob.x, knob.y, 2.6, 2.6, BONE)
	_rect(image, 6, 13, 12, 1, BONE_SHADE)
	_px(image, 4, 16, BONE_SHADE)
	_px(image, 5, 16, BONE_SHADE)
	_px(image, 18, 16, BONE_SHADE)
	_px(image, 19, 16, BONE_SHADE)
	return image
