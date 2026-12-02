class_name EventOutcome
extends Resource
## What happens after a choice in a random event. Numbers are changes, not totals.
## Text may use {dog}, {breed}, {rival}, {amount}.

enum Special {
	NONE,
	## Winning bets pay more this week. `special_amount` is the multiplier.
	ODDS_BOOST,
	## The event's dog cannot fight this week.
	BENCH_DOG,
	## Adds a bout for the event's dog against the rival, at double purse.
	GRUDGE_MATCH,
	## The event's dog is sold for the offer shown in the event.
	SELL_DOG,
	## The stray in the event joins the kennel.
	ADD_STRAY,
	## `special_amount` dollars are owed after fight night.
	DEBT,
	## The house pays off the kennel's debt (money is raised to zero before `money`
	## is added). In return it keeps part of this week's purses: `special_amount`
	## is the share the kennel still gets.
	BAILOUT,
}

@export_multiline var text: String = ""
@export var money: int = 0

@export_group("Effect on the event's dog")
@export var dog_health: int = 0
@export var dog_loyalty: int = 0
@export var dog_temper: int = 0
@export var dog_xp: int = 0
@export var dog_max_hp: int = 0
@export var dog_damage: int = 0
@export var dog_stamina: int = 0
@export var dog_speed: int = 0

@export_group("Other")
## Condition change for every dog in the kennel.
@export var all_dogs_health: int = 0
@export var special: Special = Special.NONE
@export var special_amount: float = 0.0
