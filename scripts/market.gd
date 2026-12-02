extends Control
## Market: this week's dogs stand in their stalls for sale; your own are listed below to sell.

const KENNEL_SCENE: String = "res://scenes/kennel.tscn"

var _sale_tiles: Array[DogTile] = []
var _selected: DogData

@onready var _own_list: ItemList = %OwnList
@onready var _dog_card: DogCard = %DogCard
@onready var _action_button: Button = %ActionButton
@onready var _hint_label: Label = %HintLabel
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	Audio.play_music(&"kennel")
	_sale_tiles = [%Sale1, %Sale2, %Sale3, %Sale4]
	for tile: DogTile in _sale_tiles:
		tile.pressed.connect(_on_sale_pressed.bind(tile))
	_own_list.item_selected.connect(_on_own_selected)
	GameState.money_changed.connect(_refresh.unbind(1))
	GameState.dogs_changed.connect(_refresh)
	GameState.market_changed.connect(_refresh)
	_action_button.pressed.connect(_on_action_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	_refresh()


func _refresh() -> void:
	var stock: Array[DogData] = GameState.market_stock
	var owned: Array[DogData] = GameState.owned_dogs
	if not _selected in stock and not _selected in owned:
		_selected = stock[0] if not stock.is_empty() else (owned[0] if not owned.is_empty() else null)
	for index: int in _sale_tiles.size():
		var tile: DogTile = _sale_tiles[index]
		if index >= stock.size():
			tile.show_empty("Sold\nNew dogs next week")
			continue
		var dog: DogData = stock[index]
		var price: int = GameState.buy_price(dog)
		tile.show_dog(dog, "", price, price <= GameState.money)
		tile.set_pressed_no_signal(dog == _selected)
	_own_list.clear()
	for dog: DogData in owned:
		var index: int = _own_list.add_item("%s\n$%d" % [dog.name, GameState.sell_price(dog)], DogSprites.portrait_for(dog.breed))
		_own_list.set_item_metadata(index, dog)
		if dog == _selected:
			_own_list.select(index)
	_update_action()


func _selected_is_for_sale() -> bool:
	return _selected in GameState.market_stock


func _on_sale_pressed(tile: DogTile) -> void:
	_selected = tile.dog
	_own_list.deselect_all()
	for other: DogTile in _sale_tiles:
		other.set_pressed_no_signal(other == tile)
	_update_action()


func _on_own_selected(index: int) -> void:
	_selected = _own_list.get_item_metadata(index) as DogData
	for tile: DogTile in _sale_tiles:
		tile.set_pressed_no_signal(false)
	_update_action()


func _update_action() -> void:
	var dog: DogData = _selected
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
			_hint_label.text = "Dogs only fight inside their weight class."
	else:
		_action_button.text = "Sell for $%d" % GameState.sell_price(dog)
		_action_button.disabled = not GameState.can_sell(dog)
		_hint_label.text = "A kennel needs at least one dog." if _action_button.disabled else "Hurt dogs sell for less."


func _on_action_pressed() -> void:
	var dog: DogData = _selected
	if dog == null:
		return
	var done: bool = GameState.buy_dog(dog) if _selected_is_for_sale() else GameState.sell_dog(dog)
	Audio.play(&"buy" if done else &"error")


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(KENNEL_SCENE)
