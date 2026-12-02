class_name SaveGame
extends Resource
## One saved run: everything GameState needs to carry on where the player left off.
## GameState writes it (save_game) and reads it back (load_game); nothing else should.
## Lists that point at kennel dogs hold their positions in `owned_dogs`.

const VERSION: int = 1

## Saves from another version of the game are not loaded.
@export var version: int = VERSION

@export_group("Calendar")
@export var week: int = 1
@export_range(1, 7) var day: int = 1
## Seconds into the current day.
@export var day_elapsed: float = 0.0
@export var speed: int = 1
## Saved on day 7 with the fight card still to come.
@export var fight_night: bool = false

@export_group("Kennel")
@export var money: int = 0
@export var owned_dogs: Array[DogData] = []
@export var market_stock: Array[DogData] = []

@export_group("This week")
@export var events_this_week: int = 0
@export var recent_event_ids: Array[StringName] = []
@export var odds_boost: float = 1.0
@export var purse_share: float = 1.0
@export var debt_due: int = 0
@export var benched: Array[int] = []
## Accepted grudge matches: the kennel dog, the rival's dog and the rival kennel.
@export var grudge_dogs: Array[int] = []
@export var grudge_opponents: Array[DogData] = []
@export var grudge_rivals: Array[String] = []

@export_group("Care given")
@export var petted: Array[int] = []
@export var treated: Array[int] = []
@export var checked: Array[int] = []
@export var trained: Array[int] = []
@export var feast_served: bool = false

@export_group("Money trouble")
## The last week the house came round about the debt, and the last week it paid it off.
@export var red_notice_week: int = 0
@export var bailout_week: int = 0

@export_group("Dice")
@export var rng_seed: int = 0
@export var rng_state: int = 0


## False for a save that is from another version or is missing something a run needs.
func is_valid() -> bool:
	if version != VERSION or week < 1 or day < 1 or day > WeekClock.DAYS_PER_WEEK:
		return false
	if owned_dogs.is_empty():
		return false
	for dog: DogData in owned_dogs + market_stock + grudge_opponents:
		if dog == null or dog.breed == null:
			return false
	return grudge_dogs.size() == grudge_opponents.size() and grudge_dogs.size() == grudge_rivals.size()
