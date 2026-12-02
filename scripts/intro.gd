extends Control
## Story intro shown after New Game. Each page types out over a small scene on the
## club floor. Next finishes the current page first, then moves on. Skip goes
## straight to the kennel.

const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const CHARS_PER_SECOND: float = 45.0

## Placeholders: {name}, {year}, {money}.
@export_multiline var pages: Array[String] = []
## A short heading for each page.
@export var chapters: Array[String] = []
## The two breeds squaring up on the first page.
@export var rival_breeds: Array[StringName] = [&"doberman", &"siberian_husky"]

var _page: int = 0
var _tween: Tween
var _dogs: Array[AnimatedSprite2D] = []
var _names: Array[Label] = []

@onready var _text_label: Label = %IntroText
@onready var _chapter_label: Label = %ChapterLabel
@onready var _page_label: Label = %PageLabel
@onready var _next_button: Button = %NextButton
@onready var _skip_button: Button = %SkipButton
@onready var _trophy: TextureRect = %Trophy


func _ready() -> void:
	Audio.play_music(&"kennel")
	_dogs = [%DogA, %DogB, %DogC]
	_names = [%NameA, %NameB, %NameC]
	_next_button.pressed.connect(_on_next_pressed)
	_skip_button.pressed.connect(_go_to_kennel)
	_next_button.grab_focus()
	if pages.is_empty():
		_go_to_kennel.call_deferred()
		return
	_show_page(0)


func _show_page(index: int) -> void:
	_page = index
	var text: String = pages[index].format({
		"name": GameState.PLAYER_NAME,
		"year": GameState.START_YEAR,
		"money": GameState.STARTING_MONEY,
	})
	_text_label.text = text
	_text_label.visible_ratio = 0.0
	_chapter_label.text = chapters[index] if index < chapters.size() else ""
	_page_label.text = "%d/%d" % [index + 1, pages.size()]
	_next_button.text = "Begin" if _is_last_page() else "Next"
	_set_scene(index)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_text_label, "visible_ratio", 1.0, text.length() / CHARS_PER_SECOND)


## The picture under the text: two rivals squaring up, then your three dogs, then the cup.
func _set_scene(index: int) -> void:
	var owned: Array[DogData] = GameState.owned_dogs
	_trophy.visible = index >= 2
	match index:
		0:
			_show_dog(0, BreedCatalog.by_id(rival_breeds[0]), "", &"bark", true)
			_hide_dog(1)
			_show_dog(2, BreedCatalog.by_id(rival_breeds[1]), "", &"idle", false)
		1:
			for slot: int in _dogs.size():
				if slot < owned.size():
					_show_dog(slot, owned[slot].breed, owned[slot].name, &"sit" if slot == 1 else &"idle", slot == 0)
				else:
					_hide_dog(slot)
		_:
			_hide_dog(1)
			for slot: int in [0, 2]:
				var dog: DogData = owned[mini(slot, owned.size() - 1)] if not owned.is_empty() else null
				if dog != null:
					_show_dog(slot, dog.breed, "", &"cheer", slot == 0)
				else:
					_hide_dog(slot)


func _show_dog(slot: int, breed: BreedData, dog_name: String, animation: StringName, face_right: bool) -> void:
	var sprite: AnimatedSprite2D = _dogs[slot]
	sprite.sprite_frames = DogSprites.frames_for(breed)
	sprite.flip_h = face_right
	sprite.play(animation)
	sprite.show()
	_names[slot].text = dog_name
	_names[slot].visible = dog_name != ""


func _hide_dog(slot: int) -> void:
	_dogs[slot].hide()
	_names[slot].hide()


func _is_last_page() -> bool:
	return _page >= pages.size() - 1


func _is_typing() -> bool:
	return _text_label.visible_ratio < 1.0


func _on_next_pressed() -> void:
	if _is_typing():
		_tween.kill()
		_text_label.visible_ratio = 1.0
	elif _is_last_page():
		_go_to_kennel()
	else:
		_show_page(_page + 1)


func _go_to_kennel() -> void:
	get_tree().change_scene_to_file(KENNEL_SCENE)
