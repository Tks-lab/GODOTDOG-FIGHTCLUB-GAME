extends GutTest

const DAY: float = WeekClock.SECONDS_PER_DAY

var _clock: WeekClock


func before_each() -> void:
	_clock = WeekClock.new()


func test_starts_on_week_one_day_one() -> void:
	assert_eq(_clock.week, 1)
	assert_eq(_clock.day, 1)
	assert_false(_clock.fight_card_pending)


func test_less_than_a_day_does_not_advance() -> void:
	assert_eq(_clock.advance(DAY * 0.5), 0)
	assert_eq(_clock.day, 1)
	assert_almost_eq(_clock.day_fraction(), 0.5, 0.001)


func test_one_day_of_time_advances_one_day() -> void:
	assert_eq(_clock.advance(DAY), 1)
	assert_eq(_clock.day, 2)


func test_partial_time_carries_over() -> void:
	_clock.advance(DAY * 0.75)
	assert_eq(_clock.advance(DAY * 0.5), 1)
	assert_almost_eq(_clock.day_fraction(), 0.25, 0.001)


func test_speed_multiplies_time() -> void:
	_clock.speed = 4
	assert_eq(_clock.advance(DAY), 4)
	assert_eq(_clock.day, 5)


func test_invalid_speed_falls_back_to_one() -> void:
	_clock.speed = 3
	assert_eq(_clock.speed, 1)


func test_paused_clock_does_not_move() -> void:
	_clock.paused = true
	assert_eq(_clock.advance(DAY * 3.0), 0)
	assert_eq(_clock.day, 1)


func test_clock_stops_on_fight_day() -> void:
	assert_eq(_clock.advance(DAY * 20.0), 6, "only six days pass before day 7")
	assert_eq(_clock.day, 7)
	assert_eq(_clock.week, 1)
	assert_true(_clock.fight_card_pending)
	assert_eq(_clock.advance(DAY * 5.0), 0, "time is frozen during the fight card")
	assert_eq(_clock.day_fraction(), 1.0)


func test_finishing_fight_card_starts_next_week() -> void:
	_clock.advance(DAY * 6.0)
	_clock.finish_fight_card()
	assert_eq(_clock.week, 2)
	assert_eq(_clock.day, 1)
	assert_false(_clock.fight_card_pending)
	assert_eq(_clock.day_fraction(), 0.0)


func test_finish_fight_card_does_nothing_midweek() -> void:
	_clock.advance(DAY * 2.0)
	_clock.finish_fight_card()
	assert_eq(_clock.week, 1)
	assert_eq(_clock.day, 3)


func test_reset_restores_defaults() -> void:
	_clock.speed = 2
	_clock.advance(DAY * 6.0)
	_clock.reset()
	assert_eq(_clock.week, 1)
	assert_eq(_clock.day, 1)
	assert_eq(_clock.speed, 1)
	assert_false(_clock.fight_card_pending)
