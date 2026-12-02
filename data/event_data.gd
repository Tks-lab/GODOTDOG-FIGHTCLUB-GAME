class_name EventData
extends Resource
## A random event that can interrupt the week: who it is about, when it may
## happen, and the choices it offers. Instances live in data/events/.

enum Category { POLICE, BOOKIE, RIVAL, KENNEL }

const CATEGORY_NAMES: Dictionary[Category, String] = {
	Category.POLICE: "POLICE",
	Category.BOOKIE: "BOOKIE",
	Category.RIVAL: "RIVAL KENNEL",
	Category.KENNEL: "KENNEL",
}

@export var id: StringName = &""
@export var category: Category = Category.KENNEL
@export var title: String = ""
## May use {dog}, {breed}, {rival}, {amount}.
@export_multiline var body: String = ""
@export var choices: Array[EventChoice] = []

@export_group("When it can happen")
## Relative chance of being picked among eligible events.
@export_range(0.0, 10.0) var weight: float = 1.0
@export var min_week: int = 1
@export_range(0.0, 100.0) var min_heat: float = 0.0
@export_range(0.0, 100.0) var max_heat: float = 100.0
## Only when the player has this much money or less. -1 = no limit.
@export var max_money: int = -1
## Never picked at random; the game triggers it directly (the police shutdown).
@export var forced_only: bool = false

@export_group("Who it involves")
## Picks one of the player's dogs for {dog}.
@export var needs_dog: bool = false
## Needs at least two dogs, so one can leave.
@export var needs_spare_dog: bool = false
## Needs a free kennel slot; a stray is generated for {breed}.
@export var needs_kennel_space: bool = false
## Generates a rival kennel name for {rival} and a rival dog.
@export var needs_rival: bool = false


func category_name() -> String:
	return CATEGORY_NAMES[category]
