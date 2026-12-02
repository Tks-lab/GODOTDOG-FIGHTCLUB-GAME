class_name EventCatalog
extends RefCounted
## Every random event in the game.

const EVENT_PATHS: Array[String] = [
	"res://data/events/police_patrol.tres",
	"res://data/events/police_raid.tres",
	"res://data/events/police_shutdown.tres",
	"res://data/events/bookie_tip.tres",
	"res://data/events/bookie_loan.tres",
	"res://data/events/bookie_fix.tres",
	"res://data/events/rival_challenge.tres",
	"res://data/events/rival_offer.tres",
	"res://data/events/gate_left_open.tres",
	"res://data/events/stray_at_door.tres",
	"res://data/events/butcher_sponsor.tres",
	"res://data/events/extra_training.tres",
	"res://data/events/off_his_food.tres",
	"res://data/events/fan_envelope.tres",
]
## Triggered directly when police heat gets too high.
const SHUTDOWN_EVENT: StringName = &"police_shutdown"


static func all() -> Array[EventData]:
	var events: Array[EventData] = []
	for path: String in EVENT_PATHS:
		var event: EventData = load(path) as EventData
		if event == null:
			push_error("Event missing or not an EventData: %s" % path)
			continue
		events.append(event)
	return events


static func by_id(id: StringName) -> EventData:
	for event: EventData in all():
		if event.id == id:
			return event
	return null
