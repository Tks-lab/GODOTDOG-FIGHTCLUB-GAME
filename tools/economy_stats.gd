extends SceneTree
## Balance tool: plays many whole runs with a plain strategy (every bout is taken by
## the fit dog nearest the rival's level; no bets, no shopping, no care, no events)
## and reports how the money and the fights go.
##
## Run: godot --headless --path . -s tools/economy_stats.gd
## Options (after --): --runs=N (default 40), --weeks=N (default 40)
##
## Read it as the floor: a player who also trains, bets well and buys dogs does better.

const REPORT_WEEKS: Array[int] = [1, 2, 3, 4, 6, 8, 12, 16, 20, 30, 40]


func _initialize() -> void:
	_run()


func _run() -> void:
	var runs: int = 40
	var weeks: int = 40
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="):
			runs = arg.get_slice("=", 1).to_int()
		elif arg.begins_with("--weeks="):
			weeks = arg.get_slice("=", 1).to_int()
	await process_frame
	var game: Node = root.get_node("GameState")
	game.set("events_enabled", false)

	var money_by_week: Dictionary[int, Array] = {}
	var wins_by_week: Dictionary[int, int] = {}
	var fights_by_week: Dictionary[int, int] = {}
	var first_red: Array[int] = []
	for run: int in runs:
		game.call("new_game", 1000 + run)
		game.set("paused", false)
		var went_red: int = 0
		for week: int in range(1, weeks + 1):
			game.call("advance_time", WeekClock.SECONDS_PER_DAY * 6.0)
			var bouts: Array[Bout] = game.get("bouts")
			for bout: Bout in bouts:
				var dogs: Array[DogData] = game.call("eligible_dogs", bout)
				if dogs.is_empty():
					continue
				var pick: DogData = dogs[0]
				for dog: DogData in dogs:
					if absi(dog.level - bout.opponent.level) < absi(pick.level - bout.opponent.level):
						pick = dog
				# Straight onto the floor: no bet, so the bookie's (slow) odds are not needed.
				bout.player_dog = pick
				game.call("resolve_bout", bout)
				fights_by_week[week] = fights_by_week.get(week, 0) + 1
				if bout.player_won():
					wins_by_week[week] = wins_by_week.get(week, 0) + 1
			game.call("finish_fight_card")
			var money: int = game.get("money")
			if not money_by_week.has(week):
				money_by_week[week] = []
			money_by_week[week].append(money)
			if money < 0 and went_red == 0:
				went_red = week
		first_red.append(went_red)

	print("\n%d runs of %d weeks. Money after each week's bills (start $%d):" % [runs, weeks, game.get("STARTING_MONEY")])
	for week: int in REPORT_WEEKS:
		if not money_by_week.has(week):
			continue
		var values: Array = money_by_week[week]
		values.sort()
		var red: int = 0
		for value: int in values:
			if value < 0:
				red += 1
		var fights: int = maxi(fights_by_week.get(week, 0), 1)
		print("week %2d   worst %6d   median %6d   best %6d   in the red %3d%%   fights won %3d%%" % [
			week, values[0], values[values.size() / 2], values[values.size() - 1],
			roundi(100.0 * red / values.size()), roundi(100.0 * wins_by_week.get(week, 0) / fights),
		])
	var never: int = first_red.count(0)
	print("Runs that never went into the red: %d of %d" % [never, runs])
	quit(0)
