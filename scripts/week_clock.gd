class_name WeekClock
extends RefCounted
## Pure game calendar: days 1-7, then the fight card, then the next week.
## No nodes and no globals; feed it time with advance().

const DAYS_PER_WEEK: int = 7
## Real seconds one game day lasts at 1x speed.
const SECONDS_PER_DAY: float = 4.0
const SPEEDS: Array[int] = [1, 2, 4]

var week: int = 1
## Day of the week, 1-7. Day 7 is fight day.
var day: int = 1
var speed: int = 1:
	set(value):
		speed = value if value in SPEEDS else 1
var paused: bool = false
## True from the moment day 7 starts until finish_fight_card() is called.
var fight_card_pending: bool = false

var _elapsed: float = 0.0


## Moves time forward by delta real seconds. Returns how many days passed.
## Time stops at the start of day 7 until the fight card is finished.
func advance(delta: float) -> int:
	if paused or fight_card_pending or delta <= 0.0:
		return 0
	_elapsed += delta * speed
	var days_passed: int = 0
	while _elapsed >= SECONDS_PER_DAY and not fight_card_pending:
		_elapsed -= SECONDS_PER_DAY
		day += 1
		days_passed += 1
		if day >= DAYS_PER_WEEK:
			day = DAYS_PER_WEEK
			fight_card_pending = true
			_elapsed = 0.0
	return days_passed


## Ends fight day and starts day 1 of the next week.
func finish_fight_card() -> void:
	if not fight_card_pending:
		return
	fight_card_pending = false
	week += 1
	day = 1
	_elapsed = 0.0


## How far through the current day we are, 0.0-1.0.
func day_fraction() -> float:
	if fight_card_pending:
		return 1.0
	return clampf(_elapsed / SECONDS_PER_DAY, 0.0, 1.0)


## Seconds into the current day, for saving.
func elapsed() -> float:
	return _elapsed


## Puts the clock back to a saved moment.
func restore(saved_week: int, saved_day: int, saved_elapsed: float, saved_speed: int, fight_night: bool) -> void:
	week = maxi(saved_week, 1)
	day = clampi(saved_day, 1, DAYS_PER_WEEK)
	speed = saved_speed
	fight_card_pending = fight_night
	if fight_night:
		day = DAYS_PER_WEEK
	_elapsed = 0.0 if fight_night else clampf(saved_elapsed, 0.0, SECONDS_PER_DAY)


func reset() -> void:
	week = 1
	day = 1
	speed = 1
	paused = false
	fight_card_pending = false
	_elapsed = 0.0
