extends Node
## SmallWorld clock: a day runs from 6 AM to 6 AM and takes 12 real minutes.
## Created at runtime by map_generator (named "DayNight").
## Tints the world for morning, sunset and night with a CanvasModulate
## (the HUD is on its own CanvasLayer, so it stays bright).
## Night turns into morning by itself. Your bed skips the rest of the night (from 6 PM).
## Crops don't use this clock: they grow in real time (see farm.gd).

signal new_day(day: int) ## every morning
signal dawn ## the morning came by itself, while you were still up (not after sleeping)

const DAY_START := 6 * 60 # minutes after midnight
const DAY_END := 30 * 60 # 6 AM the next morning
const BED_TIME := 18 * 60 # the bed works from 6 PM
## Real seconds per game minute: 0.5 = one game hour every 30 seconds (a day is 12 minutes)
const SECONDS_PER_MINUTE := 0.5

# Light colour through the day: hour -> tint (hours past 24 are after midnight)
const LIGHT := [
	[6.0, Color(0.85, 0.8, 0.9)], # early morning, a little blue
	[8.0, Color(1, 1, 1)],
	[17.0, Color(1, 1, 1)],
	[19.0, Color(1.0, 0.82, 0.7)], # sunset
	[20.5, Color(0.6, 0.55, 0.8)], # dusk
	[22.0, Color(0.38, 0.38, 0.62)], # night
	[26.0, Color(0.3, 0.3, 0.55)],
	[28.5, Color(0.38, 0.38, 0.62)],
	[30.0, Color(0.85, 0.8, 0.9)], # dawn: the same light the next day starts with
]

var day := 1
var minutes := float(DAY_START)
var slept := true ## false if the player was up and about when this day started
var paused := false ## stops the clock (shop open, sleeping)

var sky := Color.WHITE ## the weather's tint on top of the time of day (see weather.gd)

var _tint: CanvasModulate
var _indoor = null # a Color while the player is underground: the time of day doesn't show there


func _ready() -> void:
	_tint = CanvasModulate.new()
	add_child(_tint)
	_update_tint()


func _process(delta: float) -> void:
	if paused:
		return
	minutes += delta / SECONDS_PER_MINUTE
	if minutes >= DAY_END:
		start_new_day(false)
		dawn.emit()
	_update_tint()


func is_bed_time() -> bool:
	return minutes >= BED_TIME


## Starts the next morning, after sleeping or because the night is over.
func start_new_day(after_sleep := true) -> void:
	slept = after_sleep
	day += 1
	minutes = DAY_START
	paused = false
	_update_tint()
	new_day.emit(day)


## e.g. "Day 3   8:30 PM" (shown in 10-minute steps like most farming games)
func time_text() -> String:
	var total := int(minutes) / 10 * 10
	var hour := (total / 60) % 24
	var suffix := "AM" if hour < 12 else "PM"
	var hour12 := hour % 12
	if hour12 == 0:
		hour12 = 12
	return "Day %d   %d:%02d %s" % [day, hour12, total % 60, suffix]


## Down in the mine it's always equally dark. null = back under the sky.
func set_indoor_light(colour) -> void:
	_indoor = colour
	_update_tint()


func _update_tint() -> void:
	if _indoor != null:
		_tint.color = _indoor
		return
	var hour := minutes / 60.0
	for i in range(1, LIGHT.size()):
		if hour <= LIGHT[i][0]:
			var a: Array = LIGHT[i - 1]
			var b: Array = LIGHT[i]
			_tint.color = a[1].lerp(b[1], (hour - a[0]) / (b[0] - a[0])) * sky
			return
	_tint.color = LIGHT.back()[1] * sky
