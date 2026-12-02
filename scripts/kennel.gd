extends Control
## Kennel screen: game state header, roster of owned dogs, a detail card, time controls.

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const BREED_GUIDE_SCENE: String = "res://scenes/breed_guide.tscn"
const MARKET_SCENE: String = "res://scenes/market.tscn"
const FIGHT_CARD_SCENE: String = "res://scenes/fight_card.tscn"
const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const COLUMNS: Array[String] = ["Dog", "Breed", "Class", "Lv", "OVR", "Cond", "W-L"]
const NAME_COLUMN: int = 0
const BREED_COLUMN: int = 1
const CONDITION_COLUMN: int = 5
const INJURED_COLOR: Color = Color("ff8c66")
const DEBT_COLOR: Color = Color("ff7366")
const MONEY_COLOR: Color = Color("8fd98a")
const HEAT_LOW_COLOR: Color = Color("bdb8cc")
const HEAT_MID_COLOR: Color = Color("fac84b")
const HEAT_HIGH_COLOR: Color = Color("ff7366")
## Heat at which police events start to show up.
const HEAT_WARNING: float = 25.0

var _speed_buttons: Dictionary[int, Button] = {}

@onready var _money_label: Label = %MoneyLabel
@onready var _date_label: Label = %DateLabel
@onready var _day_progress: ProgressBar = %DayProgress
@onready var _heat_label: Label = %HeatLabel
@onready var _dog_table: Tree = %DogTable
@onready var _dog_card: DogCard = %DogCard
@onready var _pause_button: Button = %PauseButton
@onready var _cost_label: Label = %CostLabel
@onready var _log_label: Label = %LogLabel
@onready var _market_button: Button = %MarketButton
@onready var _breeds_button: Button = %BreedsButton
@onready var _back_button: Button = %BackButton
@onready var _fight_card_popup: Control = %FightCardPopup
@onready var _fight_card_label: Label = %FightCardLabel
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
	Audio.play_music(&"kennel")
	_speed_buttons = {1: %Speed1Button, 2: %Speed2Button, 4: %Speed4Button}
	_setup_table()
	GameState.money_changed.connect(_on_money_changed)
	GameState.date_changed.connect(_on_date_changed)
	GameState.police_heat_changed.connect(_on_police_heat_changed)
	GameState.dogs_changed.connect(_refresh_table)
	GameState.speed_changed.connect(_refresh_time_buttons.unbind(1))
	GameState.paused_changed.connect(_refresh_time_buttons.unbind(1))
	GameState.day_passed.connect(_on_day_passed)
	GameState.week_started.connect(_on_week_started)
	GameState.fight_card_due.connect(_on_fight_card_due)
	GameState.event_resolved.connect(_on_event_resolved)
	_dog_table.item_selected.connect(_on_dog_selected)
	_pause_button.pressed.connect(_on_pause_pressed)
	for speed: int in _speed_buttons:
		_speed_buttons[speed].pressed.connect(_on_speed_pressed.bind(speed))
	_continue_button.pressed.connect(_on_continue_pressed)
	_market_button.pressed.connect(_go_to.bind(MARKET_SCENE))
	_breeds_button.pressed.connect(_on_breeds_pressed)
	_back_button.pressed.connect(_go_to.bind(MAIN_MENU_SCENE))
	_fight_card_popup.hide()
	_log_label.text = "Press 1x to start the week."
	_on_money_changed(GameState.money)
	_on_date_changed(GameState.week, GameState.day)
	_on_police_heat_changed(GameState.police_heat)
	_refresh_table()
	_refresh_time_buttons()
	if GameState.clock.fight_card_pending:
		_on_fight_card_due(GameState.week)


func _process(_delta: float) -> void:
	_day_progress.value = GameState.day_fraction()


func _setup_table() -> void:
	_dog_table.columns = COLUMNS.size()
	_dog_table.column_titles_visible = true
	_dog_table.hide_root = true
	for i: int in COLUMNS.size():
		_dog_table.set_column_title(i, COLUMNS[i])
		_dog_table.set_column_expand(i, i <= BREED_COLUMN)
		if i > BREED_COLUMN:
			_dog_table.set_column_custom_minimum_width(i, 36)
	_dog_table.set_column_expand_ratio(NAME_COLUMN, 3)
	_dog_table.set_column_expand_ratio(BREED_COLUMN, 4)


func _refresh_table() -> void:
	var selected: DogData = _selected_dog()
	_dog_table.clear()
	var root: TreeItem = _dog_table.create_item()
	var to_select: TreeItem = null
	for dog: DogData in GameState.owned_dogs:
		var cells: Array[String] = [
			dog.name,
			dog.breed_name(),
			dog.weight_class_short(),
			str(dog.level),
			str(dog.overall_rating()),
			"%d%%" % dog.health,
			dog.record_text(),
		]
		var row: TreeItem = _dog_table.create_item(root)
		for i: int in cells.size():
			row.set_text(i, cells[i])
		row.set_icon(NAME_COLUMN, DogSprites.portrait_for(dog.breed))
		row.set_metadata(NAME_COLUMN, dog)
		if dog.is_injured() or dog.health < GameState.MIN_FIGHT_CONDITION:
			row.set_custom_color(CONDITION_COLUMN, INJURED_COLOR)
			if dog.is_injured():
				row.set_tooltip_text(CONDITION_COLUMN, "Injuries: %s" % ", ".join(dog.injuries))
		if dog == selected or to_select == null:
			to_select = row
	if to_select != null:
		to_select.select(NAME_COLUMN)
	_dog_card.show_dog(_selected_dog())
	_cost_label.text = "Kennel %d/%d    Food $%d/day    Training + vet $%d/week" % [
		GameState.owned_dogs.size(),
		GameState.KENNEL_CAPACITY,
		Economy.total_daily_food(GameState.owned_dogs),
		Economy.total_weekly_upkeep(GameState.owned_dogs),
	]


func _selected_dog() -> DogData:
	var item: TreeItem = _dog_table.get_selected()
	if item == null:
		return null
	return item.get_metadata(NAME_COLUMN) as DogData


func _refresh_time_buttons() -> void:
	var is_paused: bool = GameState.paused
	_pause_button.set_pressed_no_signal(is_paused)
	for speed: int in _speed_buttons:
		_speed_buttons[speed].set_pressed_no_signal(not is_paused and GameState.speed == speed)


func _on_dog_selected() -> void:
	_dog_card.show_dog(_selected_dog())


func _on_money_changed(new_amount: int) -> void:
	_money_label.text = "$%d" % new_amount if new_amount >= 0 else "-$%d" % absi(new_amount)
	_money_label.add_theme_color_override("font_color", MONEY_COLOR if new_amount >= 0 else DEBT_COLOR)


func _on_date_changed(new_week: int, new_day: int) -> void:
	_date_label.text = "%d  Week %d  Day %d/%d" % [GameState.year, new_week, new_day, GameState.DAYS_PER_WEEK]


func _on_police_heat_changed(new_heat: float) -> void:
	_heat_label.text = "Heat %d%%" % roundi(new_heat)
	var color: Color = HEAT_LOW_COLOR
	if new_heat >= GameState.SHUTDOWN_HEAT - 20.0:
		color = HEAT_HIGH_COLOR
	elif new_heat >= HEAT_WARNING:
		color = HEAT_MID_COLOR
	_heat_label.add_theme_color_override("font_color", color)


func _on_event_resolved(active: ActiveEvent) -> void:
	_log_label.text = active.title()
	_refresh_time_buttons()


func _on_day_passed(food_cost: int) -> void:
	_log_label.text = "Food bill: -$%d" % food_cost
	_refresh_table()


func _on_week_started(upkeep_cost: int) -> void:
	_log_label.text = "New week. Training + vet: -$%d" % upkeep_cost
	_refresh_time_buttons()


func _on_fight_card_due(card_week: int) -> void:
	var count: int = GameState.bouts.size()
	if GameState.fight_night_cancelled:
		_fight_card_label.text = "Week %d\nThe arena is chained shut by the police.\nNo fights this week." % card_week
	else:
		_fight_card_label.text = "Week %d fight card\n%d %s waiting at the arena." % [
			card_week, count, "bout is" if count == 1 else "bouts are",
		]
	_fight_card_popup.show()
	_continue_button.grab_focus()
	Audio.play(&"bell")


func _on_pause_pressed() -> void:
	GameState.paused = true


func _on_speed_pressed(speed: int) -> void:
	GameState.speed = speed
	GameState.paused = false


func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file(FIGHT_CARD_SCENE)


func _on_breeds_pressed() -> void:
	BreedGuide.return_scene = KENNEL_SCENE
	_go_to(BREED_GUIDE_SCENE)


func _go_to(scene: String) -> void:
	GameState.paused = true
	get_tree().change_scene_to_file(scene)
