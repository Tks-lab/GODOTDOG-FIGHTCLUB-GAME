extends Control
## Kennel screen: the yard. Your dogs wander the floor and the staff stand at their
## stations. Click a dog to see its card and pet or feed it; click the vet, the cook
## or the coach to use them. Time controls are at the bottom; the top bar looks after itself.

const MAIN_MENU_SCENE: String = "res://scenes/main_menu.tscn"
const BREED_GUIDE_SCENE: String = "res://scenes/breed_guide.tscn"
const MARKET_SCENE: String = "res://scenes/market.tscn"
const FIGHT_CARD_SCENE: String = "res://scenes/fight_card.tscn"
const KENNEL_SCENE: String = "res://scenes/kennel.tscn"
const YARD_ACTOR: PackedScene = preload("res://scenes/ui/yard_actor.tscn")
## Floor lines the dogs walk on, back to front (see tools/generate_arena_art.gd).
const LANES: Array[float] = [272.0, 288.0, 304.0]
## How far left and right the dogs wander, and where they stop while the card is open.
const WALK_RANGE: Vector2 = Vector2(44.0, 596.0)
const WALK_RANGE_WITH_CARD: Vector2 = Vector2(44.0, 384.0)
## Where each new dog walks in, so a full kennel starts spread out.
const START_XS: Array[float] = [130.0, 312.0, 486.0, 222.0, 404.0, 560.0]

var _speed_buttons: Dictionary[int, Button] = {}
var _dog_actors: Dictionary[DogData, YardActor] = {}
var _selected: DogData

@onready var _yard: Node2D = %Yard
@onready var _drawer: Control = %Drawer
@onready var _dog_card: DogCard = %DogCard
@onready var _pet_button: Button = %PetButton
@onready var _treat_button: Button = %TreatButton
@onready var _close_card_button: Button = %CloseCardButton
@onready var _care_label: Label = %CareLabel
@onready var _staff_popup: StaffPopup = %StaffPopup
@onready var _food_label: Label = %FoodLabel
@onready var _upkeep_label: Label = %UpkeepLabel
@onready var _fight_label: Label = %FightLabel
@onready var _pause_button: Button = %PauseButton
@onready var _log_label: Label = %LogLabel
@onready var _market_button: Button = %MarketButton
@onready var _breeds_button: Button = %BreedsButton
@onready var _back_button: Button = %BackButton
@onready var _fight_card_popup: Control = %FightCardPopup
@onready var _fight_card_label: Label = %FightCardLabel
@onready var _continue_button: Button = %ContinueButton
@onready var _decline_night_button: Button = %DeclineNightButton


func _ready() -> void:
	Audio.play_music(&"kennel")
	_speed_buttons = {1: %Speed1Button, 2: %Speed2Button, 4: %Speed4Button}
	for member: StaffData in StaffCatalog.all():
		var actor: YardActor = YARD_ACTOR.instantiate() as YardActor
		_yard.add_child(actor)
		actor.show_staff(member)
		actor.clicked.connect(_on_staff_clicked)
	GameState.dogs_changed.connect(_sync_dogs)
	GameState.money_changed.connect(_refresh_care.unbind(1))
	GameState.dog_cared.connect(_on_dog_cared)
	GameState.date_changed.connect(_refresh_countdown.unbind(2))
	GameState.speed_changed.connect(_refresh_time_buttons.unbind(1))
	GameState.paused_changed.connect(_refresh_time_buttons.unbind(1))
	GameState.day_passed.connect(_on_day_passed)
	GameState.week_started.connect(_on_week_started)
	GameState.fight_card_due.connect(_on_fight_card_due)
	GameState.event_resolved.connect(_on_event_resolved)
	_pet_button.pressed.connect(_on_pet_pressed)
	_treat_button.pressed.connect(_on_treat_pressed)
	_close_card_button.pressed.connect(_close_card)
	_pause_button.pressed.connect(_on_pause_pressed)
	for speed: int in _speed_buttons:
		_speed_buttons[speed].pressed.connect(_on_speed_pressed.bind(speed))
	_continue_button.pressed.connect(_on_continue_pressed)
	_decline_night_button.pressed.connect(_on_decline_night_pressed)
	_market_button.pressed.connect(_go_to.bind(MARKET_SCENE))
	_breeds_button.pressed.connect(_on_breeds_pressed)
	_back_button.pressed.connect(_go_to.bind(MAIN_MENU_SCENE))
	_fight_card_popup.hide()
	_drawer.hide()
	_log_label.text = "Click a dog or the staff. Press 1x to start the week."
	_sync_dogs()
	_refresh_countdown()
	_refresh_time_buttons()
	if GameState.clock.fight_card_pending:
		_on_fight_card_due(GameState.week)


func _unhandled_input(event: InputEvent) -> void:
	if _drawer.visible and event.is_action_pressed(&"ui_cancel"):
		_close_card()
		get_viewport().set_input_as_handled()


## Keeps one actor in the yard for every dog you own.
func _sync_dogs() -> void:
	var dogs: Array[DogData] = GameState.owned_dogs
	for dog: DogData in _dog_actors.keys():
		if not dog in dogs:
			_dog_actors[dog].queue_free()
			_dog_actors.erase(dog)
	for dog: DogData in dogs:
		if _dog_actors.has(dog):
			_dog_actors[dog].refresh()
			continue
		var actor: YardActor = YARD_ACTOR.instantiate() as YardActor
		var slot: int = _dog_actors.size()
		actor.position = Vector2(START_XS[slot % START_XS.size()], _quietest_lane())
		actor.walk_range = _walk_range()
		_yard.add_child(actor)
		actor.show_dog(dog)
		actor.clicked.connect(_on_dog_clicked)
		_dog_actors[dog] = actor
	if _selected != null and not _selected in dogs:
		_close_card()
	_refresh_care()
	_food_label.text = "Food $%d/day" % Economy.total_daily_food(dogs)
	_upkeep_label.text = "Training + vet $%d/week" % Economy.total_weekly_upkeep(dogs)


## The lane with the fewest dogs on it.
func _quietest_lane() -> float:
	var best: float = LANES[0]
	var fewest: int = -1
	for lane: float in LANES:
		var count: int = 0
		for dog: DogData in _dog_actors:
			if is_equal_approx(_dog_actors[dog].position.y, lane):
				count += 1
		if fewest < 0 or count < fewest:
			fewest = count
			best = lane
	return best


func _walk_range() -> Vector2:
	return WALK_RANGE_WITH_CARD if _drawer.visible else WALK_RANGE


func _select(dog: DogData) -> void:
	_selected = dog
	_drawer.show()
	for other: DogData in _dog_actors:
		var actor: YardActor = _dog_actors[other]
		actor.set_selected(other == dog)
		# Nobody hides behind the card.
		actor.walk_range = _walk_range()
		actor.come_into_range()
	_refresh_care()


func _close_card() -> void:
	_selected = null
	_drawer.hide()
	for dog: DogData in _dog_actors:
		_dog_actors[dog].set_selected(false)
		_dog_actors[dog].walk_range = _walk_range()


## The card and the two buttons under it.
func _refresh_care() -> void:
	if _selected == null:
		return
	_dog_card.show_dog(_selected)
	_pet_button.disabled = not GameState.can_pet(_selected)
	_treat_button.text = "Treat $%d" % KennelCare.TREAT_COST
	_treat_button.disabled = not GameState.can_treat(_selected)
	var notes: Array[String] = ["Loyalty %d" % _selected.loyalty]
	if _selected in GameState.petted_today:
		notes.append("petted today")
	if _selected in GameState.treated_today:
		notes.append("had a treat")
	_care_label.text = ", ".join(notes)


func _refresh_countdown() -> void:
	var days_left: int = GameState.DAYS_PER_WEEK - GameState.day
	if days_left <= 0:
		_fight_label.text = "Fight night is tonight"
	elif days_left == 1:
		_fight_label.text = "Fight night tomorrow"
	else:
		_fight_label.text = "Fight night in %d days" % days_left


func _refresh_time_buttons() -> void:
	var is_paused: bool = GameState.paused
	_pause_button.set_pressed_no_signal(is_paused)
	for speed: int in _speed_buttons:
		_speed_buttons[speed].set_pressed_no_signal(not is_paused and GameState.speed == speed)


func _on_dog_clicked(actor: YardActor) -> void:
	_select(actor.dog)
	Audio.play(&"bark")


func _on_staff_clicked(actor: YardActor) -> void:
	_staff_popup.open(actor.staff, _selected)


func _on_pet_pressed() -> void:
	if _selected != null and GameState.pet_dog(_selected):
		_log_label.text = "%s leans in for a scratch. Loyalty +%d" % [_selected.name, KennelCare.PET_LOYALTY]


func _on_treat_pressed() -> void:
	if _selected != null and GameState.give_treat(_selected):
		_log_label.text = "%s crunches a treat. Condition +%d%%" % [_selected.name, KennelCare.TREAT_CONDITION]


func _on_dog_cared(dog: DogData, care: StringName) -> void:
	if _dog_actors.has(dog):
		_dog_actors[dog].react(care)
	match care:
		&"checkup":
			_log_label.text = "%s had a check-up." % dog.name
		&"training":
			_log_label.text = "%s finished a drill with the coach." % dog.name
		&"feast":
			_log_label.text = "Steak night. Every bowl is licked clean."


func _on_event_resolved(active: ActiveEvent) -> void:
	_log_label.text = active.title()
	_refresh_time_buttons()


func _on_day_passed(food_cost: int) -> void:
	_log_label.text = "Food bill: -$%d" % food_cost
	for dog: DogData in _dog_actors:
		_dog_actors[dog].refresh()
	_refresh_care()


func _on_week_started(upkeep_cost: int) -> void:
	_log_label.text = "New week. Training + vet: -$%d" % upkeep_cost
	_refresh_time_buttons()


func _on_fight_card_due(card_week: int) -> void:
	var count: int = GameState.bouts.size()
	_fight_card_label.text = "Week %d fight card\n%d %s waiting at the arena." % [
		card_week, count, "bout is" if count == 1 else "bouts are",
	]
	_staff_popup.close()
	_fight_card_popup.show()
	_continue_button.grab_focus()
	Audio.play(&"bell")


func _on_pause_pressed() -> void:
	GameState.paused = true
	_refresh_time_buttons()


func _on_speed_pressed(speed: int) -> void:
	GameState.speed = speed
	GameState.paused = false


func _on_continue_pressed() -> void:
	get_tree().change_scene_to_file(FIGHT_CARD_SCENE)


## Stay home: the card goes on without you and the next week starts.
func _on_decline_night_pressed() -> void:
	GameState.decline_fight_night()
	get_tree().change_scene_to_file(KENNEL_SCENE)


func _on_breeds_pressed() -> void:
	BreedGuide.return_scene = KENNEL_SCENE
	_go_to(BREED_GUIDE_SCENE)


func _go_to(scene: String) -> void:
	GameState.paused = true
	GameState.autosave()
	get_tree().change_scene_to_file(scene)
