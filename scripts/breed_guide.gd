class_name BreedGuide
extends Control
## Breed guide: every breed grouped by weight class, with base stats and
## the real-world figures they were derived from.

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const COLUMNS: Array[String] = ["Breed", "Type", "HP", "DMG", "STA", "SPD", "OVR", "kg", "cm", "km/h"]
const NAME_COLUMN: int = 0
const CLASS_COLOR: Color = Color(0.98, 0.8, 0.3)

## Scene to go back to. Set this before opening the guide.
static var return_scene: String = MAIN_MENU_SCENE

@onready var _breed_table: Tree = %BreedTable
@onready var _detail_label: Label = %DetailLabel
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_setup_table()
	_fill_table()
	_breed_table.item_selected.connect(_on_item_selected)
	_back_button.pressed.connect(_on_back_pressed)
	_back_button.grab_focus()
	_detail_label.text = "Select a breed to read about it. Dogs only fight inside their weight class."


func _setup_table() -> void:
	_breed_table.columns = COLUMNS.size()
	_breed_table.column_titles_visible = true
	_breed_table.hide_root = true
	for i: int in COLUMNS.size():
		_breed_table.set_column_title(i, COLUMNS[i])
		_breed_table.set_column_expand(i, i == NAME_COLUMN)
		if i != NAME_COLUMN:
			_breed_table.set_column_custom_minimum_width(i, 40)
	_breed_table.set_column_custom_minimum_width(1, 68)
	_breed_table.set_column_custom_minimum_width(7, 52)
	_breed_table.set_column_custom_minimum_width(8, 52)


func _fill_table() -> void:
	_breed_table.clear()
	var root: TreeItem = _breed_table.create_item()
	for weight_class: BreedData.WeightClass in BreedData.WEIGHT_CLASS_NAMES:
		var header: TreeItem = _breed_table.create_item(root)
		header.set_text(NAME_COLUMN, BreedData.WEIGHT_CLASS_NAMES[weight_class].to_upper())
		header.set_custom_color(NAME_COLUMN, CLASS_COLOR)
		header.set_selectable(NAME_COLUMN, false)
		for breed: BreedData in BreedCatalog.in_class(weight_class):
			var cells: Array[String] = [
				breed.breed_name,
				breed.archetype_name(),
				str(breed.base_hp),
				str(breed.base_damage),
				str(breed.base_stamina),
				str(breed.base_speed),
				str(breed.base_rating()),
				"%d-%d" % [breed.weight_kg_min, breed.weight_kg_max],
				"%d-%d" % [breed.height_cm_min, breed.height_cm_max],
				str(breed.top_speed_kmh),
			]
			var row: TreeItem = _breed_table.create_item(header)
			for i: int in cells.size():
				row.set_text(i, cells[i])
			row.set_metadata(NAME_COLUMN, breed)


func _on_item_selected() -> void:
	var item: TreeItem = _breed_table.get_selected()
	if item == null:
		return
	var breed: BreedData = item.get_metadata(NAME_COLUMN) as BreedData
	if breed == null:
		return
	_detail_label.text = "%s - %s. %s, %s.\n%s" % [
		breed.breed_name, breed.weight_class_name(), breed.role, breed.origin, breed.description,
	]


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(return_scene)
