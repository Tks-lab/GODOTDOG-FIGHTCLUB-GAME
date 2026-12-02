class_name ActiveEvent
extends RefCounted
## An event that is happening right now, with its cast filled in.

var event: EventData
## The player's dog the event is about, if any.
var dog: DogData
var rival: String = ""
## The rival's fighter (grudge match) or the stray at the door.
var other_dog: DogData
## Dollar figure shown as {amount}: a sale offer or a debt.
var amount: int = 0
## Set once the player has chosen.
var chosen: int = -1
var result: EventOutcome


## Fills {dog}, {breed}, {rival} and {amount} in event text.
func fill(text: String) -> String:
	return text.format({
		"dog": dog.name if dog != null else "your dog",
		"breed": other_dog.breed_name() if other_dog != null else (dog.breed_name() if dog != null else "dog"),
		"rival": rival,
		"amount": amount,
	})


func title() -> String:
	return fill(event.title)


func body() -> String:
	return fill(event.body)


func choice_label(index: int) -> String:
	return fill(event.choices[index].label)


func result_text() -> String:
	return fill(result.text) if result != null else ""


## One line listing what an outcome changed, for the popup.
func summary(outcome: EventOutcome) -> String:
	var parts: Array[String] = []
	var cash: int = outcome.money
	if outcome.special == EventOutcome.Special.SELL_DOG:
		cash += amount
	if cash != 0:
		parts.append("%s$%d" % ["+" if cash > 0 else "-", absi(cash)])
	if not is_zero_approx(outcome.heat):
		parts.append("Heat %+d" % roundi(outcome.heat))
	var stats: Dictionary[String, int] = {
		"Condition": outcome.dog_health, "Loyalty": outcome.dog_loyalty, "Temper": outcome.dog_temper,
		"XP": outcome.dog_xp, "HP": outcome.dog_max_hp, "Damage": outcome.dog_damage,
		"Stamina": outcome.dog_stamina, "Speed": outcome.dog_speed,
	}
	for stat: String in stats:
		if stats[stat] != 0 and dog != null:
			parts.append("%s %s %+d" % [dog.name, stat, stats[stat]])
	if outcome.all_dogs_health != 0:
		parts.append("All dogs Condition %+d" % outcome.all_dogs_health)
	match outcome.special:
		EventOutcome.Special.CANCEL_FIGHT_NIGHT:
			parts.append("No fight night this week")
		EventOutcome.Special.ODDS_BOOST:
			parts.append("Bets pay x%.2f this week" % outcome.special_amount)
		EventOutcome.Special.BENCH_DOG:
			parts.append("%s sits out this week" % (dog.name if dog != null else "Dog"))
		EventOutcome.Special.GRUDGE_MATCH:
			parts.append("Grudge match added to fight night")
		EventOutcome.Special.ADD_STRAY:
			parts.append("%s joins the kennel" % (other_dog.name if other_dog != null else "A stray"))
		EventOutcome.Special.DEBT:
			parts.append("Owe $%d after fight night" % roundi(outcome.special_amount))
	return "   ".join(parts)
