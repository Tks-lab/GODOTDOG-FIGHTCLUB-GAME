class_name EventPicker
extends RefCounted
## Pure rules for which random event happens. No nodes, no globals; RNG passed in.

## Chance per day that something happens.
const DAILY_CHANCE: float = 0.25
const MAX_PER_WEEK: int = 2
## An event cannot come back until this many other events have happened.
const REPEAT_GAP: int = 6
## Police events get more likely as heat rises: weight x (base + heat / scale).
const POLICE_WEIGHT_BASE: float = 0.4
const POLICE_HEAT_SCALE: float = 35.0


## The situation an event is picked for.
class Context:
	extends RefCounted
	var week: int = 1
	var heat: float = 0.0
	var money: int = 0
	var dog_count: int = 0
	var kennel_capacity: int = 0
	var recent_ids: Array[StringName] = []


static func is_eligible(event: EventData, context: Context) -> bool:
	if event.forced_only or event.choices.is_empty():
		return false
	if context.week < event.min_week:
		return false
	if context.heat < event.min_heat or context.heat > event.max_heat:
		return false
	if event.max_money >= 0 and context.money > event.max_money:
		return false
	if event.needs_dog and context.dog_count < 1:
		return false
	if event.needs_spare_dog and context.dog_count < 2:
		return false
	if event.needs_kennel_space and context.dog_count >= context.kennel_capacity:
		return false
	return not event.id in context.recent_ids


static func weight_of(event: EventData, context: Context) -> float:
	if event.category == EventData.Category.POLICE:
		return event.weight * (POLICE_WEIGHT_BASE + context.heat / POLICE_HEAT_SCALE)
	return event.weight


static func eligible(events: Array[EventData], context: Context) -> Array[EventData]:
	var result: Array[EventData] = []
	for event: EventData in events:
		if is_eligible(event, context):
			result.append(event)
	return result


## Weighted random pick among eligible events, or null if none fit.
static func pick(events: Array[EventData], context: Context, rng: RandomNumberGenerator) -> EventData:
	var pool: Array[EventData] = eligible(events, context)
	var total: float = 0.0
	for event: EventData in pool:
		total += weight_of(event, context)
	if pool.is_empty() or total <= 0.0:
		return null
	var roll: float = rng.randf() * total
	for event: EventData in pool:
		roll -= weight_of(event, context)
		if roll <= 0.0:
			return event
	return pool.back()


## Rolls the dice on a gamble: returns the outcome that happens.
static func roll_outcome(choice: EventChoice, rng: RandomNumberGenerator) -> EventOutcome:
	if choice.is_gamble() and rng.randf() >= choice.success_chance:
		return choice.fail_outcome
	return choice.outcome


## Adds an event id to the memory of recent events, dropping the oldest.
static func remember(recent_ids: Array[StringName], id: StringName) -> void:
	recent_ids.append(id)
	while recent_ids.size() > REPEAT_GAP:
		recent_ids.pop_front()
