class_name FightResult
extends RefCounted
## Outcome of FightSim.simulate(): who won, how, and every event for playback.

var winner: int = 0
var knockout: bool = false
var rounds: int = 0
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
