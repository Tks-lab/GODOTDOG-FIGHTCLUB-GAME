class_name EventPopup
extends ColorRect
## Full-screen popup for a random event: who it is about, the choices, then what happened.
## It only reads and calls GameState; the rules live there.

const CATEGORY_ICONS: Dictionary[EventData.Category, Texture2D] = {
	EventData.Category.POLICE: preload("res://assets/ui/icons/event_police.png"),
	EventData.Category.BOOKIE: preload("res://assets/ui/icons/event_bookie.png"),
	EventData.Category.RIVAL: preload("res://assets/ui/icons/event_rival.png"),
	EventData.Category.KENNEL: preload("res://assets/ui/icons/event_kennel.png"),
}
const CATEGORY_COLORS: Dictionary[EventData.Category, Color] = {
	EventData.Category.POLICE: Color("6fa3e8"),
	EventData.Category.BOOKIE: Color("fac84b"),
	EventData.Category.RIVAL: Color("f08a8f"),
	EventData.Category.KENNEL: Color("8fd98a"),
}
const CATEGORY_SOUNDS: Dictionary[EventData.Category, StringName] = {
	EventData.Category.POLICE: &"error",
	EventData.Category.BOOKIE: &"buy",
	EventData.Category.RIVAL: &"growl",
	EventData.Category.KENNEL: &"bark",
}
const GOOD_COLOR: Color = Color("8fd98a")
const BAD_COLOR: Color = Color("ff8c66")

var _active: ActiveEvent
var _choice_buttons: Array[Button] = []

@onready var _icon: TextureRect = %Icon
@onready var _portrait: TextureRect = %Portrait
@onready var _category_label: Label = %CategoryLabel
@onready var _title_label: Label = %TitleLabel
@onready var _body_label: Label = %BodyLabel
@onready var _summary_label: Label = %SummaryLabel
@onready var _choices: VBoxContainer = %Choices
@onready var _continue_button: Button = %ContinueButton


func _ready() -> void:
	_choice_buttons = [%Choice1, %Choice2, %Choice3]
	for index: int in _choice_buttons.size():
		_choice_buttons[index].pressed.connect(_on_choice_pressed.bind(index))
	_continue_button.pressed.connect(_on_continue_pressed)
	GameState.event_triggered.connect(open)
	hide()
	if GameState.pending_event != null:
		open(GameState.pending_event)


func open(active: ActiveEvent) -> void:
	_active = active
	var event: EventData = active.event
	_icon.texture = CATEGORY_ICONS[event.category]
	_category_label.text = event.category_name()
	_category_label.add_theme_color_override("font_color", CATEGORY_COLORS[event.category])
	_title_label.text = active.title()
	# Show the dog the event is about; a stray or a challenger takes the spot if there is one.
	var shown: DogData = active.other_dog if active.other_dog != null else active.dog
	_portrait.visible = shown != null
	if shown != null:
		_portrait.texture = DogSprites.portrait_for(shown.breed)
	if active.result != null:
		_show_result()
	else:
		_show_choices()
		Audio.play(CATEGORY_SOUNDS[event.category])
	show()


func _show_choices() -> void:
	_body_label.text = _active.body()
	_summary_label.hide()
	_continue_button.hide()
	_choices.show()
	var choices: Array[EventChoice] = _active.event.choices
	var first_enabled: Button = null
	for index: int in _choice_buttons.size():
		var button: Button = _choice_buttons[index]
		button.visible = index < choices.size()
		if not button.visible:
			continue
		var label: String = _active.choice_label(index)
		if choices[index].is_gamble():
			label += "  (%d%% it goes well)" % roundi(choices[index].success_chance * 100.0)
		button.text = label
		button.disabled = not GameState.can_choose(_active, index)
		if not button.disabled and first_enabled == null:
			first_enabled = button
	if first_enabled != null:
		first_enabled.grab_focus()


func _show_result() -> void:
	var outcome: EventOutcome = _active.result
	_body_label.text = _active.result_text()
	var summary: String = _active.summary(outcome)
	_summary_label.text = summary
	_summary_label.visible = summary != ""
	var went_badly: bool = _active.event.choices[_active.chosen].fail_outcome == outcome
	_summary_label.add_theme_color_override("font_color", BAD_COLOR if went_badly else GOOD_COLOR)
	_choices.hide()
	_continue_button.show()
	_continue_button.grab_focus()


func _on_choice_pressed(index: int) -> void:
	if GameState.choose_event_option(index) != null:
		_show_result()


func _on_continue_pressed() -> void:
	hide()
	GameState.close_event()
