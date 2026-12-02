class_name FightResult
extends RefCounted
## Outcome of a FightSim: who won, how, how long it took, and everything that happened.

var winner: int = 0
var knockout: bool = false
## Seconds from the opening bell to the finish.
var duration: float = 0.0
var events: Array[FightEvent] = []
var start_hp: Array[int] = [0, 0]
var max_hp: Array[int] = [0, 0]
var final_hp: Array[int] = [0, 0]
var damage_dealt: Array[int] = [0, 0]
var hits: Array[int] = [0, 0]
## Crowd excitement, 0-100.
var hype: float = 0.0


func loser() -> int:
	return 1 - winner


## Share of its starting HP a fighter lost, 0.0-1.0.
func damage_taken_fraction(index: int) -> float:
	if start_hp[index] <= 0:
		return 1.0
	return clampf(float(start_hp[index] - final_hp[index]) / float(start_hp[index]), 0.0, 1.0)


## "34 seconds", for result lines.
func duration_text() -> String:
	return "%d seconds" % maxi(1, roundi(duration))
