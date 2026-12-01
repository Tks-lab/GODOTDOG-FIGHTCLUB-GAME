extends Control
## The arena: replays a finished FightResult as an animated side-view fight.
## The outcome is already decided and applied (GameState.resolve_bout); this scene only shows it.

const FIGHT_CARD_SCENE: String = "res://scenes/fight_card.tscn"
const FEET_Y: float = 290.0
const HOME_X: Array[float] = [236.0, 404.0]
const SPRITE_SCALE: int = 2
const LUNGE: float = 96.0
const KNOCKBACK: float = 12.0
const DODGE: float = 22.0
const SPEEDS: Array[float] = [1.0, 2.0, 4.0]
const CROWD_FAR_Y: float = 132.0
const CROWD_NEAR_Y: float = 158.0

const COLOR_GOLD: Color = Color("fac84b")
const COLOR_HIT: Color = Color("f6f5ef")
const COLOR_MISS: Color = Color("9d99ad")
const COLOR_BLOCK: Color = Color("6fa3e8")
const COLOR_GOOD: Color = Color("8fd98a")
const COLOR_BAD: Color = Color("ff7366")
const COLOR_OUTLINE: Color = Color("0d0c12")

var _bout: Bout
var _result: FightResult
var _dogs: Array[DogData] = []
var _speed_index: int = 0
var _skipping: bool = false
var _finished: bool = false
var _tweens: Array[Tween] = []
var _sprites: Array[AnimatedSprite2D] = []
var _hp_bars: Array[ProgressBar] = []
var _energy_bars: Array[ProgressBar] = []
var _hp_labels: Array[Label] = []
var _home: Array[Vector2] = []

@onready var _world: Node2D = %World
@onready var _crowd_far: Sprite2D = %CrowdFar
@onready var _crowd_near: Sprite2D = %CrowdNear
@onready var _sparks: CPUParticles2D = %HitSparks
@onready var _float_layer: Control = %FloatLayer
@onready var _round_label: Label = %RoundLabel
@onready var _hype_bar: ProgressBar = %HypeBar
@onready var _banner: Label = %Banner
@onready var _commentary: Label = %Commentary
@onready var _speed_button: Button = %SpeedButton
@onready var _skip_button: Button = %SkipButton
@onready var _result_panel: Control = %ResultPanel
@onready var _result_title: Label = %ResultTitle
@onready var _result_text: Label = %ResultText
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	Audio.play_music(&"fight")
	Audio.play_ambience(&"crowd")
	_bout = GameState.current_bout
	if _bout == null or _bout.result == null:
		_bout = _demo_bout()
	_result = _bout.result
	_dogs = [_bout.player_dog, _bout.opponent]
	_sprites = [%FighterLeft, %FighterRight]
	_hp_bars = [%LeftHp, %RightHp]
	_energy_bars = [%LeftEnergy, %RightEnergy]
	_hp_labels = [%LeftHpLabel, %RightHpLabel]
	var names: Array[Label] = [%LeftName, %RightName]
	for i: int in 2:
		_sprites[i].sprite_frames = DogSprites.frames_for(_dogs[i].breed)
		_sprites[i].play(&"idle")
		var lift: float = (DogSprites.FEET_Y - DogSprites.FRAME.y / 2.0) * SPRITE_SCALE
		_home.append(Vector2(HOME_X[i], FEET_Y - lift))
		_sprites[i].position = _home[i]
		names[i].text = "%s  Lv %d %s" % [_dogs[i].name, _dogs[i].level, _dogs[i].breed_name()]
		_hp_bars[i].max_value = _result.max_hp[i]
		_hp_bars[i].value = _result.start_hp[i]
		_hp_labels[i].text = str(_result.start_hp[i])
		_energy_bars[i].value = FightSim.ENERGY_MAX
	_hype_bar.value = 0.0
	_banner.hide()
	_result_panel.hide()
	_commentary.text = ""
	_speed_button.pressed.connect(_on_speed_pressed)
	_skip_button.pressed.connect(_on_skip_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	_start_crowd_bob()
	_play_fight()


## Lets the scene run on its own (from the editor or a screenshot script).
func _demo_bout() -> Bout:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var bout: Bout = Bout.new()
	bout.weight_class = BreedData.WeightClass.HEAVYWEIGHT
	bout.player_dog = DogFactory.create(BreedCatalog.by_id(&"rottweiler"), "Brick", rng)
	bout.opponent = DogFactory.create(BreedCatalog.by_id(&"doberman"), "Riot", rng)
	bout.opponent_kennel = "Rust Yard"
	bout.result = FightSim.simulate(bout.player_dog, bout.opponent, rng)
	bout.purse_won = FightRewards.purse(bout.weight_class, bout.player_won(), bout.result.hype)
	bout.xp_gained = FightRewards.xp_for(bout.player_won(), bout.result.knockout)
	return bout


# --- Playback ---


func _play_fight() -> void:
	_say("%s  vs  %s" % [_dogs[0].name, _dogs[1].name])
	for sprite: AnimatedSprite2D in _sprites:
		sprite.play(&"bark")
	Audio.play(&"bark")
	await _wait(0.9)
	if _finished:
		return
	for event: FightEvent in _result.events:
		if _finished:
			return
		match event.kind:
			FightEvent.Kind.ROUND_START:
				await _show_round_start(event)
			FightEvent.Kind.ATTACK:
				await _show_attack(event)
			FightEvent.Kind.SECOND_WIND:
				await _show_second_wind(event)
			FightEvent.Kind.ROUND_END:
				await _show_round_end(event)
			FightEvent.Kind.KNOCKOUT, FightEvent.Kind.DECISION:
				await _show_finish(event)
	_finish()


## Fight tweens are tracked so a skip can stop them mid-move.
func _tween() -> Tween:
	var tween: Tween = create_tween()
	_tweens.append(tween)
	return tween


func _finish() -> void:
	if _finished:
		return
	_finished = true
	for tween: Tween in _tweens:
		if tween.is_valid():
			tween.kill()
	_tweens.clear()
	_show_final_state()
	_show_result()


## Waits in fight time: shorter at higher speed, not at all when skipping.
func _wait(seconds: float) -> void:
	if _skipping or not is_inside_tree():
		return
	await get_tree().create_timer(seconds / SPEEDS[_speed_index]).timeout


func _time(seconds: float) -> float:
	return seconds / SPEEDS[_speed_index]


func _show_round_start(event: FightEvent) -> void:
	_round_label.text = "ROUND %d" % event.round_number
	_show_banner("ROUND %d" % event.round_number, COLOR_GOLD)
	Audio.play(&"bell")
	for i: int in 2:
		_sprites[i].play(&"idle")
		_sprites[i].position = _home[i]
	_sync_bars(event)
	await _wait(0.9)
	if _finished:
		return
	_banner.hide()


func _show_attack(event: FightEvent) -> void:
	var actor: int = event.actor
	var target: int = event.target()
	var direction: float = 1.0 if actor == 0 else -1.0
	var attacker: AnimatedSprite2D = _sprites[actor]
	var defender: AnimatedSprite2D = _sprites[target]
	attacker.play(&"attack")
	var lunge: Tween = _tween()
	lunge.tween_property(attacker, "position:x", _home[actor].x + direction * LUNGE, _time(0.16)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _wait(0.16)
	if _finished:
		return
	var impact: Vector2 = Vector2((_home[target].x - direction * 30.0), FEET_Y - 58.0)
	match event.outcome:
		FightEvent.Outcome.MISS:
			var slip: Tween = _tween()
			slip.tween_property(defender, "position:x", _home[target].x + direction * DODGE, _time(0.1))
			slip.tween_property(defender, "position:x", _home[target].x, _time(0.18))
			_float_text("MISS", impact, COLOR_MISS, false)
			_say("%s slips out of the way." % _dogs[target].name)
			Audio.play(&"miss")
		FightEvent.Outcome.BLOCK:
			_hit_reaction(defender, target, direction, 0.5)
			_float_text("BLOCK  %d" % event.damage, impact, COLOR_BLOCK, false)
			_say("%s blocks most of it." % _dogs[target].name)
			Audio.play(&"block")
		FightEvent.Outcome.CRIT:
			_hit_reaction(defender, target, direction, 1.6)
			_burst(impact, 22)
			_float_text("%d!" % event.damage, impact, COLOR_GOLD, true)
			_say("%s lands a huge shot on %s!" % [_dogs[actor].name, _dogs[target].name])
			_shake(5.0)
			_crowd_jump()
			Audio.play(&"crit")
			Audio.play(&"growl")
		_:
			_hit_reaction(defender, target, direction, 1.0)
			_burst(impact, 10)
			_float_text(str(event.damage), impact, COLOR_HIT, false)
			if event.follow_up:
				_say("%s follows up with a quick second strike." % _dogs[actor].name)
			else:
				_say("%s connects." % _dogs[actor].name)
			Audio.play(&"hit")
	_sync_bars(event)
	await _wait(0.2)
	if _finished:
		return
	var back: Tween = _tween()
	back.tween_property(attacker, "position:x", _home[actor].x, _time(0.2))
	await _wait(0.2)
	if _finished:
		return
	attacker.play(&"idle")
	await _wait(0.5 if event.outcome == FightEvent.Outcome.CRIT else 0.22)


func _show_second_wind(event: FightEvent) -> void:
	var actor: int = event.actor
	_sprites[actor].play(&"cheer")
	_float_text("SECOND WIND!", _home[actor] + Vector2(0, -40), COLOR_GOOD, true)
	_say("%s refuses to stay down!" % _dogs[actor].name)
	_crowd_jump()
	Audio.play(&"cheer")
	Audio.play(&"bark")
	_sync_bars(event)
	await _wait(1.0)
	if not _finished:
		_sprites[actor].play(&"idle")


func _show_round_end(event: FightEvent) -> void:
	_say("End of round %d." % event.round_number)
	Audio.play(&"bell")
	for sprite: AnimatedSprite2D in _sprites:
		sprite.play(&"sit")
	_sync_bars(event)
	await _wait(1.0)


func _show_finish(event: FightEvent) -> void:
	var winner: int = event.actor
	var loser: int = 1 - winner
	var knockout: bool = event.kind == FightEvent.Kind.KNOCKOUT
	_sync_bars(event)
	_sprites[winner].play(&"cheer")
	if knockout:
		_sprites[loser].play(&"sleep")
		_show_banner("KNOCKOUT!", COLOR_GOLD)
		_say("%s is out cold. %s wins!" % [_dogs[loser].name, _dogs[winner].name])
		_shake(4.0)
	else:
		_sprites[loser].play(&"lie")
		_show_banner("DECISION", COLOR_GOLD)
		_say("It goes to the judges: %s takes it on points." % _dogs[winner].name)
	_crowd_jump()
	Audio.play(&"bell")
	Audio.play(&"cheer")
	await _wait(1.8)


## Puts everything where the fight ended, whether it was watched or skipped.
func _show_final_state() -> void:
	var winner: int = _result.winner
	for i: int in 2:
		_sprites[i].position = _home[i]
		_hp_bars[i].value = _result.final_hp[i]
		_hp_labels[i].text = str(_result.final_hp[i])
		(_sprites[i].material as ShaderMaterial).set_shader_parameter(&"flash", 0.0)
	_world.position = Vector2.ZERO
	_sprites[winner].play(&"cheer")
	_sprites[1 - winner].play(&"sleep" if _result.knockout else &"lie")
	_hype_bar.value = _result.hype
	_round_label.text = "ROUND %d" % _result.rounds
	_banner.hide()


func _show_result() -> void:
	var won: bool = _bout.player_won()
	_result_title.text = "VICTORY" if won else "DEFEAT"
	_result_title.add_theme_color_override("font_color", COLOR_GOLD if won else COLOR_BAD)
	var lines: Array[String] = []
	var winner_name: String = _dogs[_result.winner].name
	if _result.knockout:
		lines.append("%s wins by knockout in round %d" % [winner_name, _result.rounds])
	else:
		lines.append("%s wins on points" % winner_name)
	lines.append("Purse  +$%d   (crowd hype %d%%)" % [_bout.purse_won, roundi(_result.hype)])
	if _bout.bet > 0:
		if won:
			lines.append("Bet $%d at x%.2f  +$%d" % [_bout.bet, _bout.odds, _bout.bet_return - _bout.bet])
		else:
			lines.append("Bet lost  -$%d" % _bout.bet)
	var progress: String = "%s  +%d XP" % [_dogs[0].name, _bout.xp_gained]
	if _bout.levels_gained > 0:
		progress += "   LEVEL UP! Now level %d" % _dogs[0].level
	lines.append(progress)
	if _bout.injury != "":
		lines.append("Injury: %s" % _bout.injury)
	_result_text.text = "\n".join(lines)
	_result_panel.show()
	_speed_button.hide()
	_skip_button.hide()
	_back_button.grab_focus()


# --- Effects ---


func _sync_bars(event: FightEvent) -> void:
	for i: int in 2:
		var tween: Tween = _tween().set_parallel()
		tween.tween_property(_hp_bars[i], "value", event.hp[i], _time(0.25))
		tween.tween_property(_energy_bars[i], "value", event.energy[i], _time(0.25))
		_hp_labels[i].text = str(event.hp[i])
	_tween().tween_property(_hype_bar, "value", event.hype, _time(0.3))


func _hit_reaction(defender: AnimatedSprite2D, target: int, direction: float, strength: float) -> void:
	var flash: ShaderMaterial = defender.material as ShaderMaterial
	flash.set_shader_parameter(&"flash", 1.0)
	var fade: Tween = _tween()
	fade.tween_method(func(amount: float) -> void: flash.set_shader_parameter(&"flash", amount), 1.0, 0.0, _time(0.22))
	var knock: Tween = _tween()
	knock.tween_property(defender, "position:x", _home[target].x + direction * KNOCKBACK * strength, _time(0.06))
	knock.tween_property(defender, "position:x", _home[target].x, _time(0.2))


func _burst(at: Vector2, amount: int) -> void:
	_sparks.position = at
	_sparks.amount = amount
	_sparks.restart()
	_sparks.emitting = true


func _float_text(text: String, at: Vector2, color: Color, big: bool) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 32 if big else 16)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", COLOR_OUTLINE)
	label.add_theme_constant_override("outline_size", 4)
	_float_layer.add_child(label)
	label.position = at - Vector2(label.get_minimum_size().x / 2.0, 0.0)
	var rise: Tween = create_tween().set_parallel()
	rise.tween_property(label, "position:y", label.position.y - (34.0 if big else 24.0), 0.7)
	rise.tween_property(label, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	rise.chain().tween_callback(label.queue_free)


func _show_banner(text: String, color: Color) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.modulate.a = 0.0
	_banner.show()
	_tween().tween_property(_banner, "modulate:a", 1.0, _time(0.15))


func _say(text: String) -> void:
	_commentary.text = text


func _shake(strength: float) -> void:
	var tween: Tween = _tween()
	for n: int in 5:
		var offset: Vector2 = Vector2(randf_range(-strength, strength), randf_range(-strength, strength)).round()
		tween.tween_property(_world, "position", offset, 0.03)
	tween.tween_property(_world, "position", Vector2.ZERO, 0.03)


func _start_crowd_bob() -> void:
	var near: Tween = create_tween().set_loops()
	near.tween_property(_crowd_near, "position:y", CROWD_NEAR_Y + 1.0, 0.0).set_delay(0.45)
	near.tween_property(_crowd_near, "position:y", CROWD_NEAR_Y, 0.0).set_delay(0.45)
	var far: Tween = create_tween().set_loops()
	far.tween_property(_crowd_far, "position:y", CROWD_FAR_Y + 1.0, 0.0).set_delay(0.6)
	far.tween_property(_crowd_far, "position:y", CROWD_FAR_Y, 0.0).set_delay(0.6)


func _crowd_jump() -> void:
	var jump: Tween = create_tween()
	jump.tween_property(_crowd_near, "offset:y", -4.0, 0.08)
	jump.tween_property(_crowd_near, "offset:y", 0.0, 0.14)
	var jump_far: Tween = create_tween()
	jump_far.tween_property(_crowd_far, "offset:y", -3.0, 0.1)
	jump_far.tween_property(_crowd_far, "offset:y", 0.0, 0.16)


# --- Buttons ---


func _on_speed_pressed() -> void:
	_speed_index = (_speed_index + 1) % SPEEDS.size()
	_speed_button.text = "Speed %dx" % roundi(SPEEDS[_speed_index])


func _on_skip_pressed() -> void:
	_skipping = true
	_finish()


func _on_back_pressed() -> void:
	Audio.stop_ambience()
	GameState.current_bout = null
	get_tree().change_scene_to_file(FIGHT_CARD_SCENE)
