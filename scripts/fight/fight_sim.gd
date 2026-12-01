class_name FightSim
extends RefCounted
## Pure fight simulation: two DogData in, a FightResult with a full event log out.
## No nodes, no globals; all randomness comes from the RNG you pass in.
##
## How the four stats work:
##   HP       what you can lose before a knockout
##   Damage   size of each hit
##   Speed    how often you act, and how often you connect
##   Stamina  how slowly you tire; tired dogs hit softer and act slower
##
## Styles:
##   Tank       takes less damage and sometimes blocks half of a hit
##   Biter      lands big hits (crits) far more often
##   Speedster  dodges more and sometimes adds a quick second strike

const ROUNDS: int = 4
const ACTIONS_PER_ROUND: int = 10
const METER_FULL: float = 100.0

const DAMAGE_SCALE: float = 0.2
const DAMAGE_SPREAD: float = 0.15
## A dog on empty energy hits at this fraction of its power.
const TIRED_DAMAGE_FLOOR: float = 0.4
const TIRED_SPEED_FLOOR: float = 0.55
## Flat part of the action rate, so Speed matters without deciding everything.
const SPEED_BASE: float = 25.0

const ENERGY_MAX: float = 100.0
const ENERGY_COST: float = 14.0
## Cost multiplier is (ENERGY_COST_CEILING - stamina / 100): fit dogs pay far less per attack.
const ENERGY_COST_CEILING: float = 1.7
const ROUND_RECOVERY_BASE: float = 10.0
const ROUND_RECOVERY_PER_STAMINA: float = 0.2

const BASE_ACCURACY: float = 0.82
const ACCURACY_PER_SPEED: float = 0.006
const ACCURACY_MIN: float = 0.4
const ACCURACY_MAX: float = 0.95
const BASE_CRIT: float = 0.08
const CRIT_MULTIPLIER: float = 1.5
## Hot-headed dogs swing wilder: more big hits, fewer clean ones.
const TEMPER_EFFECT: float = 0.001

const TANK_DAMAGE_TAKEN: float = 0.88
const TANK_BLOCK_CHANCE: float = 0.15
const BLOCK_MULTIPLIER: float = 0.5
const BITER_CRIT_BONUS: float = 0.12
const SPEEDSTER_DODGE: float = 0.06
const SPEEDSTER_FOLLOW_UP_CHANCE: float = 0.18
const FOLLOW_UP_MULTIPLIER: float = 0.5

## A loyal dog may get up once from a knockout blow.
const SECOND_WIND_LOYALTY_DIVISOR: float = 300.0
const SECOND_WIND_HP: float = 0.12

const HYPE_HIT: float = 0.6
const HYPE_CRIT: float = 4.0
const HYPE_MISS: float = 0.8
const HYPE_BLOCK: float = 1.2
const HYPE_SECOND_WIND: float = 14.0
const HYPE_KNOCKOUT: float = 16.0
const HYPE_CLOSE_FIGHT: float = 18.0
const HYPE_MAX: float = 100.0

var _dogs: Array[DogData] = []
var _rng: RandomNumberGenerator
var _hp: Array[int] = [0, 0]
var _energy: Array[float] = [ENERGY_MAX, ENERGY_MAX]
var _meter: Array[float] = [0.0, 0.0]
var _second_wind_used: Array[bool] = [false, false]
var _round: int = 1
var _result: FightResult


static func simulate(dog_a: DogData, dog_b: DogData, rng: RandomNumberGenerator) -> FightResult:
	var sim: FightSim = FightSim.new()
	return sim._run(dog_a, dog_b, rng)


func _run(dog_a: DogData, dog_b: DogData, rng: RandomNumberGenerator) -> FightResult:
	_dogs = [dog_a, dog_b]
	_rng = rng
	_result = FightResult.new()
	for i: int in 2:
		_hp[i] = maxi(_dogs[i].current_hp(), 1)
		_result.start_hp[i] = _hp[i]
		_result.max_hp[i] = _dogs[i].max_hp
		_meter[i] = rng.randf_range(0.0, METER_FULL * 0.4)
	for round_number: int in range(1, ROUNDS + 1):
		_round = round_number
		_result.rounds = round_number
		_log(FightEvent.Kind.ROUND_START, 0)
		for action: int in ACTIONS_PER_ROUND:
			var actor: int = _next_actor()
			if _attack(actor, false):
				return _finish(actor, true)
			if _dogs[actor].archetype == DogData.Archetype.SPEEDSTER and _rng.randf() < SPEEDSTER_FOLLOW_UP_CHANCE:
				if _attack(actor, true):
					return _finish(actor, true)
		for i: int in 2:
			_energy[i] = minf(ENERGY_MAX, _energy[i] + ROUND_RECOVERY_BASE + _dogs[i].stamina * ROUND_RECOVERY_PER_STAMINA)
		_log(FightEvent.Kind.ROUND_END, 0)
	return _finish(_judges_pick(), false)


## Fills both action meters until one is full; that dog acts next.
func _next_actor() -> int:
	while _meter[0] < METER_FULL and _meter[1] < METER_FULL:
		for i: int in 2:
			var freshness: float = TIRED_SPEED_FLOOR + (1.0 - TIRED_SPEED_FLOOR) * _energy[i] / ENERGY_MAX
			_meter[i] += (SPEED_BASE + _dogs[i].speed) * freshness * 0.1
	var actor: int = 0 if _meter[0] >= _meter[1] else 1
	_meter[actor] -= METER_FULL
	return actor


## Resolves one attack. Returns true if it ended the fight.
func _attack(actor: int, follow_up: bool) -> bool:
	var target: int = 1 - actor
	var attacker: DogData = _dogs[actor]
	var defender: DogData = _dogs[target]
	var event: FightEvent = FightEvent.new()
	event.kind = FightEvent.Kind.ATTACK
	event.actor = actor
	event.follow_up = follow_up
	if not follow_up:
		_energy[actor] = maxf(0.0, _energy[actor] - ENERGY_COST * (ENERGY_COST_CEILING - attacker.stamina / 100.0))

	var wildness: float = (attacker.temper - 50) * TEMPER_EFFECT
	var accuracy: float = BASE_ACCURACY + (attacker.speed - defender.speed) * ACCURACY_PER_SPEED - wildness
	if defender.archetype == DogData.Archetype.SPEEDSTER:
		accuracy -= SPEEDSTER_DODGE
	if _rng.randf() > clampf(accuracy, ACCURACY_MIN, ACCURACY_MAX):
		event.outcome = FightEvent.Outcome.MISS
		_result.hype += HYPE_MISS
		_push(event)
		return false

	var freshness: float = TIRED_DAMAGE_FLOOR + (1.0 - TIRED_DAMAGE_FLOOR) * _energy[actor] / ENERGY_MAX
	var power: float = attacker.damage * DAMAGE_SCALE * freshness
	power *= _rng.randf_range(1.0 - DAMAGE_SPREAD, 1.0 + DAMAGE_SPREAD)
	event.outcome = FightEvent.Outcome.HIT
	var crit_chance: float = BASE_CRIT + wildness
	if attacker.archetype == DogData.Archetype.BITER:
		crit_chance += BITER_CRIT_BONUS
	if _rng.randf() < crit_chance:
		power *= CRIT_MULTIPLIER
		event.outcome = FightEvent.Outcome.CRIT
	if follow_up:
		power *= FOLLOW_UP_MULTIPLIER
	if defender.archetype == DogData.Archetype.TANK:
		power *= TANK_DAMAGE_TAKEN
		if _rng.randf() < TANK_BLOCK_CHANCE:
			power *= BLOCK_MULTIPLIER
			event.outcome = FightEvent.Outcome.BLOCK

	event.damage = maxi(1, roundi(power))
	_hp[target] = maxi(0, _hp[target] - event.damage)
	_result.damage_dealt[actor] += event.damage
	_result.hits[actor] += 1
	match event.outcome:
		FightEvent.Outcome.CRIT:
			_result.hype += HYPE_CRIT
		FightEvent.Outcome.BLOCK:
			_result.hype += HYPE_BLOCK
		_:
			_result.hype += HYPE_HIT
	_push(event)

	if _hp[target] > 0:
		return false
	if not _second_wind_used[target] and _rng.randf() < defender.loyalty / SECOND_WIND_LOYALTY_DIVISOR:
		_second_wind_used[target] = true
		_hp[target] = maxi(1, roundi(defender.max_hp * SECOND_WIND_HP))
		_result.hype += HYPE_SECOND_WIND
		_log(FightEvent.Kind.SECOND_WIND, target)
		return false
	return true


## No knockout: the dog with more of its HP left wins, then damage dealt, then a coin flip.
func _judges_pick() -> int:
	var left_a: float = float(_hp[0]) / float(_dogs[0].max_hp)
	var left_b: float = float(_hp[1]) / float(_dogs[1].max_hp)
	if not is_equal_approx(left_a, left_b):
		return 0 if left_a > left_b else 1
	if _result.damage_dealt[0] != _result.damage_dealt[1]:
		return 0 if _result.damage_dealt[0] > _result.damage_dealt[1] else 1
	return _rng.randi_range(0, 1)


func _finish(winner: int, knockout: bool) -> FightResult:
	_result.winner = winner
	_result.knockout = knockout
	if knockout:
		_result.hype += HYPE_KNOCKOUT
	var winner_left: float = float(_hp[winner]) / float(_dogs[winner].max_hp)
	if winner_left < 0.35:
		_result.hype += HYPE_CLOSE_FIGHT
	_result.hype = minf(_result.hype, HYPE_MAX)
	_log(FightEvent.Kind.KNOCKOUT if knockout else FightEvent.Kind.DECISION, winner)
	_result.final_hp = _hp.duplicate()
	return _result


func _log(kind: FightEvent.Kind, actor: int) -> void:
	var event: FightEvent = FightEvent.new()
	event.kind = kind
	event.actor = actor
	_push(event)


func _push(event: FightEvent) -> void:
	event.round_number = _round
	event.hp = _hp.duplicate()
	event.energy = _energy.duplicate()
	event.hype = minf(_result.hype, HYPE_MAX)
	_result.events.append(event)
