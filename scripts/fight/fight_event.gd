class_name FightEvent
extends RefCounted
## One beat of a simulated fight, in the order it happened.

enum Kind { ROUND_START, ATTACK, SECOND_WIND, ROUND_END, KNOCKOUT, DECISION }
enum Outcome { NONE, HIT, CRIT, MISS, BLOCK }

var kind: Kind = Kind.ATTACK
## 0 or 1: the fighter doing the thing (attacker, the one rallying, the winner).
var actor: int = 0
var outcome: Outcome = Outcome.NONE
var damage: int = 0
## True for a Speedster's quick second strike.
var follow_up: bool = false
var round_number: int = 1
## State after this event.
var hp: Array[int] = [0, 0]
var energy: Array[float] = [0.0, 0.0]
var hype: float = 0.0


func target() -> int:
	return 1 - actor
