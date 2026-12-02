extends Control
## Fight night: pick a bout, enter one of your dogs, place a bet, go to the arena.

const ARENA_SCENE: String = "res://scenes/arena.tscn"
const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const DEBT_COLOR: Color = Color("ff7366")
const MONEY_COLOR: Color = Color("8fd98a")
const WIN_COLOR: Color = Color("8fd98a")
const LOSS_COLOR: Color = Color("ff8c66")

var _bout: Bout
var _dog: DogData
var _bet: int = 0
var _eligible: Array[DogData] = []
var _bet_buttons: Dictionary[int, Button] = {}

@onready var _week_label: Label = %WeekLabel
@onready var _money_label: Label = %MoneyLabel
@onready var _heat_label: Label = %HeatLabel
@onready var _bout_list: ItemList = %BoutList
@onready var _night_label: Label = %NightLabel
@onready var _dog_list: ItemList = %DogList
@onready var _compare_label: Label = %CompareLabel
@onready var _odds_label: Label = %OddsLabel
@onready var _fight_button: Button = %FightButton
@onready var _result_label: Label = %ResultLabel
@onready var _kennel_label: Label = %KennelLabel
@onready var _opponent_card: DogCard = %OpponentCard
@onready var _end_button: Button = %EndButton


func _ready() -> void:
	Audio.play_music(&"fight")
	_bet_buttons = {0: %Bet0Button, 50: %Bet50Button, 100: %Bet100Button, 250: %Bet250Button}
	for amount: int in _bet_buttons:
		_bet_buttons[amount].pressed.connect(_on_bet_pressed.bind(amount))
	_bout_list.item_selected.connect(_on_bout_selected)
	_dog_list.item_selected.connect(_on_dog_selected)
	_fight_button.pressed.connect(_on_fight_pressed)
	_end_button.pressed.connect(_on_end_pressed)
	_week_label.text = "Week %d" % GameState.week
	_refresh_header()
	_fill_bouts()
	var first: int = 0
	for i: int in GameState.bouts.size():
		if not GameState.bouts[i].is_done():
			first = i
			break
	if not GameState.bouts.is_empty():
		_bout_list.select(first)
		_on_bout_selected(first)
	else:
		_show_no_bouts()


func _refresh_header() -> void:
	var money: int = GameState.money
	_money_label.text = "$%d" % money if money >= 0 else "-$%d" % absi(money)
	_money_label.add_theme_color_override("font_color", MONEY_COLOR if money >= 0 else DEBT_COLOR)
	_heat_label.text = "Heat %d%%" % roundi(GameState.police_heat)
	var net: int = 0
	var fought: int = 0
	for bout: Bout in GameState.bouts:
		if bout.is_done():
			fought += 1
			net += bout.net_money()
	_night_label.text = "Fought %d of %d\nTonight: %s$%d" % [fought, GameState.bouts.size(), "+" if net >= 0 else "-", absi(net)]
	_end_button.text = "End the night" if GameState.bouts_left() == 0 else "Skip the rest and end the night"


func _fill_bouts() -> void:
	_bout_list.clear()
	for bout: Bout in GameState.bouts:
		var line: String = "%s  %s" % [BreedData.WEIGHT_CLASS_SHORT[bout.weight_class], bout.opponent.name]
		if bout.grudge:
			line += "  GRUDGE"
		if bout.is_done():
			line += "  WON" if bout.player_won() else "  LOST"
		var index: int = _bout_list.add_item(line, DogSprites.portrait_for(bout.opponent.breed))
		if bout.is_done():
			_bout_list.set_item_custom_fg_color(index, WIN_COLOR if bout.player_won() else LOSS_COLOR)


func _show_no_bouts() -> void:
	_opponent_card.clear()
	_dog_list.clear()
	if GameState.fight_night_cancelled:
		_kennel_label.text = "Arena closed\nBy order of the police"
		_compare_label.text = "The doors are chained shut.\nThere is no fight card this week."
	else:
		_kennel_label.text = "No bouts tonight"
		_compare_label.text = "None of your dogs has a weight class on the card."
	_odds_label.text = ""
	_result_label.text = ""
	_fight_button.disabled = true


func _on_bout_selected(index: int) -> void:
	_bout = GameState.bouts[index]
	_opponent_card.show_dog(_bout.opponent)
	_kennel_label.text = "%s\n%s  Purse $%d%s" % [
		_bout.opponent_kennel,
		BreedData.WEIGHT_CLASS_NAMES[_bout.weight_class],
		roundi(FightRewards.PURSE_WIN[_bout.weight_class] * _bout.purse_multiplier),
		"  GRUDGE" if _bout.grudge else "",
	]
	_dog_list.clear()
	_dog = null
	if _bout.is_done():
		_eligible = [_bout.player_dog]
	else:
		_eligible = GameState.eligible_dogs(_bout)
	for dog: DogData in _eligible:
		_dog_list.add_item("%s  OVR %d  %d%%" % [dog.name, dog.overall_rating(), dog.health], DogSprites.portrait_for(dog.breed))
	if not _eligible.is_empty():
		_dog_list.select(0)
		_on_dog_selected(0)
	else:
		_refresh_corner()


func _on_dog_selected(index: int) -> void:
	_dog = _eligible[index]
	if not _bout.is_done():
		_bet = mini(_bet, maxi(GameState.money, 0))
		GameState.enter_bout(_bout, _dog, _bet)
	_refresh_corner()


func _on_bet_pressed(amount: int) -> void:
	_bet = amount
	if _bout != null and _dog != null and not _bout.is_done():
		_bout.bet = amount
	_refresh_corner()


func _refresh_corner() -> void:
	var done: bool = _bout != null and _bout.is_done()
	for amount: int in _bet_buttons:
		var button: Button = _bet_buttons[amount]
		button.set_pressed_no_signal(amount == (_bout.bet if done else _bet))
		button.disabled = done or _dog == null or amount > maxi(GameState.money, 0)
	_fight_button.disabled = done or _dog == null
	if _dog == null:
		if _bout != null and _bout.required_dog != null:
			_compare_label.text = "This is %s's grudge match.\nHe is not fit to fight tonight." % _bout.required_dog.name
		else:
			_compare_label.text = "No fit dog in this class.\nDogs need %d%% condition to fight." % GameState.MIN_FIGHT_CONDITION
		_odds_label.text = ""
		_result_label.text = ""
		return
	var foe: DogData = _bout.opponent
	_compare_label.text = "%s  vs  %s\nHP %d / %d     DMG %d / %d\nSTA %d / %d     SPD %d / %d" % [
		_dog.name, foe.name,
		_dog.current_hp(), foe.current_hp(), _dog.damage, foe.damage,
		_dog.stamina, foe.stamina, _dog.speed, foe.speed,
	]
	if done:
		_odds_label.text = ""
		var result: FightResult = _bout.result
		var how: String = "by knockout in round %d" % result.rounds if result.knockout else "on points"
		_result_label.text = "%s %s\nPurse $%d   Bet %s$%d   XP +%d" % [
			"WON" if _bout.player_won() else "LOST", how, _bout.purse_won,
			"+" if _bout.bet_return >= _bout.bet else "-", absi(_bout.bet_return - _bout.bet), _bout.xp_gained,
		]
		_result_label.add_theme_color_override("font_color", WIN_COLOR if _bout.player_won() else LOSS_COLOR)
	else:
		_result_label.text = ""
		var pays: String = "" if _bet == 0 else "   $%d pays $%d" % [_bet, FightRewards.payout(_bet, _bout.odds)]
		var tip: String = "  (Sal's tip)" if GameState.odds_boost > 1.0 else ""
		_odds_label.text = "Bookie odds x%.2f%s%s" % [_bout.odds, tip, pays]


func _on_fight_pressed() -> void:
	if _bout == null or _dog == null or _bout.is_done():
		return
	_bout.bet = clampi(_bet, 0, maxi(GameState.money, 0))
	GameState.current_bout = _bout
	GameState.resolve_bout(_bout)
	get_tree().change_scene_to_file(ARENA_SCENE)


func _on_end_pressed() -> void:
	Audio.stop_ambience()
	GameState.finish_fight_card()
	get_tree().change_scene_to_file(KENNEL_SCENE)
