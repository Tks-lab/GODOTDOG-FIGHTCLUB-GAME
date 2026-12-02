class_name EventChoice
extends Resource
## One button in a random event.

@export var label: String = ""
## The choice is greyed out unless the player has at least this much money.
@export var requires_money: int = 0
## Chance that `outcome` happens. Otherwise `fail_outcome` does.
@export_range(0.0, 1.0) var success_chance: float = 1.0
@export var outcome: EventOutcome
## Only used when success_chance is below 1.
@export var fail_outcome: EventOutcome


func is_gamble() -> bool:
	return success_chance < 1.0 and fail_outcome != null
