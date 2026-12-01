@tool
class_name StatBar
extends HBoxContainer
## A labelled stat: short name, coloured bar, number.

const BACK_COLOR: Color = Color("1b1823")
const BACK_EDGE: Color = Color("0f0e14")

@export var label_text: String = "HP":
	set(new_text):
		label_text = new_text
		_refresh()
@export var bar_color: Color = Color("d95763"):
	set(new_color):
		bar_color = new_color
		_refresh()
@export var max_value: int = 100:
	set(new_max):
		max_value = new_max
		_refresh()
@export var value: int = 50:
	set(new_value):
		value = new_value
		_refresh()
## Text after the number, for example "%".
@export var suffix: String = "":
	set(new_suffix):
		suffix = new_suffix
		_refresh()

@onready var _name_label: Label = %NameLabel
@onready var _bar: ProgressBar = %Bar
@onready var _value_label: Label = %ValueLabel


func _ready() -> void:
	_refresh()


func set_stat(new_value: int, new_max: int = -1) -> void:
	if new_max > 0:
		max_value = new_max
	value = new_value


func _refresh() -> void:
	if not is_node_ready():
		return
	_name_label.text = label_text
	_value_label.text = "%d%s" % [value, suffix]
	_bar.max_value = max_value
	_bar.value = value
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = bar_color
	fill.border_color = bar_color.darkened(0.35)
	fill.border_width_bottom = 2
	fill.anti_aliasing = false
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = BACK_COLOR
	back.border_color = BACK_EDGE
	back.set_border_width_all(1)
	back.anti_aliasing = false
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
