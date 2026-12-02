class_name FightEvent
extends RefCounted
## Something that happened in a fight, in the order it happened. FightSim hands these
## out as they occur, so the arena can play a sound, a spark or a number for each.

enum Kind { START, ATTACK, KNOCKDOWN, SECOND_WIND, KNOCKOUT, DECISION }
enum Outcome { NONE, HIT, CRIT, MISS, BLOCK }

var kind: Kind = Kind.ATTACK
## 0 or 1: the fighter doing the thing (attacker, the one going down or getting up, the winner).
var actor: int = 0
var outcome: Outcome = Outcome.NONE
var damage: int = 0
## True for a Speedster's quick second bite.
var follow_up: bool = false
## Seconds since the opening bell.
var time: float = 0.0
## State after this event.
var hp: Array[int] = [0, 0]
var energy: Array[float] = [0.0, 0.0]
var hype: float = 0.0


func target() -> int:
	return 1 - actor
