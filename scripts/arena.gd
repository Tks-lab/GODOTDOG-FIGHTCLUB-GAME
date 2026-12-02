extends Control
## The arena: runs a fight live, in real time.
## All the rules are in FightSim. This scene steps it every frame, draws what the two
## dogs are doing and passes on your shouts from the corner. GameState puts the dogs on
## the floor (start_bout) and applies the outcome when it ends (finish_bout).

## Walk in through the gates, bark at each other, fight, celebrate, result panel.
enum Phase { ENTRANCE, FACE_OFF, FIGHT, OUTRO, DONE }

const FIGHT_CARD_SCENE: String = "res://scenes/fight_card.tscn"
## Where FightSim's floor sits on screen: its left end, on the line through the middle
## of the pit. A dog's paws are at FLOOR_ORIGIN + its sim position.
## Keep in step with the pit in tools/generate_arena_art.gd.
const FLOOR_ORIGIN: Vector2 = Vector2(100.0, 267.0)
## Draw order inside the world: the dog nearer the front goes over the other one.
const Z_FAR_DOG: int = 2
const Z_NEAR_DOG: int = 3
const SPRITE_SCALE: int = 2
const SPEEDS: Array[float] = [1.0, 2.0, 4.0]
## Where the dogs wait outside the gates, off screen.
const ENTRANCE_X: Array[float] = [-48.0, 688.0]
const ENTRANCE_PACE: float = 150.0
const FACE_OFF_TIME: float = 0.9
const OUTRO_TIME: float = 1.8
const WALK_HOLD: float = 0.18
const DODGE_HOP: float = 7.0
const TAG_OFFSET: Vector2 = Vector2(-50.0, -92.0)
const IMPACT_HEIGHT: float = 58.0
const HEAD_HEIGHT: float = 84.0
const HP_BAR_PACE: float = 1.2
const HYPE_BAR_PACE: float = 60.0
const LOW_TIME: int = 10
const CROWD_FAR_Y: float = 132.0
const CROWD_NEAR_Y: float = 158.0
const SHOUT_AT: Vector2 = Vector2(70.0, 316.0)

const COLOR_GOLD: Color = Color("fac84b")
const COLOR_HIT: Color = Color("f6f5ef")
const COLOR_MISS: Color = Color("9d99ad")
const COLOR_BLOCK: Color = Color("6fa3e8")
const COLOR_GOOD: Color = Color("8fd98a")
const COLOR_BAD: Color = Color("ff7366")
const COLOR_OUTLINE: Color = Color("0d0c12")

const STANCE_WORDS: Dictionary[FightSim.Stance, String] = {
	FightSim.Stance.AUTO: "",
	FightSim.Stance.PRESS: "PRESSING",
	FightSim.Stance.STEADY: "STEADY",
	FightSim.Stance.GUARD: "COVERING UP",
}
const SHOUTS: Dictionary[FightSim.Stance, String] = {
	FightSim.Stance.AUTO: "YOUR CALL!",
	FightSim.Stance.PRESS: "PRESS!",
	FightSim.Stance.STEADY: "STEADY!",
	FightSim.Stance.GUARD: "COVER UP!",
}
const HIT_LINES: Array[String] = ["%s connects.", "%s gets through.", "%s lands a clean one.", "%s finds the gap."]
const MISS_LINES: Array[String] = ["%s slips out of the way.", "%s hops clear.", "%s is not there any more."]
const BLOCK_LINES: Array[String] = ["%s blocks most of it.", "%s takes it on the guard."]

var _bout: Bout
## False when the scene runs on its own, with made-up dogs and nothing at stake.
var _from_card: bool = false
var _sim: FightSim
var _dogs: Array[DogData] = []
var _phase: Phase = Phase.ENTRANCE
var _phase_time: float = 0.0
var _speed_index: int = 0
var _lift: float = 0.0
var _feet: Array[Vector2] = [Vector2(ENTRANCE_X[0], FLOOR_ORIGIN.y), Vector2(ENTRANCE_X[1], FLOOR_ORIGIN.y)]
var _hop: Array[float] = [0.0, 0.0]
var _walk_hold: Array[float] = [0.0, 0.0]
var _shown_hp: Array[float] = [0.0, 0.0]
var _was_cornered: Array[bool] = [false, false]
var _order_pending: bool = false
var _paused: bool = false
var _crowd_tweens: Array[Tween] = []
var _banner_tween: Tween
var _sprites: Array[AnimatedSprite2D] = []
var _shadows: Array[Sprite2D] = []
var _tags: Array[Control] = []
var _tag_bars: Array[ProgressBar] = []
var _hp_bars: Array[ProgressBar] = []
var _energy_bars: Array[ProgressBar] = []
var _hp_labels: Array[Label] = []
var _stance_labels: Array[Label] = []
var _order_buttons: Dictionary[FightSim.Stance, Button] = {}

@onready var _world: Node2D = %World
@onready var _crowd_far: Sprite2D = %CrowdFar
@onready var _crowd_near: Sprite2D = %CrowdNear
@onready var _sparks: CPUParticles2D = %HitSparks
@onready var _float_layer: Control = %FloatLayer
@onready var _clock_label: Label = %ClockLabel
@onready var _hype_bar: ProgressBar = %HypeBar
@onready var _banner: Label = %Banner
@onready var _commentary: Label = %Commentary
@onready var _corner_box: Control = %CornerBox
@onready var _pause_button: Button = %PauseButton
@onready var _pause_panel: Control = %PausePanel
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
	if _bout != null:
		_sim = GameState.start_bout(_bout)
	_from_card = _sim != null
	if not _from_card:
		_start_demo()
	_dogs = [_bout.player_dog, _bout.opponent]
	_sprites = [%FighterLeft, %FighterRight]
	_shadows = [%ShadowLeft, %ShadowRight]
	_tags = [%TagLeft, %TagRight]
	_tag_bars = [%TagLeftHp, %TagRightHp]
	_hp_bars = [%LeftHp, %RightHp]
	_energy_bars = [%LeftEnergy, %RightEnergy]
	_hp_labels = [%LeftHpLabel, %RightHpLabel]
	_stance_labels = [%LeftStance, %RightStance]
	_order_buttons = {
		FightSim.Stance.PRESS: %PressButton,
		FightSim.Stance.STEADY: %SteadyButton,
		FightSim.Stance.GUARD: %GuardButton,
	}
	_lift = (DogSprites.FEET_Y - DogSprites.FRAME.y / 2.0) * SPRITE_SCALE
	var names: Array[Label] = [%LeftName, %RightName]
	var tag_names: Array[Label] = [%TagLeftName, %TagRightName]
	for i: int in 2:
		_sprites[i].sprite_frames = DogSprites.frames_for(_dogs[i].breed)
		_sprites[i].play(&"walk")
		names[i].text = "%s  Lv %d %s" % [_dogs[i].name, _dogs[i].level, _dogs[i].breed_name()]
		tag_names[i].text = _dogs[i].name
		_shown_hp[i] = float(_sim.hp[i])
		for bar: ProgressBar in [_hp_bars[i], _tag_bars[i]]:
			bar.max_value = _dogs[i].max_hp
			bar.value = _sim.hp[i]
		_energy_bars[i].max_value = FightSim.ENERGY_MAX
	_hype_bar.max_value = FightSim.HYPE_MAX
	_hype_bar.value = 0.0
	_banner.hide()
	_result_panel.hide()
	for stance: FightSim.Stance in _order_buttons:
		_order_buttons[stance].toggled.connect(_on_order_toggled)
	_pause_button.toggled.connect(_set_paused)
	_speed_button.pressed.connect(_on_speed_pressed)
	_skip_button.pressed.connect(_on_skip_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	_start_crowd_bob()
	_say("In the blue corner, %s. In the red corner, %s of %s." % [_dogs[0].name, _dogs[1].name, _bout.opponent_kennel])
	_place_fighters()
	_update_hud(0.0)


## Lets the scene run on its own (from the editor or a screenshot script).
func _start_demo() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	_bout = Bout.new()
	_bout.weight_class = BreedData.WeightClass.HEAVYWEIGHT
	_bout.player_dog = DogFactory.create(BreedCatalog.by_id(&"rottweiler"), "Brick", rng)
	_bout.opponent = DogFactory.create(BreedCatalog.by_id(&"doberman"), "Riot", rng)
	_bout.opponent_kennel = "Rust Yard"
	_sim = FightSim.start(_bout.player_dog, _bout.opponent, rng)


func _process(delta: float) -> void:
	if _paused:
		return
	var step: float = delta * SPEEDS[_speed_index]
	_phase_time += step
	match _phase:
		Phase.ENTRANCE:
			_walk_in(step)
		Phase.FACE_OFF:
			if _phase_time >= FACE_OFF_TIME:
				_ring_bell()
		Phase.FIGHT:
			_run_fight(step)
		Phase.OUTRO:
			if _phase_time >= OUTRO_TIME:
				_show_result()
		_:
			pass
	_place_fighters()
	_update_hud(delta)


func _enter_phase(phase: Phase) -> void:
	_phase = phase
	_phase_time = 0.0


# --- The fight, start to finish ---


## Both dogs come down their runways and through the gates to their marks.
func _walk_in(step: float) -> void:
	var arrived: int = 0
	for i: int in 2:
		var mark: Vector2 = FLOOR_ORIGIN + _sim.pos[i]
		_feet[i] = _feet[i].move_toward(mark, ENTRANCE_PACE * step)
		_loop(_sprites[i], &"walk")
		if _feet[i].is_equal_approx(mark):
			arrived += 1
	if arrived < 2:
		return
	_enter_phase(Phase.FACE_OFF)
	for sprite: AnimatedSprite2D in _sprites:
		_loop(sprite, &"bark")
	Audio.play(&"bark")
	_say("%s  vs  %s" % [_dogs[0].name, _dogs[1].name])


func _ring_bell() -> void:
	_enter_phase(Phase.FIGHT)
	Audio.play(&"bell")
	_show_banner("FIGHT!", COLOR_GOLD, 0.7)
	_say("There's the bell!")


func _run_fight(step: float) -> void:
	for event: FightEvent in _sim.advance(step):
		_show_event(event)
	if _phase != Phase.FIGHT:
		return
	for i: int in 2:
		_pose_fighter(i, step)
		var cornered: bool = _sim.is_cornered(i)
		if cornered and not _was_cornered[i]:
			_say("%s is backed up against the wall!" % _dogs[i].name)
		_was_cornered[i] = cornered
	if _order_pending and _sim.obey_delay(0) <= 0.0 and _sim.stance[0] == _sim.orders[0]:
		_order_pending = false
		_float_text("!", _feet[0] - Vector2(0.0, HEAD_HEIGHT + 16.0), COLOR_GOLD, true)


## Hands the outcome to the game. Nothing is won or lost before this.
func _apply_result() -> void:
	if _bout.is_done():
		return
	if _from_card:
		GameState.finish_bout(_bout, _sim.result)
		return
	_bout.result = _sim.result
	_bout.purse_won = FightRewards.purse(_bout.weight_class, _bout.player_won(), _sim.result.hype, _bout.opponent.level)
	_bout.xp_gained = FightRewards.xp_for(_bout.player_won(), _sim.result.knockout)


# --- Drawing the dogs ---


func _place_fighters() -> void:
	for i: int in 2:
		if _phase != Phase.ENTRANCE:
			_feet[i] = FLOOR_ORIGIN + _sim.drawn_pos(i)
		var feet: Vector2 = _feet[i].round()
		_sprites[i].position = feet - Vector2(0.0, _lift + _hop[i])
		# The sheets face left; a dog looking right is flipped.
		_sprites[i].flip_h = _sim.facing[i] > 0.0
		_shadows[i].position = feet
		_tags[i].position = feet + TAG_OFFSET
	# Whoever stands nearer the front of the pit is drawn over the other.
	var left_in_front: bool = _feet[0].y > _feet[1].y + 0.5
	var right_in_front: bool = _feet[1].y > _feet[0].y + 0.5
	if left_in_front or right_in_front:
		_sprites[0].z_index = Z_NEAR_DOG if left_in_front else Z_FAR_DOG
		_sprites[1].z_index = Z_NEAR_DOG if right_in_front else Z_FAR_DOG


## Picks the animation that matches what the sim says a dog is doing right now.
func _pose_fighter(i: int, step: float) -> void:
	var sprite: AnimatedSprite2D = _sprites[i]
	var progress: float = _sim.state_progress(i)
	_hop[i] = 0.0
	match _sim.state[i]:
		FightSim.State.WINDUP:
			# Attack frames: 0-1 rear up, 2-4 lunge, 5-7 land.
			_hold_frame(sprite, &"attack", mini(1, int(progress * 2.0)))
		FightSim.State.STRIKE:
			_hold_frame(sprite, &"attack", mini(4, 2 + int(progress * 3.0)))
		FightSim.State.RECOVER:
			if progress < 0.6:
				_hold_frame(sprite, &"attack", mini(7, 5 + int(progress / 0.6 * 3.0)))
			else:
				_loop(sprite, &"idle")
		FightSim.State.DODGE:
			_loop(sprite, &"run")
			_hop[i] = roundf(sin(progress * PI) * DODGE_HOP)
		FightSim.State.BLOCK:
			_loop(sprite, &"upright")
		FightSim.State.STAGGER:
			_hold_frame(sprite, &"idle", 0)
		FightSim.State.DOWN:
			_loop(sprite, &"lie")
		FightSim.State.OUT:
			_loop(sprite, &"sleep")
		_:
			if _sim.pos[i].distance_squared_to(_sim.prev_pos[i]) > 0.0001:
				_walk_hold[i] = WALK_HOLD
			else:
				_walk_hold[i] = maxf(0.0, _walk_hold[i] - step)
			if _walk_hold[i] > 0.0:
				_loop(sprite, &"walk")
			elif _sim.stance[i] == FightSim.Stance.GUARD:
				_loop(sprite, &"upright")
			else:
				_loop(sprite, &"idle")


func _loop(sprite: AnimatedSprite2D, anim: StringName) -> void:
	sprite.speed_scale = SPEEDS[_speed_index]
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)


func _hold_frame(sprite: AnimatedSprite2D, anim: StringName, frame: int) -> void:
	if sprite.animation != anim:
		sprite.animation = anim
	sprite.pause()
	sprite.frame = clampi(frame, 0, sprite.sprite_frames.get_frame_count(anim) - 1)


func _final_poses() -> void:
	var winner: int = _sim.result.winner
	for i: int in 2:
		_hop[i] = 0.0
		(_sprites[i].material as ShaderMaterial).set_shader_parameter(&"flash", 0.0)
	_loop(_sprites[winner], &"cheer")
	_loop(_sprites[1 - winner], &"sleep" if _sim.result.knockout else &"sit")


# --- What happened ---


func _show_event(event: FightEvent) -> void:
	match event.kind:
		FightEvent.Kind.ATTACK:
			_show_attack(event)
		FightEvent.Kind.KNOCKDOWN:
			_show_knockdown(event)
		FightEvent.Kind.SECOND_WIND:
			_show_second_wind(event)
		FightEvent.Kind.KNOCKOUT, FightEvent.Kind.DECISION:
			_show_finish(event)
		_:
			pass


func _show_attack(event: FightEvent) -> void:
	var actor: int = event.actor
	var target: int = event.target()
	var impact: Vector2 = FLOOR_ORIGIN + _sim.pos[target] + Vector2(_sim.facing[target] * 26.0, -IMPACT_HEIGHT)
	match event.outcome:
		FightEvent.Outcome.MISS:
			_float_text("MISS", impact, COLOR_MISS, false)
			_say((MISS_LINES.pick_random() as String) % _dogs[target].name)
			Audio.play(&"miss")
		FightEvent.Outcome.BLOCK:
			_flash(target)
			_float_text("BLOCK  %d" % event.damage, impact, COLOR_BLOCK, false)
			_say((BLOCK_LINES.pick_random() as String) % _dogs[target].name)
			Audio.play(&"block")
		FightEvent.Outcome.CRIT:
			_flash(target)
			_burst(impact, 22)
			_float_text("%d!" % event.damage, impact, COLOR_GOLD, true)
			_say("%s lands a huge one on %s!" % [_dogs[actor].name, _dogs[target].name])
			_shake(5.0)
			_crowd_jump()
			Audio.play(&"crit")
			Audio.play(&"growl")
		_:
			_flash(target)
			_burst(impact, 10)
			_float_text(str(event.damage), impact, COLOR_HIT, false)
			if event.follow_up:
				_say("%s follows up with a quick second bite." % _dogs[actor].name)
			else:
				_say((HIT_LINES.pick_random() as String) % _dogs[actor].name)
			Audio.play(&"hit")


func _show_knockdown(event: FightEvent) -> void:
	_show_banner("DOWN!", COLOR_BAD, 1.0)
	_say("%s is down! Can he get back up?" % _dogs[event.actor].name)
	_shake(4.0)
	_crowd_jump()
	Audio.play(&"cheer")


func _show_second_wind(event: FightEvent) -> void:
	var actor: int = event.actor
	_float_text("SECOND WIND!", FLOOR_ORIGIN + _sim.pos[actor] - Vector2(0.0, HEAD_HEIGHT), COLOR_GOOD, true)
	_say("%s refuses to stay down!" % _dogs[actor].name)
	_crowd_jump()
	Audio.play(&"cheer")
	Audio.play(&"bark")


func _show_finish(event: FightEvent) -> void:
	var winner: int = event.actor
	var loser: int = 1 - winner
	_apply_result()
	_enter_phase(Phase.OUTRO)
	_final_poses()
	if event.kind == FightEvent.Kind.KNOCKOUT:
		_show_banner("KNOCKOUT!", COLOR_GOLD, 0.0)
		_say("%s is out cold. %s wins!" % [_dogs[loser].name, _dogs[winner].name])
		_shake(4.0)
	else:
		_show_banner("TIME!", COLOR_GOLD, 0.0)
		_say("That's the bell. The judges give it to %s." % _dogs[winner].name)
	_crowd_jump()
	Audio.play(&"bell")
	Audio.play(&"cheer")


func _show_result() -> void:
	_enter_phase(Phase.DONE)
	var result: FightResult = _sim.result
	_final_poses()
	_banner.hide()
	_world.position = Vector2.ZERO
	for i: int in 2:
		_shown_hp[i] = float(result.final_hp[i])
	_hype_bar.value = result.hype
	var won: bool = _bout.player_won()
	_result_title.text = "VICTORY" if won else "DEFEAT"
	_result_title.add_theme_color_override("font_color", COLOR_GOLD if won else COLOR_BAD)
	var lines: Array[String] = []
	var winner_name: String = _dogs[result.winner].name
	if result.knockout:
		lines.append("%s wins by knockout in %s" % [winner_name, result.duration_text()])
	else:
		lines.append("%s wins on points at the bell" % winner_name)
	lines.append("Purse  +$%d   (crowd hype %d%%)" % [_bout.purse_won, roundi(result.hype)])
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
	_set_paused(false)
	_pause_button.hide()
	_corner_box.hide()
	_speed_button.hide()
	_skip_button.hide()
	_back_button.grab_focus()


# --- HUD and effects ---


func _update_hud(delta: float) -> void:
	for i: int in 2:
		_shown_hp[i] = move_toward(_shown_hp[i], float(_sim.hp[i]), _dogs[i].max_hp * HP_BAR_PACE * delta)
		_hp_bars[i].value = _shown_hp[i]
		_tag_bars[i].value = _shown_hp[i]
		_hp_labels[i].text = str(_sim.hp[i])
		_energy_bars[i].value = _sim.energy[i]
		_stance_labels[i].text = _stance_word(i)
	_hype_bar.value = move_toward(_hype_bar.value, minf(_sim.hype, FightSim.HYPE_MAX), HYPE_BAR_PACE * delta)
	var left: int = ceili(_sim.seconds_left())
	_clock_label.text = "TIME %02d" % left
	_clock_label.theme_type_variation = &"BadLabel" if left <= LOW_TIME and not _sim.finished else &"GoldLabel"


func _stance_word(i: int) -> String:
	if _phase < Phase.FIGHT:
		return ""
	if _sim.finished:
		return "WINNER" if _sim.result.winner == i else ""
	match _sim.state[i]:
		FightSim.State.DOWN:
			return "DOWN"
		FightSim.State.OUT:
			return "OUT"
		_:
			return STANCE_WORDS[_sim.stance[i]]


func _flash(index: int) -> void:
	var flash: ShaderMaterial = _sprites[index].material as ShaderMaterial
	var fade: Tween = create_tween()
	fade.tween_method(func(amount: float) -> void: flash.set_shader_parameter(&"flash", amount), 1.0, 0.0, 0.22)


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
	label.position = (at - Vector2(label.get_minimum_size().x / 2.0, 0.0)).round()
	var rise: Tween = create_tween().set_parallel()
	rise.tween_property(label, "position:y", label.position.y - (34.0 if big else 24.0), 0.7)
	rise.tween_property(label, "modulate:a", 0.0, 0.7).set_ease(Tween.EASE_IN)
	rise.chain().tween_callback(label.queue_free)


## Shows a banner; with `hold` above zero it fades again after that many seconds.
func _show_banner(text: String, color: Color, hold: float) -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner.modulate.a = 0.0
	_banner.show()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.12)
	if hold > 0.0:
		_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.2).set_delay(hold)
		_banner_tween.tween_callback(_banner.hide)


func _say(text: String) -> void:
	_commentary.text = text


func _shake(strength: float) -> void:
	var tween: Tween = create_tween()
	for n: int in 5:
		var offset: Vector2 = Vector2(randf_range(-strength, strength), randf_range(-strength, strength)).round()
		tween.tween_property(_world, "position", offset, 0.03)
	tween.tween_property(_world, "position", Vector2.ZERO, 0.03)


func _start_crowd_bob() -> void:
	_crowd_tweens.clear()
	var near: Tween = create_tween().set_loops()
	near.tween_property(_crowd_near, "position:y", CROWD_NEAR_Y + 1.0, 0.0).set_delay(0.45)
	near.tween_property(_crowd_near, "position:y", CROWD_NEAR_Y, 0.0).set_delay(0.45)
	var far: Tween = create_tween().set_loops()
	far.tween_property(_crowd_far, "position:y", CROWD_FAR_Y + 1.0, 0.0).set_delay(0.6)
	far.tween_property(_crowd_far, "position:y", CROWD_FAR_Y, 0.0).set_delay(0.6)
	_crowd_tweens = [near, far]


func _crowd_jump() -> void:
	var jump: Tween = create_tween()
	jump.tween_property(_crowd_near, "offset:y", -4.0, 0.08)
	jump.tween_property(_crowd_near, "offset:y", 0.0, 0.14)
	var jump_far: Tween = create_tween()
	jump_far.tween_property(_crowd_far, "offset:y", -3.0, 0.1)
	jump_far.tween_property(_crowd_far, "offset:y", 0.0, 0.16)


# --- Buttons ---


## The three shout buttons share a group; none pressed means the dog decides.
func _on_order_toggled(_pressed: bool) -> void:
	_send_order.call_deferred()


func _send_order() -> void:
	if _sim.finished:
		return
	var wanted: FightSim.Stance = FightSim.Stance.AUTO
	for stance: FightSim.Stance in _order_buttons:
		if _order_buttons[stance].button_pressed:
			wanted = stance
	if wanted == _sim.orders[0]:
		return
	_sim.order(0, wanted)
	_float_text(SHOUTS[wanted], SHOUT_AT, COLOR_BLOCK, false)
	_order_pending = wanted != FightSim.Stance.AUTO
	var delay: float = _sim.obey_delay(0)
	if wanted == FightSim.Stance.AUTO:
		_say("You leave it to %s." % _dogs[0].name)
	elif delay < 0.5:
		_say("%s is on it at once." % _dogs[0].name)
	elif delay < 0.9:
		_say("%s hears you." % _dogs[0].name)
	else:
		_say("%s takes a moment to listen." % _dogs[0].name)


## Freezes the fight where it stands. Shouts still get through; the dog acts on them when it carries on.
func _set_paused(paused: bool) -> void:
	_paused = paused and _phase != Phase.DONE
	_pause_button.set_pressed_no_signal(_paused)
	_pause_panel.visible = _paused
	for sprite: AnimatedSprite2D in _sprites:
		sprite.speed_scale = 0.0 if _paused else SPEEDS[_speed_index]
	_sparks.speed_scale = 0.0 if _paused else 1.0
	for tween: Tween in _crowd_tweens:
		if _paused:
			tween.pause()
		else:
			tween.play()


func _on_speed_pressed() -> void:
	_speed_index = (_speed_index + 1) % SPEEDS.size()
	_speed_button.text = "%dx" % roundi(SPEEDS[_speed_index])


func _on_skip_pressed() -> void:
	if _phase == Phase.DONE:
		return
	if not _sim.finished:
		_sim.run_to_end()
		var winner: String = _dogs[_sim.result.winner].name
		_say("%s wins by knockout." % winner if _sim.result.knockout else "%s takes it on points." % winner)
	_apply_result()
	_show_result()


func _on_back_pressed() -> void:
	Audio.stop_ambience()
	GameState.current_bout = null
	get_tree().change_scene_to_file(FIGHT_CARD_SCENE)
