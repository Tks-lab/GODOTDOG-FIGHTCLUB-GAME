class_name NamePool
extends RefCounted
## Names for generated dogs and rival kennels.

const DOG_NAMES: Array[String] = [
	"Ace", "Anvil", "Bandit", "Biscuit", "Blitz", "Bolt", "Bones", "Boomer", "Bruno", "Buster",
	"Chief", "Chomp", "Cinder", "Comet", "Diesel", "Duke", "Echo", "Fang", "Flash", "Ghost",
	"Gizmo", "Goose", "Gravel", "Hammer", "Havoc", "Hooch", "Iron", "Jinx", "Juno", "Knox",
	"Lucky", "Mack", "Major", "Moose", "Nitro", "Onyx", "Pepper", "Piston", "Rex", "Riot",
	"Rocco", "Rusty", "Sarge", "Scrap", "Shadow", "Smoke", "Spike", "Tank", "Thunder", "Titan",
	"Tyson", "Vandal", "Wolf", "Zeus", "Ziggy", "Maple", "Nova", "Roxy", "Sable", "Storm",
]
const KENNEL_NAMES: Array[String] = [
	"Rust Yard", "Canal Street Crew", "The Boiler Room", "Low Tide Kennels", "Third Rail",
	"Iron Bowl", "Grate Dogs", "Pipeworks", "Night Shift", "Dockside Kennel", "The Undercroft",
	"Signal Box", "Coal Cellar", "Platform Nine", "Vault 40",
]


## A dog name not already in `taken`, if one is left.
static func dog_name(rng: RandomNumberGenerator, taken: Array[String] = []) -> String:
	for attempt: int in 20:
		var candidate: String = DOG_NAMES[rng.randi_range(0, DOG_NAMES.size() - 1)]
		if not candidate in taken:
			return candidate
	return DOG_NAMES[rng.randi_range(0, DOG_NAMES.size() - 1)]


static func kennel_name(rng: RandomNumberGenerator) -> String:
	return KENNEL_NAMES[rng.randi_range(0, KENNEL_NAMES.size() - 1)]
