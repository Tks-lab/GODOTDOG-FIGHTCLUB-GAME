extends Control
## Story intro shown after New Game. Pages type out; Next finishes the
## current page first, then moves on. Skip goes straight to the kennel.

const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const CHARS_PER_SECOND: float = 45.0

## Placeholders: {name}, {year}, {money}.
@export_multiline var pages: Array[String] = []

var _page: int = 0
var _tween: Tween

@onready var _text_label: Label = %IntroText
@onready var _page_label: Label = %PageLabel
@onready var _next_button: Button = %NextButton
@onready var _skip_button: Button = %SkipButton


func _ready() -> void:
	Audio.play_music(&"kennel")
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
	_page_label.text = "%d/%d" % [index + 1, pages.size()]
	_next_button.text = "Begin" if _is_last_page() else "Next"
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_text_label, "visible_ratio", 1.0, text.length() / CHARS_PER_SECOND)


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
