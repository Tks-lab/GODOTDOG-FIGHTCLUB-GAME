extends Control
## Kennel screen: game state header, table of owned dogs, time controls.

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const BREED_GUIDE_SCENE: String = "res://scenes/breed_guide.tscn"
const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const COLUMNS: Array[String] = [
	"Name", "Breed", "Class", "Type", "HP", "DMG", "STA", "SPD", "TMP", "LOY", "Cond", "W-L", "Value",
]
const NAME_COLUMN: int = 0
const BREED_COLUMN: int = 1
const HEALTH_COLUMN: int = 10
const INJURED_COLOR: Color = Color(1.0, 0.55, 0.4)
const DEBT_COLOR: Color = Color(1.0, 0.45, 0.4)
const MONEY_COLOR: Color = Color(0.55, 0.9, 0.5)

var _speed_buttons: Dictionary[int, Button] = {}

@onready var _money_label: Label = %MoneyLabel
@onready var _date_label: Label = %DateLabel
@onready var _day_progress: ProgressBar = %DayProgress
@onready var _heat_label: Label = %HeatLabel
@onready var _dog_table: Tree = %DogTable
@onready var _pause_button: Button = %PauseButton
@onready var _cost_label: Label = %CostLabel
@onready var _log_label: Label = %LogLabel
@onready var _breeds_button: Button = %BreedsButton
@onready var _back_button: Button = %BackButton
@onready var _fight_card_popup: Control = %FightCardPopup
@onready var _fight_card_label: Label = %FightCardLabel
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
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
	_pause_button.pressed.connect(_on_pause_pressed)
	for speed: int in _speed_buttons:
		_speed_buttons[speed].pressed.connect(_on_speed_pressed.bind(speed))
	_continue_button.pressed.connect(_on_continue_pressed)
	_breeds_button.pressed.connect(_on_breeds_pressed)
	_back_button.pressed.connect(_on_back_pressed)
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
		_dog_table.set_column_expand(i, i == NAME_COLUMN or i == BREED_COLUMN)
		if i > BREED_COLUMN:
			_dog_table.set_column_custom_minimum_width(i, 34)
	_dog_table.set_column_expand_ratio(BREED_COLUMN, 2)
	_dog_table.set_column_custom_minimum_width(3, 64)
	_dog_table.set_column_custom_minimum_width(COLUMNS.size() - 1, 44)


func _refresh_table() -> void:
	_dog_table.clear()
	var root: TreeItem = _dog_table.create_item()
	for dog: DogData in GameState.owned_dogs:
		var cells: Array[String] = [
			dog.name,
			dog.breed_name(),
			dog.weight_class_short(),
			dog.archetype_name(),
			str(dog.max_hp),
			str(dog.damage),
			str(dog.stamina),
			str(dog.speed),
			str(dog.temper),
			str(dog.loyalty),
			"%d%%" % dog.health,
			dog.record_text(),
			"$%d" % dog.value,
		]
		var row: TreeItem = _dog_table.create_item(root)
		for i: int in cells.size():
			row.set_text(i, cells[i])
		if dog.is_injured():
			row.set_custom_color(HEALTH_COLUMN, INJURED_COLOR)
			row.set_tooltip_text(HEALTH_COLUMN, "Injuries: %s" % ", ".join(dog.injuries))
	_cost_label.text = "Food $%d/day   Training + vet $%d/week" % [
		Economy.total_daily_food(GameState.owned_dogs),
		Economy.total_weekly_upkeep(GameState.owned_dogs),
	]


func _refresh_time_buttons() -> void:
	var is_paused: bool = GameState.paused
	_pause_button.set_pressed_no_signal(is_paused)
	for speed: int in _speed_buttons:
		_speed_buttons[speed].set_pressed_no_signal(not is_paused and GameState.speed == speed)


func _on_money_changed(new_amount: int) -> void:
	_money_label.text = "$%d" % new_amount if new_amount >= 0 else "-$%d" % absi(new_amount)
	_money_label.add_theme_color_override("font_color", MONEY_COLOR if new_amount >= 0 else DEBT_COLOR)


func _on_date_changed(new_week: int, new_day: int) -> void:
	_date_label.text = "%d  Week %d  Day %d/%d" % [GameState.year, new_week, new_day, GameState.DAYS_PER_WEEK]


func _on_police_heat_changed(new_heat: float) -> void:
	_heat_label.text = "Heat %d%%" % roundi(new_heat)


func _on_day_passed(food_cost: int) -> void:
	_log_label.text = "Food bill: -$%d" % food_cost


func _on_week_started(upkeep_cost: int) -> void:
	_log_label.text = "New week. Training + vet: -$%d" % upkeep_cost
	_refresh_time_buttons()


func _on_fight_card_due(card_week: int) -> void:
	_fight_card_label.text = "Week %d fight card\n\nThe crowd is filing in.\nFights are not built yet." % card_week
	_fight_card_popup.show()
	_continue_button.grab_focus()


func _on_pause_pressed() -> void:
	GameState.paused = true


func _on_speed_pressed(speed: int) -> void:
	GameState.speed = speed
	GameState.paused = false


func _on_continue_pressed() -> void:
	_fight_card_popup.hide()
	GameState.finish_fight_card()


func _on_breeds_pressed() -> void:
	GameState.paused = true
	BreedGuide.return_scene = KENNEL_SCENE
	get_tree().change_scene_to_file(BREED_GUIDE_SCENE)


func _on_back_pressed() -> void:
	GameState.paused = true
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
