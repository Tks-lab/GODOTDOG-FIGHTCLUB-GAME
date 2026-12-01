extends Control

const INTRO_SCENE: String = "res://scenes/intro.tscn"
const BREED_GUIDE_SCENE: String = "res://scenes/breed_guide.tscn"
const CREDITS_SCENE: String = "res://scenes/credits.tscn"
const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const MASCOT_POSES: Array[StringName] = [&"idle", &"bark", &"upright", &"sit", &"cheer"]

@onready var _new_game_button: Button = %NewGameButton
@onready var _breeds_button: Button = %BreedsButton
@onready var _credits_button: Button = %CreditsButton
@onready var _quit_button: Button = %QuitButton
@onready var _mascot: AnimatedSprite2D = %Mascot
@onready var _rival: AnimatedSprite2D = %Rival
@onready var _pose_timer: Timer = %PoseTimer


func _ready() -> void:
	Audio.play_music(&"kennel")
	_new_game_button.pressed.connect(_on_new_game_pressed)
	_breeds_button.pressed.connect(_on_breeds_pressed)
	_credits_button.pressed.connect(get_tree().change_scene_to_file.bind(CREDITS_SCENE))
	_quit_button.pressed.connect(get_tree().quit)
	_pose_timer.timeout.connect(_change_poses)
	_new_game_button.grab_focus()
	var breeds: Array[BreedData] = BreedCatalog.all()
	breeds.shuffle()
	_mascot.sprite_frames = DogSprites.frames_for(breeds[0])
	_rival.sprite_frames = DogSprites.frames_for(breeds[1])
	_mascot.play(&"idle")
	_rival.play(&"sit")


func _change_poses() -> void:
	_mascot.play(MASCOT_POSES[randi() % MASCOT_POSES.size()])
	_rival.play(MASCOT_POSES[randi() % MASCOT_POSES.size()])


func _on_new_game_pressed() -> void:
	GameState.new_game()
	get_tree().change_scene_to_file(INTRO_SCENE)


func _on_breeds_pressed() -> void:
	BreedGuide.return_scene = MAIN_MENU_SCENE
	get_tree().change_scene_to_file(BREED_GUIDE_SCENE)
