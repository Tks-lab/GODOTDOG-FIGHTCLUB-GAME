extends Control

const INTRO_SCENE: String = "res://scenes/intro.tscn"
const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const BREED_GUIDE_SCENE: String = "res://scenes/breed_guide.tscn"
const CREDITS_SCENE: String = "res://scenes/credits.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const MASCOT_POSES: Array[StringName] = [&"idle", &"bark", &"upright", &"sit", &"cheer"]

@onready var _continue_button: Button = %ContinueButton
@onready var _save_label: Label = %SaveLabel
@onready var _new_game_button: Button = %NewGameButton
@onready var _confirm_popup: Control = %ConfirmPopup
@onready var _keep_button: Button = %KeepButton
@onready var _start_over_button: Button = %StartOverButton
@onready var _breeds_button: Button = %BreedsButton
@onready var _credits_button: Button = %CreditsButton
@onready var _quit_button: Button = %QuitButton
@onready var _mascot: AnimatedSprite2D = %Mascot
@onready var _rival: AnimatedSprite2D = %Rival
@onready var _pose_timer: Timer = %PoseTimer


func _ready() -> void:
	Audio.play_music(&"kennel")
	_continue_button.pressed.connect(_on_continue_pressed)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_keep_button.pressed.connect(_close_confirm)
	_start_over_button.pressed.connect(_start_new_game)
	_breeds_button.pressed.connect(_on_breeds_pressed)
	_credits_button.pressed.connect(get_tree().change_scene_to_file.bind(CREDITS_SCENE))
	_quit_button.pressed.connect(get_tree().quit)
	_pose_timer.timeout.connect(_change_poses)
	_show_save()
	var breeds: Array[BreedData] = BreedCatalog.all()
	breeds.shuffle()
	_mascot.sprite_frames = DogSprites.frames_for(breeds[0])
	_rival.sprite_frames = DogSprites.frames_for(breeds[1])
	_mascot.play(&"idle")
	_rival.play(&"sit")


func _change_poses() -> void:
	_mascot.play(MASCOT_POSES[randi() % MASCOT_POSES.size()])
	_rival.play(MASCOT_POSES[randi() % MASCOT_POSES.size()])


## With a saved run, Continue is the main button and New Game asks first.
func _show_save() -> void:
	var summary: String = GameState.save_summary()
	var has_save: bool = summary != ""
	_continue_button.visible = has_save
	_save_label.visible = has_save
	_save_label.text = summary
	_new_game_button.theme_type_variation = &"DarkButton" if has_save else &""
	if has_save:
		_continue_button.grab_focus()
	else:
		_new_game_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _confirm_popup.visible and event.is_action_pressed(&"ui_cancel"):
		_close_confirm()
		get_viewport().set_input_as_handled()


func _on_continue_pressed() -> void:
	if not GameState.load_game():
		# The save went missing or cannot be read: fall back to a plain menu.
		_show_save()
		return
	GameState.autosave_enabled = true
	get_tree().change_scene_to_file(KENNEL_SCENE)


func _on_new_game_pressed() -> void:
	if not _continue_button.visible:
		_start_new_game()
		return
	_confirm_popup.show()
	_keep_button.grab_focus()


func _close_confirm() -> void:
	_confirm_popup.hide()
	_new_game_button.grab_focus()


func _start_new_game() -> void:
	GameState.new_game()
	GameState.autosave_enabled = true
	GameState.autosave()
	get_tree().change_scene_to_file(INTRO_SCENE)


func _on_breeds_pressed() -> void:
	BreedGuide.return_scene = MAIN_MENU_SCENE
	get_tree().change_scene_to_file(BREED_GUIDE_SCENE)
