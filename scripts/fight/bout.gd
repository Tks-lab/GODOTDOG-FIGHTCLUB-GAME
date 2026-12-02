class_name Bout
extends RefCounted
## One fight on tonight's card: an opponent waiting for one of the player's dogs.

var weight_class: BreedData.WeightClass = BreedData.WeightClass.MIDDLEWEIGHT
var opponent: DogData
var opponent_kennel: String = ""
## A grudge match from a rival's challenge: one named dog, bigger purse.
var grudge: bool = false
## If set, only this dog may take the bout.
var required_dog: DogData
var purse_multiplier: float = 1.0
## Filled in when the player enters a dog.
var player_dog: DogData
var bet: int = 0
var odds: float = 2.0
## The bookie's price for each of the player's dogs that has been looked at.
var odds_by_dog: Dictionary[DogData, float] = {}
var result: FightResult
## The player turned this bout down: nobody fights it.
var declined: bool = false
## Money and experience from the fight, set when it is resolved.
var purse_won: int = 0
var bet_return: int = 0
var xp_gained: int = 0
var levels_gained: int = 0
var injury: String = ""


func is_done() -> bool:
	return result != null


## Still on offer: not fought and not turned down.
func is_open() -> bool:
	return result == null and not declined


func player_won() -> bool:
	return result != null and result.winner == 0


## Net change in money from this bout.
func net_money() -> int:
	return purse_won + bet_return - bet
