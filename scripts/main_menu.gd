extends Control

const KENNEL_SCENE: String = "res://scenes/kennel.tscn"

@onready var _new_game_button: Button = %NewGameButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_new_game_button.grab_focus()


func _on_new_game_pressed() -> void:
	GameState.new_game()
	get_tree().change_scene_to_file(KENNEL_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
