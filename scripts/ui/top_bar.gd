class_name TopBar
extends PanelContainer
## The strip across the top of every management screen: screen title, kennel size,
## cash, the date and a seven-day tracker that fills as the week runs to fight night.
## It listens to GameState itself, so a screen only has to place it and set `title`.

@export var title: String = "TITLE":
	set(new_title):
		title = new_title
		if is_node_ready():
			_title_label.text = title

var _pips: Array[ProgressBar] = []

@onready var _title_label: Label = %TitleLabel
@onready var _kennel_label: Label = %KennelLabel
@onready var _money_label: Label = %MoneyLabel
@onready var _date_label: Label = %DateLabel
@onready var _days: HBoxContainer = %Days


func _ready() -> void:
	_title_label.text = title
	for child: Node in _days.get_children():
		if child is ProgressBar:
			_pips.append(child as ProgressBar)
	GameState.money_changed.connect(_on_money_changed)
	GameState.date_changed.connect(_on_date_changed)
	GameState.dogs_changed.connect(_on_dogs_changed)
	_on_money_changed(GameState.money)
	_on_date_changed(GameState.week, GameState.day)
	_on_dogs_changed()


func _process(_delta: float) -> void:
	var today: int = GameState.day
	var waiting: bool = GameState.clock.fight_card_pending
	for index: int in _pips.size():
		var pip_day: int = index + 1
		if pip_day < today or (pip_day == today and waiting):
			_pips[index].value = 1.0
		elif pip_day == today:
			_pips[index].value = GameState.day_fraction()
		else:
			_pips[index].value = 0.0


func _on_money_changed(new_amount: int) -> void:
	_money_label.text = "$%d" % new_amount if new_amount >= 0 else "-$%d" % absi(new_amount)
	_money_label.theme_type_variation = &"GoodLabel" if new_amount >= 0 else &"BadLabel"


func _on_date_changed(new_week: int, new_day: int) -> void:
	_date_label.text = "%d  Week %d" % [GameState.year, new_week]
	_days.tooltip_text = "Day %d of %d. Fight night is on day %d." % [
		new_day, GameState.DAYS_PER_WEEK, GameState.DAYS_PER_WEEK,
	]


func _on_dogs_changed() -> void:
	_kennel_label.text = "%d/%d" % [GameState.owned_dogs.size(), GameState.KENNEL_CAPACITY]
