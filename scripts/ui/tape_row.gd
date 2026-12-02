class_name TapeRow
extends HBoxContainer
## One line of the tale of the tape: your dog's number and bar on the left,
## the opponent's on the right, the stat name between them. The better side is lit.

@export var label_text: String = "HP":
	set(new_text):
		label_text = new_text
		if is_node_ready():
			_name_label.text = label_text
@export var max_value: int = 100

@onready var _left_value: Label = %LeftValue
@onready var _left_bar: ProgressBar = %LeftBar
@onready var _name_label: Label = %NameLabel
@onready var _right_bar: ProgressBar = %RightBar
@onready var _right_value: Label = %RightValue


func _ready() -> void:
	_name_label.text = label_text
	_left_bar.max_value = max_value
	_right_bar.max_value = max_value


func set_values(left: int, right: int) -> void:
	_left_bar.value = left
	_right_bar.value = right
	_left_value.text = str(left)
	_right_value.text = str(right)
	_left_value.theme_type_variation = &"" if left >= right else &"DimLabel"
	_right_value.theme_type_variation = &"" if right >= left else &"DimLabel"


func clear() -> void:
	_left_bar.value = 0
	_right_bar.value = 0
	_left_value.text = "-"
	_right_value.text = "-"
