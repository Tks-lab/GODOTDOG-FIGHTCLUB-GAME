extends Control
## Kennel screen: header with game state and a table of owned dogs.

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const COLUMNS: Array[String] = [
	"Name", "Type", "STR", "SPD", "STA", "BITE", "TMP", "LOY", "HP", "W-L", "Value",
]
const NAME_COLUMN: int = 0
const HEALTH_COLUMN: int = 8
const INJURED_COLOR: Color = Color(1.0, 0.55, 0.4)

@onready var _money_label: Label = %MoneyLabel
@onready var _date_label: Label = %DateLabel
@onready var _heat_label: Label = %HeatLabel
@onready var _dog_table: Tree = %DogTable
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_setup_table()
	GameState.money_changed.connect(_on_money_changed)
	GameState.date_changed.connect(_on_date_changed)
	GameState.police_heat_changed.connect(_on_police_heat_changed)
	GameState.dogs_changed.connect(_refresh_table)
	_back_button.pressed.connect(_on_back_pressed)
	_on_money_changed(GameState.money)
	_on_date_changed(GameState.week, GameState.day)
	_on_police_heat_changed(GameState.police_heat)
	_refresh_table()


func _setup_table() -> void:
	_dog_table.columns = COLUMNS.size()
	_dog_table.column_titles_visible = true
	_dog_table.hide_root = true
	for i: int in COLUMNS.size():
		_dog_table.set_column_title(i, COLUMNS[i])
		_dog_table.set_column_expand(i, i == NAME_COLUMN)
		if i != NAME_COLUMN:
			_dog_table.set_column_custom_minimum_width(i, 44)
	_dog_table.set_column_custom_minimum_width(1, 80)
	_dog_table.set_column_custom_minimum_width(COLUMNS.size() - 1, 56)


func _refresh_table() -> void:
	_dog_table.clear()
	var root: TreeItem = _dog_table.create_item()
	for dog: DogData in GameState.owned_dogs:
		var cells: Array[String] = [
			dog.name,
			dog.archetype_name(),
			str(dog.strength),
			str(dog.speed),
			str(dog.stamina),
			str(dog.bite),
			str(dog.temper),
			str(dog.loyalty),
			str(dog.health),
			dog.record_text(),
			"$%d" % dog.value,
		]
		var row: TreeItem = _dog_table.create_item(root)
		for i: int in cells.size():
			row.set_text(i, cells[i])
		if dog.is_injured():
			row.set_custom_color(HEALTH_COLUMN, INJURED_COLOR)
			row.set_tooltip_text(HEALTH_COLUMN, "Injuries: %s" % ", ".join(dog.injuries))


func _on_money_changed(new_amount: int) -> void:
	_money_label.text = "$%d" % new_amount


func _on_date_changed(new_week: int, new_day: int) -> void:
	_date_label.text = "Week %d  Day %d/%d" % [new_week, new_day, GameState.DAYS_PER_WEEK]


func _on_police_heat_changed(new_heat: float) -> void:
	_heat_label.text = "Heat %d%%" % roundi(new_heat)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
