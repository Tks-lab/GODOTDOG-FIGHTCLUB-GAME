class_name FightSim
extends RefCounted
## Pure real-time fight simulation. Two dogs share a strip of floor; they close in,
## wind up, bite, dodge, block, back off to catch their breath and get pushed around
## until one is knocked out or the bell goes. No nodes, no globals; all randomness
## comes from the RNG you pass in.
##
## It runs in fixed ticks, so a fight is the same whether it is watched at any
## frame rate (advance) or decided in one go (simulate).
##
##   var sim := FightSim.start(dog_a, dog_b, rng)
##   for event in sim.advance(delta): ...   # every frame; then draw from sim.x, sim.state
##   sim.order(0, FightSim.Stance.PRESS)    # a shout from the corner
##
## How the four stats work:
##   HP       what you can lose before a knockout
##   Damage   size of each bite
##   Speed    how fast you move, wind up and attack again, and how often you connect or dodge
##   Stamina  how cheap attacks are and how fast breath comes back; tired dogs are slow, soft and easy to hit
##
## Styles:
##   Tank       takes less damage and sometimes blocks half of a hit
##   Biter      lands big hits (crits) far more often
##   Speedster  dodges more and sometimes adds a quick second bite

## What a fighter is doing right now.
enum State { FREE, WINDUP, STRIKE, RECOVER, DODGE, BLOCK, STAGGER, DOWN, OUT }
## How a fighter is fighting. AUTO is only an order: "you decide".
enum Stance { AUTO, PRESS, STEADY, GUARD }

const TICK: float = 0.05
## The bell: with no knockout by now, the judges decide.
const FIGHT_SECONDS: float = 60.0

# --- The floor, in pixels. Fighter 0 is always on the left and faces right. ---
const FLOOR_WIDTH: float = 440.0
const START_INSET: float = 70.0
## A dog this close to the wall behind it has no room to dodge.
const WALL_MARGIN: float = 18.0
## The two never stand closer than this, nose to nose.
const MIN_GAP: float = 72.0
## A bite can start when the gap is this small; it lunges LUNGE further.
const REACH: float = 104.0
const LUNGE: float = 22.0
const GUARD_GAP: float = 56.0
const REST_GAP: float = 22.0
const MOVE_BASE: float = 34.0
const MOVE_PER_SPEED: float = 0.55
const RETREAT_SHARE: float = 0.7
const DODGE_SPEED: float = 170.0
const DODGE_MOVE_TIME: float = 0.22
const KNOCK_SPEED: float = 110.0
const KNOCK_DECAY: float = 0.72

# --- Timing, in seconds. ---
const WINDUP_BASE: float = 0.44
const WINDUP_PER_SPEED: float = 0.002
const STRIKE_TIME: float = 0.1
const RECOVER_TIME: float = 0.4
const COOLDOWN_BASE: float = 1.5
const COOLDOWN_PER_SPEED: float = 0.008
const DODGE_TAIL: float = 0.12
const BLOCK_TAIL: float = 0.14
const STAGGER_TIME: float = 0.28
const DOWN_TIME: float = 1.7
const THINK_MIN: float = 0.35
const THINK_MAX: float = 0.8
## A dog starts closing in this long before its next bite is ready.
const APPROACH_LEAD: float = 0.35
## Slowest and fastest a corner shout is obeyed (loyalty 0 and 100).
const OBEY_SLOWEST: float = 1.3
const OBEY_FASTEST: float = 0.25

# --- Stances: [AUTO (unused), PRESS, STEADY, GUARD]. ---
## Chance per tick to start a bite when one is ready and in reach.
const START_CHANCE: Array[float] = [0.0, 0.7, 0.4, 0.22]
const COOLDOWN_FACTOR: Array[float] = [1.0, 0.78, 1.0, 1.5]
## Added to the accuracy of bites aimed at a dog in this stance.
const STANCE_OPENING: Array[float] = [0.0, 0.06, 0.0, -0.1]
const GUARD_BLOCK_CHANCE: float = 0.12
const GUARD_REGEN: float = 1.25
## An AUTO dog covers up below TIRED_ENERGY and stays covered until RESTED_ENERGY.
const TIRED_ENERGY: float = 22.0
const RESTED_ENERGY: float = 50.0
const PRESS_CHANCE: float = 0.15
const PRESS_PER_TEMPER: float = 0.006
const HURT_FRACTION: float = 0.3

# --- Damage and energy. ---
const DAMAGE_SCALE: float = 0.175
const DAMAGE_SPREAD: float = 0.15
## A dog on empty energy hits at this fraction of its power and moves at this fraction of its pace.
const TIRED_DAMAGE_FLOOR: float = 0.4
const TIRED_SPEED_FLOOR: float = 0.55
const ENERGY_MAX: float = 100.0
const ENERGY_COST: float = 14.0
## Cost multiplier is (ENERGY_COST_CEILING - stamina / 100): fit dogs pay far less per attack.
const ENERGY_COST_CEILING: float = 1.7
const DODGE_COST: float = 4.0
const REGEN_BASE: float = 2.6
const REGEN_PER_STAMINA: float = 0.04
const REST_BONUS: float = 1.5

const BASE_ACCURACY: float = 0.64
const ACCURACY_PER_SPEED: float = 0.006
const ACCURACY_MIN: float = 0.35
const ACCURACY_MAX: float = 0.96
const CORNERED_BONUS: float = 0.08
## A dog that is busy (winding up, recovering, staggered) cannot see a bite coming.
const CAUGHT_BONUS: float = 0.1
## A dog with no breath left is this much easier to hit.
const TIRED_TARGET_BONUS: float = 0.1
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
const FOLLOW_UP_WINDUP: float = 0.5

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

# --- Read these to draw the fight. ---
var dogs: Array[DogData] = []
## Seconds since the opening bell.
var time: float = 0.0
var finished: bool = false
var result: FightResult
## Where each fighter stands on the floor (0 to FLOOR_WIDTH), now and one tick ago.
var x: Array[float] = [0.0, 0.0]
var prev_x: Array[float] = [0.0, 0.0]
var hp: Array[int] = [0, 0]
var energy: Array[float] = [ENERGY_MAX, ENERGY_MAX]
var state: Array[State] = [State.FREE, State.FREE]
## The stance each fighter is in, and the last order shouted at it.
var stance: Array[Stance] = [Stance.STEADY, Stance.STEADY]
var orders: Array[Stance] = [Stance.AUTO, Stance.AUTO]
var hype: float = 0.0

var _rng: RandomNumberGenerator
var _timer: Array[float] = [0.0, 0.0]
var _state_length: Array[float] = [0.0, 0.0]
var _cooldown: Array[float] = [0.0, 0.0]
var _think: Array[float] = [0.0, 0.0]
var _goal_gap: Array[float] = [0.0, 0.0]
var _knock: Array[float] = [0.0, 0.0]
var _obey_at: Array[float] = [0.0, 0.0]
var _heard: Array[bool] = [true, true]
var _sure_hit: Array[bool] = [false, false]
var _follow_up: Array[bool] = [false, false]
var _wants_follow_up: Array[bool] = [false, false]
var _second_wind_used: Array[bool] = [false, false]
var _ticks: int = 0
var _carry: float = 0.0
var _fresh: Array[FightEvent] = []


## Decides a whole fight at once.
static func simulate(dog_a: DogData, dog_b: DogData, rng: RandomNumberGenerator) -> FightResult:
	var sim: FightSim = FightSim.start(dog_a, dog_b, rng)
	sim.run_to_end()
	return sim.result


## Puts two dogs on the floor, ready for the bell.
static func start(dog_a: DogData, dog_b: DogData, rng: RandomNumberGenerator) -> FightSim:
	var sim: FightSim = FightSim.new()
	sim._begin(dog_a, dog_b, rng)
	return sim


## Moves the fight on by `delta` seconds and returns what happened in that time.
func advance(delta: float) -> Array[FightEvent]:
	if not finished:
		_carry += delta
		while _carry >= TICK and not finished:
			_carry -= TICK
			_tick()
	return _take_fresh()


## Plays out the rest of the fight in one go and returns what happened.
func run_to_end() -> Array[FightEvent]:
	while not finished:
		_tick()
	_carry = 0.0
	return _take_fresh()


## Each event is handed out once.
func _take_fresh() -> Array[FightEvent]:
	var happened: Array[FightEvent] = _fresh
	_fresh = []
	return happened


## A shout from the corner. The dog picks it up after a moment; loyal dogs listen sooner.
func order(index: int, new_stance: Stance) -> void:
	orders[index] = new_stance
	var delay: float = lerpf(OBEY_SLOWEST, OBEY_FASTEST, clampf(dogs[index].loyalty / 100.0, 0.0, 1.0))
	if new_stance == Stance.AUTO:
		delay = 0.0
	_obey_at[index] = time + delay
	_heard[index] = false


## How long until fighter `index` does what it was told (0 when it already is).
func obey_delay(index: int) -> float:
	return maxf(0.0, _obey_at[index] - time)


## Where a fighter is between the last two ticks, for smooth drawing.
func drawn_x(index: int) -> float:
	var blend: float = 1.0 if finished else clampf(_carry / TICK, 0.0, 1.0)
	return lerpf(prev_x[index], x[index], blend)


## How far through its current state a fighter is, 0.0-1.0.
func state_progress(index: int) -> float:
	if _state_length[index] <= 0.0:
		return 1.0
	return clampf(1.0 - _timer[index] / _state_length[index], 0.0, 1.0)


func seconds_left() -> float:
	return maxf(0.0, FIGHT_SECONDS - time)


func is_cornered(index: int) -> bool:
	if index == 0:
		return x[0] <= WALL_MARGIN
	return x[1] >= FLOOR_WIDTH - WALL_MARGIN


# --- The fight ---


func _begin(dog_a: DogData, dog_b: DogData, rng: RandomNumberGenerator) -> void:
	dogs = [dog_a, dog_b]
	_rng = rng
	result = FightResult.new()
	x = [START_INSET, FLOOR_WIDTH - START_INSET]
	prev_x = x.duplicate()
	for i: int in 2:
		hp[i] = maxi(dogs[i].current_hp(), 1)
		result.start_hp[i] = hp[i]
		result.max_hp[i] = dogs[i].max_hp
		_think[i] = rng.randf_range(0.1, 0.5)
		_cooldown[i] = rng.randf_range(0.3, 0.9)
		_goal_gap[i] = REACH + 20.0
	_log(FightEvent.Kind.START, 0)


func _tick() -> void:
	time += TICK
	_ticks += 1
	prev_x[0] = x[0]
	prev_x[1] = x[1]
	var gap: float = x[1] - x[0]
	for i: int in 2:
		_cooldown[i] -= TICK
		if state[i] == State.DOWN or state[i] == State.OUT:
			continue
		var regen: float = REGEN_BASE + dogs[i].stamina * REGEN_PER_STAMINA
		if state[i] == State.FREE and gap > REACH + REST_GAP:
			regen *= REST_BONUS
		if stance[i] == Stance.GUARD:
			regen *= GUARD_REGEN
		energy[i] = minf(ENERGY_MAX, energy[i] + regen * TICK)
	# Take turns at going first, so neither side wins every dead heat.
	var first: int = _ticks & 1
	_update(first)
	if not finished:
		_update(1 - first)
	if finished:
		return
	_keep_apart()
	if time >= FIGHT_SECONDS - TICK * 0.5:
		_finish(_judges_pick(), false)


func _update(i: int) -> void:
	var other: int = 1 - i
	var side: float = 1.0 if i == 0 else -1.0
	match state[i]:
		State.FREE:
			_update_free(i, other, side)
		State.WINDUP:
			_timer[i] -= TICK
			if _timer[i] <= 0.0:
				_strike(i, other)
		State.STRIKE:
			_timer[i] -= TICK
			x[i] += side * (LUNGE / STRIKE_TIME) * TICK
			if _timer[i] <= 0.0:
				if _wants_follow_up[i] and state[other] != State.DOWN and state[other] != State.OUT:
					_wind_up(i, other, true)
				else:
					_enter(i, State.RECOVER, RECOVER_TIME / _pace(i))
		State.RECOVER, State.BLOCK:
			_timer[i] -= TICK
			if _timer[i] <= 0.0:
				_enter(i, State.FREE, 0.0)
		State.DODGE:
			_timer[i] -= TICK
			if _state_length[i] - _timer[i] <= DODGE_MOVE_TIME:
				x[i] -= side * DODGE_SPEED * TICK
			if _timer[i] <= 0.0:
				_enter(i, State.FREE, 0.0)
		State.STAGGER:
			_timer[i] -= TICK
			x[i] -= side * _knock[i] * TICK
			_knock[i] *= KNOCK_DECAY
			if _timer[i] <= 0.0:
				_enter(i, State.FREE, 0.0)
		State.DOWN:
			_timer[i] -= TICK
			if _timer[i] <= 0.0:
				hp[i] = maxi(1, roundi(dogs[i].max_hp * SECOND_WIND_HP))
				hype += HYPE_SECOND_WIND
				_cooldown[i] = 0.4
				_enter(i, State.FREE, 0.0)
				_log(FightEvent.Kind.SECOND_WIND, i)
		_:
			pass


## A free dog thinks, bites if it can, and otherwise keeps the gap it wants.
func _update_free(i: int, other: int, side: float) -> void:
	_think[i] -= TICK
	# The moment a shout sinks in, the dog stops and thinks again.
	if not _heard[i] and time >= _obey_at[i] - TICK * 0.5:
		_heard[i] = true
		_think[i] = 0.0
	if _think[i] <= 0.0:
		_decide(i, other)
	var gap: float = x[1] - x[0]
	var foe_down: bool = state[other] == State.DOWN or state[other] == State.OUT
	var ready: bool = not foe_down and _cooldown[i] <= APPROACH_LEAD and energy[i] >= _attack_cost(i) * 0.5
	if ready and _cooldown[i] <= 0.0 and gap <= REACH and _rng.randf() < START_CHANCE[stance[i]]:
		_wind_up(i, other, false)
		return
	var goal: float = _goal_gap[i]
	if foe_down:
		goal = REACH + 50.0
	elif ready and stance[i] != Stance.GUARD:
		goal = REACH - 8.0
	var pace: float = (MOVE_BASE + dogs[i].speed * MOVE_PER_SPEED) * _pace(i)
	if gap > goal + 3.0:
		x[i] += side * pace * TICK
	elif gap < goal - 3.0:
		x[i] -= side * pace * RETREAT_SHARE * TICK


## Picks a stance (the corner's order, or its own idea) and how close to stand.
func _decide(i: int, other: int) -> void:
	_think[i] = _rng.randf_range(THINK_MIN, THINK_MAX)
	if orders[i] != Stance.AUTO and _heard[i]:
		stance[i] = orders[i]
	else:
		stance[i] = _own_idea(i, other)
	match stance[i]:
		Stance.PRESS:
			_goal_gap[i] = REACH - 10.0
		Stance.GUARD:
			_goal_gap[i] = REACH + GUARD_GAP
		_:
			_goal_gap[i] = REACH + _rng.randf_range(8.0, 40.0)


func _own_idea(i: int, other: int) -> Stance:
	if energy[i] < TIRED_ENERGY:
		return Stance.GUARD
	if stance[i] == Stance.GUARD and orders[i] == Stance.AUTO and energy[i] < RESTED_ENERGY:
		return Stance.GUARD
	var smells_blood: bool = energy[other] < TIRED_ENERGY or hp[other] < dogs[other].max_hp * HURT_FRACTION
	if smells_blood or _rng.randf() < PRESS_CHANCE + (dogs[i].temper - 50) * PRESS_PER_TEMPER:
		return Stance.PRESS
	return Stance.STEADY


## Starts a bite. If the other dog is free to react, it decides here whether it
## dodges, blocks or is simply too slow.
func _wind_up(i: int, other: int, follow_up: bool) -> void:
	if not follow_up:
		energy[i] = maxf(0.0, energy[i] - _attack_cost(i))
	var length: float = (WINDUP_BASE - dogs[i].speed * WINDUP_PER_SPEED) / _pace(i)
	if follow_up:
		length *= FOLLOW_UP_WINDUP
	_enter(i, State.WINDUP, length)
	_follow_up[i] = follow_up
	_wants_follow_up[i] = false
	_sure_hit[i] = false
	if state[other] != State.FREE:
		return
	if _rng.randf() > _accuracy(i, other, false):
		energy[other] = maxf(0.0, energy[other] - DODGE_COST)
		_enter(other, State.DODGE, length + DODGE_TAIL)
		return
	var block_chance: float = 0.0
	if dogs[other].archetype == DogData.Archetype.TANK:
		block_chance += TANK_BLOCK_CHANCE
	if stance[other] == Stance.GUARD:
		block_chance += GUARD_BLOCK_CHANCE
	if block_chance > 0.0 and _rng.randf() < block_chance:
		_enter(other, State.BLOCK, length + BLOCK_TAIL)
	else:
		_sure_hit[i] = true


## The bite lands, or does not.
func _strike(i: int, other: int) -> void:
	_enter(i, State.STRIKE, STRIKE_TIME)
	_cooldown[i] = (COOLDOWN_BASE - dogs[i].speed * COOLDOWN_PER_SPEED) * COOLDOWN_FACTOR[stance[i]] / _pace(i)
	if state[other] == State.DOWN or state[other] == State.OUT:
		return
	var attacker: DogData = dogs[i]
	var defender: DogData = dogs[other]
	var event: FightEvent = FightEvent.new()
	event.kind = FightEvent.Kind.ATTACK
	event.actor = i
	event.follow_up = _follow_up[i]
	var blocked: bool = false
	var connects: bool = true
	if state[other] == State.DODGE or x[1] - x[0] > REACH + LUNGE + 4.0:
		connects = false
	elif state[other] == State.BLOCK:
		blocked = true
	elif not _sure_hit[i]:
		connects = _rng.randf() <= _accuracy(i, other, true)
	if not connects:
		event.outcome = FightEvent.Outcome.MISS
		hype += HYPE_MISS
		_push(event)
		return

	var wildness: float = (attacker.temper - 50) * TEMPER_EFFECT
	var freshness: float = TIRED_DAMAGE_FLOOR + (1.0 - TIRED_DAMAGE_FLOOR) * energy[i] / ENERGY_MAX
	var power: float = attacker.damage * DAMAGE_SCALE * freshness
	power *= _rng.randf_range(1.0 - DAMAGE_SPREAD, 1.0 + DAMAGE_SPREAD)
	event.outcome = FightEvent.Outcome.HIT
	var crit_chance: float = BASE_CRIT + wildness
	if attacker.archetype == DogData.Archetype.BITER:
		crit_chance += BITER_CRIT_BONUS
	if _rng.randf() < crit_chance:
		power *= CRIT_MULTIPLIER
		event.outcome = FightEvent.Outcome.CRIT
	if _follow_up[i]:
		power *= FOLLOW_UP_MULTIPLIER
	if defender.archetype == DogData.Archetype.TANK:
		power *= TANK_DAMAGE_TAKEN
	if blocked:
		power *= BLOCK_MULTIPLIER
		event.outcome = FightEvent.Outcome.BLOCK

	event.damage = maxi(1, roundi(power))
	hp[other] = maxi(0, hp[other] - event.damage)
	result.damage_dealt[i] += event.damage
	result.hits[i] += 1
	var force: float = 1.0
	match event.outcome:
		FightEvent.Outcome.CRIT:
			hype += HYPE_CRIT
			force = 1.6
		FightEvent.Outcome.BLOCK:
			hype += HYPE_BLOCK
			force = 0.45
		_:
			hype += HYPE_HIT
	_push(event)

	if hp[other] > 0:
		_knock[other] = KNOCK_SPEED * force
		_enter(other, State.STAGGER, STAGGER_TIME * force)
		if attacker.archetype == DogData.Archetype.SPEEDSTER and not _follow_up[i] and not blocked:
			_wants_follow_up[i] = _rng.randf() < SPEEDSTER_FOLLOW_UP_CHANCE
		return
	if not _second_wind_used[other] and _rng.randf() < defender.loyalty / SECOND_WIND_LOYALTY_DIVISOR:
		_second_wind_used[other] = true
		_enter(other, State.DOWN, DOWN_TIME)
		_log(FightEvent.Kind.KNOCKDOWN, other)
		return
	_enter(other, State.OUT, 0.0)
	_finish(i, true)


## Chance that a bite from `i` connects. `caught` means the target could not react.
func _accuracy(i: int, other: int, caught: bool) -> float:
	var attacker: DogData = dogs[i]
	var defender: DogData = dogs[other]
	var accuracy: float = BASE_ACCURACY + (attacker.speed - defender.speed) * ACCURACY_PER_SPEED
	accuracy -= (attacker.temper - 50) * TEMPER_EFFECT
	if defender.archetype == DogData.Archetype.SPEEDSTER:
		accuracy -= SPEEDSTER_DODGE
	accuracy += STANCE_OPENING[stance[other]]
	accuracy += TIRED_TARGET_BONUS * (1.0 - energy[other] / ENERGY_MAX)
	if is_cornered(other):
		accuracy += CORNERED_BONUS
	if caught:
		accuracy += CAUGHT_BONUS
	return clampf(accuracy, ACCURACY_MIN, ACCURACY_MAX)


func _attack_cost(i: int) -> float:
	return ENERGY_COST * (ENERGY_COST_CEILING - dogs[i].stamina / 100.0)


## 1.0 when fresh, down to TIRED_SPEED_FLOOR on empty.
func _pace(i: int) -> float:
	return TIRED_SPEED_FLOOR + (1.0 - TIRED_SPEED_FLOOR) * energy[i] / ENERGY_MAX


func _enter(i: int, new_state: State, length: float) -> void:
	state[i] = new_state
	_timer[i] = length
	_state_length[i] = length


## Keeps both dogs on the floor and a nose apart. A dog on the wall holds its ground.
func _keep_apart() -> void:
	var overlap: float = MIN_GAP - (x[1] - x[0])
	if overlap > 0.0:
		x[0] -= overlap * 0.5
		x[1] += overlap * 0.5
	if x[0] < 0.0:
		x[0] = 0.0
		x[1] = maxf(x[1], MIN_GAP)
	if x[1] > FLOOR_WIDTH:
		x[1] = FLOOR_WIDTH
		x[0] = minf(x[0], FLOOR_WIDTH - MIN_GAP)


## No knockout: the dog with more of its HP left wins, then damage dealt, then a coin flip.
func _judges_pick() -> int:
	var left_a: float = float(hp[0]) / float(dogs[0].max_hp)
	var left_b: float = float(hp[1]) / float(dogs[1].max_hp)
	if not is_equal_approx(left_a, left_b):
		return 0 if left_a > left_b else 1
	if result.damage_dealt[0] != result.damage_dealt[1]:
		return 0 if result.damage_dealt[0] > result.damage_dealt[1] else 1
	return _rng.randi_range(0, 1)


func _finish(winner: int, knockout: bool) -> void:
	finished = true
	result.winner = winner
	result.knockout = knockout
	result.duration = time
	if knockout:
		hype += HYPE_KNOCKOUT
	if float(hp[winner]) / float(dogs[winner].max_hp) < 0.35:
		hype += HYPE_CLOSE_FIGHT
	hype = minf(hype, HYPE_MAX)
	result.hype = hype
	result.final_hp = hp.duplicate()
	_log(FightEvent.Kind.KNOCKOUT if knockout else FightEvent.Kind.DECISION, winner)


func _log(kind: FightEvent.Kind, actor: int) -> void:
	var event: FightEvent = FightEvent.new()
	event.kind = kind
	event.actor = actor
	_push(event)


func _push(event: FightEvent) -> void:
	event.time = time
	event.hp = hp.duplicate()
	event.energy = energy.duplicate()
	event.hype = minf(hype, HYPE_MAX)
	result.events.append(event)
	_fresh.append(event)
