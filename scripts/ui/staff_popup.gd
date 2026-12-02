class_name StaffPopup
extends ColorRect
## What you get when you walk up to a member of staff in the yard: a word from them,
## your dogs to pick from, and what they can do. GameState applies it; this only shows it.

signal closed

const ROLE_ICONS: Dictionary[StaffData.Role, Texture2D] = {
	StaffData.Role.VET: preload("res://assets/ui/icons/hud_cross.png"),
	StaffData.Role.COACH: preload("res://assets/ui/icons/hud_glove.png"),
	StaffData.Role.COOK: preload("res://assets/ui/icons/hud_bone.png"),
}
const STATS: Array[KennelCare.Stat] = [
	KennelCare.Stat.HP, KennelCare.Stat.DAMAGE, KennelCare.Stat.STAMINA, KennelCare.Stat.SPEED,
]

var _staff: StaffData
var _dog: DogData
var _buttons: Array[Button] = []

@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _role_icon: TextureRect = %RoleIcon
@onready var _role_label: Label = %RoleLabel
@onready var _name_label: Label = %NameLabel
@onready var _speech_label: Label = %SpeechLabel
@onready var _offer_label: Label = %OfferLabel
@onready var _dog_list: ItemList = %DogList
@onready var _result_label: Label = %ResultLabel
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_buttons = [%Service1Button, %Service2Button, %Service3Button, %Service4Button]
	for index: int in _buttons.size():
		_buttons[index].pressed.connect(_on_service_pressed.bind(index))
	_dog_list.item_selected.connect(_on_dog_selected)
	_close_button.pressed.connect(close)
	GameState.dogs_changed.connect(_refresh)
	GameState.money_changed.connect(_refresh.unbind(1))


## `picked` is the dog already selected in the yard, if any.
func open(member: StaffData, picked: DogData = null) -> void:
	_staff = member
	_dog = picked
	_sprite.sprite_frames = member.sprite_frames()
	_sprite.play(&"cheer")
	_role_icon.texture = ROLE_ICONS[member.role]
	_role_label.text = member.role_name().to_upper()
	_name_label.text = member.display_name
	_speech_label.text = member.greeting
	_offer_label.text = member.offer
	_show_result("", true)
	show()
	_refresh()
	_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	_staff = null
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	if _staff == null or not visible:
		return
	var dogs: Array[DogData] = GameState.owned_dogs
	if not _dog in dogs:
		_dog = dogs[0] if not dogs.is_empty() else null
	var wants_dog: bool = _staff.role != StaffData.Role.COOK
	_dog_list.visible = wants_dog
	_dog_list.clear()
	for dog: DogData in dogs:
		var index: int = _dog_list.add_item("%s\n%d%%" % [dog.name, dog.health], DogSprites.portrait_for(dog.breed))
		if dog == _dog:
			_dog_list.select(index)
	match _staff.role:
		StaffData.Role.VET:
			_show_vet()
		StaffData.Role.COACH:
			_show_coach()
		_:
			_show_cook()


func _show_vet() -> void:
	_use_buttons(1)
	var button: Button = _buttons[0]
	if _dog == null:
		button.text = "Check-up"
		button.disabled = true
		return
	button.text = "Check-up for %s  $%d" % [_dog.name, KennelCare.checkup_cost(_dog)]
	button.disabled = not GameState.can_checkup(_dog)
	if not button.disabled:
		_show_hint("")
	elif _dog in GameState.checked_this_week:
		_show_hint("Doc has already seen %s this week." % _dog.name)
	elif not KennelCare.needs_checkup(_dog):
		_show_hint("%s is in top shape." % _dog.name)
	else:
		_show_hint("You cannot afford the check-up.")


func _show_coach() -> void:
	_use_buttons(STATS.size())
	for index: int in STATS.size():
		var stat: KennelCare.Stat = STATS[index]
		_buttons[index].text = "%s +%d" % [KennelCare.STAT_SHORT[stat], KennelCare.TRAINING_GAIN[stat]]
		_buttons[index].disabled = _dog == null or not GameState.can_train(_dog, stat)
	if _dog == null:
		return
	var cost: int = KennelCare.training_cost(_dog)
	if _dog in GameState.trained_this_week:
		_show_hint("%s has trained this week." % _dog.name)
	elif _dog.is_injured():
		_show_hint("%s is hurt. See the vet first." % _dog.name)
	elif _dog.health < KennelCare.TRAINING_MIN_CONDITION:
		_show_hint("%s is too sore to train. Needs %d%% condition." % [_dog.name, KennelCare.TRAINING_MIN_CONDITION])
	elif GameState.money < cost:
		_show_hint("A drill for %s costs $%d. You cannot afford it." % [_dog.name, cost])
	else:
		_show_hint("A drill for %s costs $%d and %d%% condition." % [_dog.name, cost, KennelCare.TRAINING_CONDITION_COST])


func _show_cook() -> void:
	_use_buttons(1)
	var cost: int = KennelCare.feast_cost(GameState.owned_dogs)
	_buttons[0].text = "Steak night for everyone  $%d" % cost
	_buttons[0].disabled = not GameState.can_feast()
	if not _buttons[0].disabled:
		_show_hint("")
	elif GameState.feast_served:
		_show_hint("Steak night is done for this week.")
	elif GameState.owned_dogs.is_empty():
		_show_hint("There is nobody to feed.")
	else:
		_show_hint("You cannot afford steak night.")


## The first button is the gold one; the others are only for the coach's drills.
func _use_buttons(count: int) -> void:
	for index: int in _buttons.size():
		_buttons[index].visible = index < count
	_buttons[0].theme_type_variation = &"" if count == 1 else &"DarkButton"


## A hint explains a greyed-out button. It never replaces news of what just happened.
func _show_hint(text: String) -> void:
	if _result_label.theme_type_variation != &"GoodLabel":
		_result_label.theme_type_variation = &"DimLabel"
		_result_label.text = text


func _show_result(text: String, clear: bool = false) -> void:
	_result_label.theme_type_variation = &"DimLabel" if clear else &"GoodLabel"
	_result_label.text = text


func _on_dog_selected(index: int) -> void:
	_dog = GameState.owned_dogs[index]
	_show_result("", true)
	_refresh()


func _on_service_pressed(index: int) -> void:
	if _staff == null:
		return
	var done: bool = false
	match _staff.role:
		StaffData.Role.VET:
			if _dog != null and GameState.can_checkup(_dog):
				_show_result("%s is patched up. Condition %d%%." % [_dog.name, mini(100, _dog.health + KennelCare.CHECKUP_CONDITION)])
				done = GameState.checkup_dog(_dog)
		StaffData.Role.COACH:
			var stat: KennelCare.Stat = STATS[index]
			if _dog != null and GameState.can_train(_dog, stat):
				var before: int = KennelCare.stat_value(_dog, stat)
				var after: int = mini(KennelCare.stat_cap(stat), before + KennelCare.TRAINING_GAIN[stat])
				_show_result("%s: %s %d to %d." % [_dog.name, KennelCare.STAT_NAMES[stat], before, after])
				done = GameState.train_dog(_dog, stat) > 0
		_:
			if GameState.can_feast():
				_show_result("Bowls licked clean. Every dog +%d%% condition." % KennelCare.FEAST_CONDITION)
				done = GameState.serve_feast()
	Audio.play(&"buy" if done else &"error")
	if done:
		_sprite.play(&"cheer")
