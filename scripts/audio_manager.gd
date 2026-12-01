extends Node
## Autoload "Audio": music, sound effects and the click on every button.

const MUSIC_VOLUME_DB: float = -16.0
const SFX_VOLUME_DB: float = -6.0
const AMBIENCE_VOLUME_DB: float = -14.0
const SFX_VOICES: int = 8
const FADE_SECONDS: float = 0.6

const MUSIC: Dictionary[StringName, String] = {
	&"kennel": "res://assets/audio/music/cybertracks/track02.ogg",
	&"fight": "res://assets/audio/music/cybertracks/track07.ogg",
}
## Each name maps to one or more files; a random one plays.
const SFX: Dictionary[StringName, Array] = {
	&"click": ["res://assets/audio/sfx/ui/click_a.ogg", "res://assets/audio/sfx/ui/click_b.ogg"],
	&"buy": ["res://addons/kenney_interface_sounds/confirmation_001.wav"],
	&"error": ["res://addons/kenney_interface_sounds/error_004.wav"],
	&"bell": ["res://addons/kenney_impact_sounds/impact_bell_heavy_000.ogg"],
	&"hit": [
		"res://addons/kenney_impact_sounds/impact_punch_medium_000.ogg",
		"res://addons/kenney_impact_sounds/impact_punch_medium_001.ogg",
		"res://addons/kenney_impact_sounds/impact_punch_medium_002.ogg",
		"res://addons/kenney_impact_sounds/impact_punch_medium_003.ogg",
	],
	&"crit": [
		"res://addons/kenney_impact_sounds/impact_punch_heavy_000.ogg",
		"res://addons/kenney_impact_sounds/impact_punch_heavy_001.ogg",
		"res://addons/kenney_impact_sounds/impact_punch_heavy_002.ogg",
	],
	&"block": [
		"res://addons/kenney_impact_sounds/impact_soft_medium_000.ogg",
		"res://addons/kenney_impact_sounds/impact_soft_medium_001.ogg",
	],
	&"miss": [
		"res://addons/kenney_impact_sounds/footstep_carpet_000.ogg",
		"res://addons/kenney_impact_sounds/footstep_carpet_002.ogg",
	],
	&"bark": [
		"res://assets/audio/sfx/dogs/pauliuw_dog_bark.wav",
		"res://assets/audio/sfx/dogs/pauliuw_dog_bark_1.wav",
		"res://assets/audio/sfx/dogs/pauliuw_dog_bark_2.wav",
		"res://assets/audio/sfx/dogs/pauliuw_dog_bark_3.wav",
	],
	&"growl": ["res://assets/audio/sfx/dogs/qubodup_dog_snarl.ogg", "res://assets/audio/sfx/dogs/qubodup_dog_growl.ogg"],
	&"cheer": ["res://assets/audio/sfx/crowd/crowd_04_strong_cheering_ii_short.ogg"],
}
const AMBIENCE: Dictionary[StringName, String] = {
	&"crowd": "res://assets/audio/sfx/crowd/crowd_10_ambience.ogg",
}

var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _current_music: StringName = &""
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _make_player(MUSIC_VOLUME_DB)
	_ambience = _make_player(AMBIENCE_VOLUME_DB)
	for n: int in SFX_VOICES:
		_voices.append(_make_player(SFX_VOLUME_DB))
	get_tree().node_added.connect(_on_node_added)


## Starts a looping track; does nothing if it is already playing.
func play_music(track: StringName) -> void:
	if track == _current_music:
		return
	_current_music = track
	var stream: AudioStream = load(MUSIC[track]) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if _fade != null:
		_fade.kill()
	_music.stream = stream
	_music.volume_db = -40.0
	_music.play()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", MUSIC_VOLUME_DB, FADE_SECONDS)


func play_ambience(track: StringName) -> void:
	var stream: AudioStream = load(AMBIENCE[track]) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_ambience.stream = stream
	_ambience.play()


func stop_ambience() -> void:
	_ambience.stop()


func play(sound: StringName, pitch_spread: float = 0.06) -> void:
	if not SFX.has(sound):
		push_warning("Unknown sound: %s" % sound)
		return
	var files: Array = SFX[sound]
	var voice: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = load(files[randi() % files.size()] as String) as AudioStream
	voice.pitch_scale = 1.0 + randf_range(-pitch_spread, pitch_spread)
	voice.play()


func _make_player(volume_db: float) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.volume_db = volume_db
	add_child(player)
	return player


## Every button in the game clicks.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).pressed.connect(play.bind(&"click"))
