extends Control
## Fight night: pick a bout, send one of your dogs to the face-off, place a bet, go to the arena.

const ARENA_SCENE: String = "res://scenes/arena.tscn"
const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const WIN_COLOR: Color = Color("8fd98a")
const LOSS_COLOR: Color = Color("ff8c66")
const DECLINED_COLOR: Color = Color("9d99ad")
const SPRITE_SCALE: int = 2
const FLOOR_MARGIN: int = 8
## How far in from each side of the stage the two dogs stand.
const CORNER_INSET: float = 0.26

var _bout: Bout
var _dog: DogData
var _bet: int = 0
var _eligible: Array[DogData] = []
var _bet_buttons: Dictionary[int, Button] = {}

@onready var _bout_list: ItemList = %BoutList
@onready var _night_label: Label = %NightLabel
@onready var _stage: Control = %Stage
@onready var _left_sprite: AnimatedSprite2D = %LeftSprite
@onready var _right_sprite: AnimatedSprite2D = %RightSprite
@onready var _left_name: Label = %LeftName
@onready var _right_name: Label = %RightName
@onready var _left_sub: Label = %LeftSub
@onready var _right_sub: Label = %RightSub
@onready var _purse_label: Label = %PurseLabel
@onready var _vs_label: Label = %VsLabel
@onready var _message_label: Label = %MessageLabel
@onready var _hp_row: TapeRow = %HpRow
@onready var _damage_row: TapeRow = %DamageRow
@onready var _stamina_row: TapeRow = %StaminaRow
@onready var _speed_row: TapeRow = %SpeedRow
@onready var _dog_list: ItemList = %DogList
@onready var _odds_label: Label = %OddsLabel
@onready var _result_label: Label = %ResultLabel
@onready var _fight_button: Button = %FightButton
@onready var _decline_button: Button = %DeclineButton
@onready var _end_button: Button = %EndButton


func _ready() -> void:
	Audio.play_music(&"fight")
	_bet_buttons = {0: %Bet0Button, 50: %Bet50Button, 100: %Bet100Button, 250: %Bet250Button}
	for amount: int in _bet_buttons:
		_bet_buttons[amount].pressed.connect(_on_bet_pressed.bind(amount))
	_bout_list.item_selected.connect(_on_bout_selected)
	_dog_list.item_selected.connect(_on_dog_selected)
	_fight_button.pressed.connect(_on_fight_pressed)
	_decline_button.pressed.connect(_on_decline_pressed)
	_end_button.pressed.connect(_on_end_pressed)
	_stage.resized.connect(_place_fighters)
	_place_fighters()
	_refresh_night()
	_fill_bouts()
	var first: int = 0
	for i: int in GameState.bouts.size():
		if GameState.bouts[i].is_open():
			first = i
			break
	if not GameState.bouts.is_empty():
		_bout_list.select(first)
		_on_bout_selected(first)
	else:
		_show_no_bouts()


func _refresh_night() -> void:
	var net: int = 0
	var fought: int = 0
	for bout: Bout in GameState.bouts:
		if bout.is_done():
			fought += 1
			net += bout.net_money()
	_night_label.text = "Fought %d of %d\nTonight: %s$%d" % [fought, GameState.bouts.size(), "+" if net >= 0 else "-", absi(net)]
	_end_button.text = "End the night" if GameState.bouts_left() == 0 else "Skip the rest"


func _fill_bouts() -> void:
	_bout_list.clear()
	for bout: Bout in GameState.bouts:
		var line: String = "%s  %s" % [BreedData.WEIGHT_CLASS_SHORT[bout.weight_class], bout.opponent.name]
		if bout.is_done():
			line += "  WON" if bout.player_won() else "  LOST"
		elif bout.declined:
			line += "  OFF"
		elif bout.grudge:
			line += "  GRUDGE"
		var index: int = _bout_list.add_item(line, DogSprites.portrait_for(bout.opponent.breed))
		if bout.is_done():
			_bout_list.set_item_custom_fg_color(index, WIN_COLOR if bout.player_won() else LOSS_COLOR)
		elif bout.declined:
			_bout_list.set_item_custom_fg_color(index, DECLINED_COLOR)


## Stands both dogs on the canvas, facing each other.
func _place_fighters() -> void:
	var floor_y: float = _stage.size.y - FLOOR_MARGIN
	var paws_below_centre: float = (DogSprites.FEET_Y - DogSprites.FRAME.y / 2.0) * SPRITE_SCALE
	_left_sprite.position = Vector2(roundf(_stage.size.x * CORNER_INSET), floor_y - paws_below_centre)
	_right_sprite.position = Vector2(roundf(_stage.size.x * (1.0 - CORNER_INSET)), floor_y - paws_below_centre)


func _show_no_bouts() -> void:
	_dog_list.clear()
	_left_sprite.hide()
	_right_sprite.hide()
	_vs_label.hide()
	_left_name.text = ""
	_right_name.text = ""
	_left_sub.text = ""
	_right_sub.text = ""
	_purse_label.text = "NO BOUTS TONIGHT"
	_message_label.text = "None of your dogs has a weight class on the card."
	for row: TapeRow in [_hp_row, _damage_row, _stamina_row, _speed_row]:
		row.clear()
	_odds_label.text = ""
	_result_label.text = ""
	_fight_button.disabled = true
	_decline_button.disabled = true
	for amount: int in _bet_buttons:
		_bet_buttons[amount].disabled = true


func _on_bout_selected(index: int) -> void:
	_bout = GameState.bouts[index]
	var foe: DogData = _bout.opponent
	_right_sprite.sprite_frames = DogSprites.frames_for(foe.breed)
	_right_sprite.play(&"idle")
	_right_sprite.show()
	_right_name.text = foe.name
	_right_sub.text = "Lv %d  %s\n%s  %s" % [foe.level, foe.breed_name(), foe.record_text(), _bout.opponent_kennel]
	_purse_label.text = "%s  PURSE $%d%s" % [
		BreedData.WEIGHT_CLASS_NAMES[_bout.weight_class].to_upper(),
		roundi(FightRewards.PURSE_WIN[_bout.weight_class] * _bout.purse_multiplier),
		"  GRUDGE" if _bout.grudge else "",
	]
	_dog_list.clear()
	_dog = null
	if _bout.is_done():
		_eligible = [_bout.player_dog]
	elif _bout.declined:
		_eligible = []
	else:
		_eligible = GameState.eligible_dogs(_bout)
	for dog: DogData in _eligible:
		_dog_list.add_item("%s\nOVR %d" % [dog.name, dog.overall_rating()], DogSprites.portrait_for(dog.breed))
	if not _eligible.is_empty():
		_dog_list.select(0)
		_on_dog_selected(0)
	else:
		_refresh_corner()


func _on_dog_selected(index: int) -> void:
	_dog = _eligible[index]
	if _bout.is_open():
		_bet = mini(_bet, maxi(GameState.money, 0))
		GameState.enter_bout(_bout, _dog, _bet)
	_refresh_corner()


func _on_bet_pressed(amount: int) -> void:
	_bet = amount
	if _bout != null and _dog != null and _bout.is_open():
		_bout.bet = amount
	_refresh_corner()


func _refresh_corner() -> void:
	var done: bool = _bout != null and _bout.is_done()
	for amount: int in _bet_buttons:
		var button: Button = _bet_buttons[amount]
		button.set_pressed_no_signal(amount == (_bout.bet if done else _bet))
		button.disabled = done or _dog == null or amount > maxi(GameState.money, 0)
	_fight_button.disabled = done or _dog == null
	_decline_button.disabled = not _bout.is_open()
	var foe: DogData = _bout.opponent
	_vs_label.visible = _dog != null
	_left_sprite.visible = _dog != null
	if _dog == null:
		_left_name.text = "No fighter"
		_left_sub.text = ""
		if _bout.declined:
			_message_label.text = "You turned this one down.\n%s goes home without a fight." % foe.name
		elif _bout.required_dog != null:
			_message_label.text = "This is %s's grudge match.\nHe is not fit to fight tonight." % _bout.required_dog.name
		else:
			_message_label.text = "No fit dog in this class.\nDogs need %d%% condition to fight." % GameState.MIN_FIGHT_CONDITION
		_hp_row.set_values(0, foe.current_hp())
		_damage_row.set_values(0, foe.damage)
		_stamina_row.set_values(0, foe.stamina)
		_speed_row.set_values(0, foe.speed)
		_odds_label.text = ""
		_result_label.text = ""
		return
	_message_label.text = ""
	_left_sprite.sprite_frames = DogSprites.frames_for(_dog.breed)
	_left_sprite.play(&"idle")
	_left_name.text = _dog.name
	_left_sub.text = "Lv %d  %s\n%s  Condition %d%%" % [_dog.level, _dog.breed_name(), _dog.record_text(), _dog.health]
	_hp_row.set_values(_dog.current_hp(), foe.current_hp())
	_damage_row.set_values(_dog.damage, foe.damage)
	_stamina_row.set_values(_dog.stamina, foe.stamina)
	_speed_row.set_values(_dog.speed, foe.speed)
	_odds_label.visible = not done
	if done:
		var result: FightResult = _bout.result
		var how: String = "by knockout in %s" % result.duration_text() if result.knockout else "on points"
		_result_label.text = "%s %s\nPurse $%d   Bet %s$%d   XP +%d" % [
			"WON" if _bout.player_won() else "LOST", how, _bout.purse_won,
			"+" if _bout.bet_return >= _bout.bet else "-", absi(_bout.bet_return - _bout.bet), _bout.xp_gained,
		]
		_result_label.theme_type_variation = &"GoodLabel" if _bout.player_won() else &"BadLabel"
		_left_sprite.play(&"cheer" if _bout.player_won() else &"lie")
		_right_sprite.play(&"lie" if _bout.player_won() else &"cheer")
	else:
		_result_label.text = ""
		var pays: String = "" if _bet == 0 else "   $%d pays $%d" % [_bet, FightRewards.payout(_bet, _bout.odds)]
		var tip: String = "  (Sal's tip)" if GameState.odds_boost > 1.0 else ""
		_odds_label.text = "Bookie odds x%.2f%s%s" % [_bout.odds, tip, pays]


func _on_fight_pressed() -> void:
	if _bout == null or _dog == null or not _bout.is_open():
		return
	_bout.bet = clampi(_bet, 0, maxi(GameState.money, 0))
	# The arena runs the fight live; GameState applies the result when it ends.
	GameState.current_bout = _bout
	get_tree().change_scene_to_file(ARENA_SCENE)


func _on_decline_pressed() -> void:
	if _bout == null or not GameState.decline_bout(_bout):
		return
	var index: int = GameState.bouts.find(_bout)
	_fill_bouts()
	_refresh_night()
	_bout_list.select(index)
	_on_bout_selected(index)


func _on_end_pressed() -> void:
	Audio.stop_ambience()
	GameState.finish_fight_card()
	get_tree().change_scene_to_file(KENNEL_SCENE)
