extends Control
## Market: buy this week's dogs, sell your own.

const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const COLUMNS: Array[String] = ["Dog", "Breed", "Class", "OVR", "Price"]
const NAME_COLUMN: int = 0
const BREED_COLUMN: int = 1
const DEBT_COLOR: Color = Color("ff7366")
const MONEY_COLOR: Color = Color("8fd98a")
const DIM_COLOR: Color = Color("8d8a99")

@onready var _money_label: Label = %MoneyLabel
@onready var _space_label: Label = %SpaceLabel
@onready var _sale_table: Tree = %SaleTable
@onready var _own_table: Tree = %OwnTable
@onready var _dog_card: DogCard = %DogCard
@onready var _action_button: Button = %ActionButton
@onready var _hint_label: Label = %HintLabel
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	Audio.play_music(&"kennel")
	_setup_table(_sale_table)
	_setup_table(_own_table)
	GameState.money_changed.connect(_refresh.unbind(1))
	GameState.dogs_changed.connect(_refresh)
	GameState.market_changed.connect(_refresh)
	_sale_table.item_selected.connect(_on_selected.bind(_sale_table, _own_table))
	_own_table.item_selected.connect(_on_selected.bind(_own_table, _sale_table))
	_action_button.pressed.connect(_on_action_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	_refresh()
	if _sale_table.get_root().get_child_count() > 0:
		_sale_table.get_root().get_child(0).select(NAME_COLUMN)
		_on_selected(_sale_table, _own_table)


func _setup_table(table: Tree) -> void:
	table.columns = COLUMNS.size()
	table.column_titles_visible = true
	table.hide_root = true
	for i: int in COLUMNS.size():
		table.set_column_title(i, COLUMNS[i])
		table.set_column_expand(i, i <= BREED_COLUMN)
		if i > BREED_COLUMN:
			table.set_column_custom_minimum_width(i, 40)
	table.set_column_expand_ratio(NAME_COLUMN, 3)
	table.set_column_expand_ratio(BREED_COLUMN, 4)


func _refresh() -> void:
	var money: int = GameState.money
	_money_label.text = "$%d" % money if money >= 0 else "-$%d" % absi(money)
	_money_label.add_theme_color_override("font_color", MONEY_COLOR if money >= 0 else DEBT_COLOR)
	_space_label.text = "Kennel %d/%d" % [GameState.owned_dogs.size(), GameState.KENNEL_CAPACITY]
	var selected: DogData = _selected_dog()
	_fill(_sale_table, GameState.market_stock, true, selected)
	_fill(_own_table, GameState.owned_dogs, false, selected)
	_update_action()


func _fill(table: Tree, dogs: Array[DogData], buying: bool, selected: DogData) -> void:
	table.clear()
	var root: TreeItem = table.create_item()
	for dog: DogData in dogs:
		var price: int = GameState.buy_price(dog) if buying else GameState.sell_price(dog)
		var cells: Array[String] = [
			dog.name, dog.breed_name(), dog.weight_class_short(), str(dog.overall_rating()), "$%d" % price,
		]
		var row: TreeItem = table.create_item(root)
		for i: int in cells.size():
			row.set_text(i, cells[i])
		row.set_icon(NAME_COLUMN, DogSprites.portrait_for(dog.breed))
		row.set_metadata(NAME_COLUMN, dog)
		if buying and price > GameState.money:
			row.set_custom_color(COLUMNS.size() - 1, DEBT_COLOR)
		if dog == selected:
			row.select(NAME_COLUMN)


func _selected_dog() -> DogData:
	for table: Tree in [_sale_table, _own_table]:
		var item: TreeItem = table.get_selected()
		if item != null:
			return item.get_metadata(NAME_COLUMN) as DogData
	return null


func _selected_is_for_sale() -> bool:
	return _sale_table.get_selected() != null


func _on_selected(table: Tree, other: Tree) -> void:
	if table.get_selected() != null:
		other.deselect_all()
	_update_action()


func _update_action() -> void:
	var dog: DogData = _selected_dog()
	_dog_card.show_dog(dog)
	if dog == null:
		_action_button.text = "Select a dog"
		_action_button.disabled = true
		_hint_label.text = ""
	elif _selected_is_for_sale():
		_action_button.text = "Buy for $%d" % GameState.buy_price(dog)
		_action_button.disabled = not GameState.can_buy(dog)
		if not GameState.has_kennel_space():
			_hint_label.text = "The kennel is full. Sell a dog first."
		elif GameState.money < GameState.buy_price(dog):
			_hint_label.text = "You cannot afford this dog."
		else:
			_hint_label.text = "New stock arrives every week."
	else:
		_action_button.text = "Sell for $%d" % GameState.sell_price(dog)
		_action_button.disabled = not GameState.can_sell(dog)
		_hint_label.text = "A kennel needs at least one dog." if _action_button.disabled else "Hurt dogs sell for less."


func _on_action_pressed() -> void:
	var dog: DogData = _selected_dog()
	if dog == null:
		return
	var done: bool = GameState.buy_dog(dog) if _selected_is_for_sale() else GameState.sell_dog(dog)
	Audio.play(&"buy" if done else &"error")


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(KENNEL_SCENE)
