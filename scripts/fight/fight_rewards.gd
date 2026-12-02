class_name FightRewards
extends RefCounted
## Pure money, odds, experience and injury math around a fight.

## Winner's purse by weight class (middle, heavy, super heavy).
const PURSE_WIN: Array[int] = [150, 240, 360]
const PURSE_LOSS_SHARE: float = 0.35
## Tougher rivals draw bigger purses: this much more for each level above 1.
const PURSE_PER_LEVEL: float = 0.08
## A full hype meter adds this much to the purse.
const HYPE_BONUS_MAX: float = 0.5

const ODDS_SAMPLES: int = 80
## The bookie keeps a cut: fair odds are multiplied by this.
const BOOKIE_MARGIN: float = 0.92
const ODDS_MIN: float = 1.1
const ODDS_MAX: float = 6.0
const BET_OPTIONS: Array[int] = [0, 50, 100, 250]

const XP_WIN: int = 40
const XP_LOSS: int = 15
const XP_KNOCKOUT_BONUS: int = 10

const INJURY_CHANCE_WIN: float = 0.08
const INJURY_CHANCE_LOSS: float = 0.3
## A fight costs up to this much condition, scaled by how much HP was lost.
const CONDITION_COST_MAX: int = 35
const CONDITION_FLOOR: int = 15
const INJURIES: Array[String] = [
	"Sprained paw", "Black eye", "Bruised ribs", "Sore jaw", "Pulled shoulder", "Split lip",
]


## What the winner is promised before the crowd's bonus.
static func listed_purse(weight_class: BreedData.WeightClass, rival_level: int = 1) -> float:
	return PURSE_WIN[weight_class] * (1.0 + PURSE_PER_LEVEL * maxi(rival_level - 1, 0))


static func purse(weight_class: BreedData.WeightClass, won: bool, hype: float, rival_level: int = 1) -> int:
	var base: float = listed_purse(weight_class, rival_level)
	if not won:
		return roundi(base * PURSE_LOSS_SHARE)
	return roundi(base * (1.0 + HYPE_BONUS_MAX * clampf(hype / FightSim.HYPE_MAX, 0.0, 1.0)))


## The bookie's estimate: runs quick practice fights and counts wins for dog_a.
static func estimate_win_chance(dog_a: DogData, dog_b: DogData, rng: RandomNumberGenerator, samples: int = ODDS_SAMPLES) -> float:
	var wins: int = 0
	for n: int in samples:
		if FightSim.simulate(dog_a, dog_b, rng).winner == 0:
			wins += 1
	return clampf(float(wins) / float(samples), 0.02, 0.98)


## Decimal odds for a bet that pays `bet * odds` on a win.
static func odds_for(win_chance: float) -> float:
	var fair: float = 1.0 / clampf(win_chance, 0.02, 0.98)
	return clampf(snappedf(fair * BOOKIE_MARGIN, 0.05), ODDS_MIN, ODDS_MAX)


## Money returned for a winning bet, stake included.
static func payout(bet: int, odds: float) -> int:
	return roundi(bet * odds)


static func xp_for(won: bool, knockout: bool) -> int:
	var xp: int = XP_WIN if won else XP_LOSS
	if won and knockout:
		xp += XP_KNOCKOUT_BONUS
	return xp


static func condition_after(health: int, damage_taken_fraction: float) -> int:
	return maxi(CONDITION_FLOOR, health - roundi(CONDITION_COST_MAX * damage_taken_fraction))


## Returns the injury picked up in the fight, or "" for none.
static func roll_injury(won: bool, damage_taken_fraction: float, rng: RandomNumberGenerator) -> String:
	var chance: float = (INJURY_CHANCE_WIN if won else INJURY_CHANCE_LOSS) * (0.5 + damage_taken_fraction)
	if rng.randf() >= chance:
		return ""
	return INJURIES[rng.randi_range(0, INJURIES.size() - 1)]
