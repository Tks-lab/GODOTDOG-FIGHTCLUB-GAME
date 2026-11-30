extends Control

const INTRO_SCENE: String = "res://scenes/intro.tscn"
const BREED_GUIDE_SCENE: String = "res://scenes/breed_guide.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"

@onready var _new_game_button: Button = %NewGameButton
@onready var _breeds_button: Button = %BreedsButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_breeds_button.pressed.connect(_on_breeds_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_new_game_button.grab_focus()


func _on_new_game_pressed() -> void:
	GameState.new_game()
	get_tree().change_scene_to_file(INTRO_SCENE)


func _on_breeds_pressed() -> void:
	BreedGuide.return_scene = MAIN_MENU_SCENE
	get_tree().change_scene_to_file(BREED_GUIDE_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
