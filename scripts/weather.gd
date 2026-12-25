extends Node2D
## SmallWorld weather: some days it rains, from morning until the next morning.
## Created at runtime by map_generator (named "Weather").
## On a rainy day the crops water themselves, puddles lie on the roads, fish bite sooner and
## eels come out (see player.gd). Tomorrow is decided a day ahead, so Hazel's knees can tell
## you when rain is coming (see Story.lines_for).
## The drops are drawn here in code. They stop at the door: indoors you only hear them.

const PUDDLES := "res://assets/weather/puddles.png" # made by tools/make_weather.py
const CHANCE := 0.3 ## of rain on any dry day's morrow (it never rains two days running)
const FIRST_DAY := 3 ## no rain before this day: you learn to water first
const MAX_DRY_DAYS := 5 ## after this many dry days in a row it always rains
const TINT := Color(0.74, 0.81, 0.93) ## the light on a rainy day
const DROPS := 170
const SPLASHES := 45
const FALL := Vector2(-55, 290) # pixels per second
const DROP_COLOR := Color(0.78, 0.9, 1.0, 0.6)
const LOUD := -25.0 # dB outdoors...
const MUFFLED := -36.0 # ...and through a roof
const SILENT := -60.0

var raining := false
var rain_tomorrow := false

var _dry_days := 0
var _amount := 0.0 # 0 = dry, 1 = pouring (fades in and out)
var _indoors := false
var _drops: Array[Vector2] = [] # wrapped around whatever part of the map you can see
var _splashes: Array[Vector3] = [] # x, y, age in seconds
var _puddles: Node2D
var _puddle_cells := {}
var _speaker: AudioStreamPlayer
var _soak_in := 0.0
var _world: Node


func _ready() -> void:
	_world = get_parent()
	z_index = 45 # over the tree tops, under the clouds
	for i in DROPS:
		_drops.append(Vector2(randf(), randf()) * 2000.0)
	for i in SPLASHES:
		_splashes.append(Vector3(0, 0, randf_range(0.25, 0.6)))
	_make_puddles()
	_speaker = AudioStreamPlayer.new()
	_speaker.bus = Music.BUS # so "Music: Off" silences it too
	_speaker.volume_db = SILENT
	add_child(_speaker)
	var clock := _world.get_node_or_null("DayNight")
	if clock:
		clock.new_day.connect(_on_new_day)


func _on_new_day(day: int) -> void:
	raining = rain_tomorrow
	_dry_days = 0 if raining else _dry_days + 1
	_plan_tomorrow(day + 1)
	_soak_in = 0.0
	if _world.get_node("DayNight").slept:
		_amount = 1.0 if raining else 0.0 # it changed while you slept


func _plan_tomorrow(tomorrow: int) -> void:
	rain_tomorrow = not raining and tomorrow >= FIRST_DAY and (_dry_days >= MAX_DRY_DAYS or randf() < CHANCE)


func _process(delta: float) -> void:
	_amount = move_toward(_amount, 1.0 if raining else 0.0, delta * 0.5)
	_indoors = _is_indoors()
	var clock := _world.get_node_or_null("DayNight")
	if clock:
		clock.sky = Color.WHITE.lerp(TINT, _amount)
	_puddles.modulate.a = _amount
	_puddles.visible = _amount > 0.0
	_update_sound(delta)
	visible = _amount > 0.0 and not _indoors
	if visible:
		_move_drops(delta)
		queue_redraw()
	if raining:
		_soak_in -= delta
		if _soak_in <= 0.0:
			_soak_in = 0.5
			var farm := _world.get_node_or_null("Farm")
			if farm:
				farm.soak()


## Under a roof: a house, the tavern or the mine.
func _is_indoors() -> bool:
	if _world.get("_in_hall") or _world.get("_in_mine"):
		return true
	var player := _world.get_node_or_null("Player") as Node2D
	var farm := _world.get_node_or_null("Farm")
	if player == null or farm == null:
		return false
	var cell: Vector2i = farm.cell_at(player.global_position)
	for house in _world.houses:
		var rect: Rect2i = house["rect"]
		if Rect2i(rect.position + Vector2i(1, 1), rect.size - Vector2i(2, 1)).has_point(cell):
			return true
	return false


# --- Drops ------------------------------------------------------------------------

## The part of the world on screen, a little bigger so nothing pops in at the edges.
func _view() -> Rect2:
	var screen := Rect2(Vector2.ZERO, get_viewport_rect().size)
	return (get_viewport().get_canvas_transform().affine_inverse() * screen).grow(16.0)


func _move_drops(delta: float) -> void:
	for i in _drops.size():
		_drops[i] += FALL * delta
	var view := _view()
	for i in _splashes.size():
		_splashes[i].z += delta
		if _splashes[i].z > 0.6: # over: somewhere else
			_splashes[i] = Vector3(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y), 0.0)


func _draw() -> void:
	var view := _view()
	var tail := FALL.normalized() * 9.0
	var shown := int(DROPS * _amount)
	for i in shown:
		var at := to_local(view.position + (_drops[i] - view.position).posmodv(view.size))
		draw_line(at, at - tail, DROP_COLOR, 1.0)
	for i in int(SPLASHES * _amount):
		var splash := _splashes[i]
		if splash.z > 0.24:
			continue
		var at := to_local(Vector2(splash.x, splash.y)).round()
		var spread := 1.0 + roundf(splash.z * 10.0) # two little sparks jumping apart
		var up := 2.0 if splash.z < 0.14 else 1.0
		draw_rect(Rect2(at + Vector2(-spread - 1.0, -up), Vector2.ONE), DROP_COLOR)
		draw_rect(Rect2(at + Vector2(spread, -up), Vector2.ONE), DROP_COLOR)


# --- Puddles ----------------------------------------------------------------------

## Puddles always form in the same places: on the roads, where there's road all around.
func _make_puddles() -> void:
	_puddles = Node2D.new()
	_puddles.name = "Puddles"
	_world.add_child.call_deferred(_puddles)
	var ground: TileMapLayer = _world.get_node("Ground")
	var decor: TileMapLayer = _world.get_node("Decor")
	var sheet: Texture2D = load(PUDDLES)
	var is_road := func(cell: Vector2i) -> bool:
		return ground.get_cell_source_id(cell) == 0 and _world.PATH_TILES.has(ground.get_cell_atlas_coords(cell)) \
			and decor.get_cell_source_id(cell) == -1 and not _world.bridge_cells.has(cell)
	for cell in ground.get_used_cells():
		var dice := absi(hash(cell))
		if dice % 9 != 0 or not is_road.call(cell):
			continue
		if not (is_road.call(cell + Vector2i(1, 0)) and is_road.call(cell + Vector2i(-1, 0))):
			continue
		var beside := false
		for x in range(-2, 3):
			for y in range(-1, 2):
				beside = beside or _puddle_cells.has(cell + Vector2i(x, y))
		if beside:
			continue
		var puddle := Sprite2D.new()
		puddle.texture = sheet
		puddle.hframes = 3
		puddle.frame = dice / 9 % 3
		puddle.flip_h = dice / 27 % 2 == 0
		puddle.position = _world.to_local(_world.cell_to_world(cell))
		_puddles.add_child(puddle)
		_puddle_cells[cell] = true
	_world.move_child.call_deferred(_puddles, decor.get_index()) # flat on the ground


## True if there's a puddle underfoot (running through one splashes).
func in_puddle(world_pos: Vector2) -> bool:
	var farm := _world.get_node_or_null("Farm")
	return raining and farm != null and _puddle_cells.has(farm.cell_at(world_pos))


# --- Sound ------------------------------------------------------------------------

func _update_sound(delta: float) -> void:
	var target := SILENT
	if raining and not _world.get("_in_mine"): # too deep down to hear it
		target = MUFFLED if _indoors else LOUD
	if target > SILENT and not _speaker.playing:
		if _speaker.stream == null:
			_speaker.stream = _rain_sound()
		_speaker.play()
	_speaker.volume_db = move_toward(_speaker.volume_db, target, delta * 30.0)
	if _speaker.volume_db <= SILENT and _speaker.playing:
		_speaker.stop()


## Three seconds of soft hiss with a patter of drops in it, made to loop without a seam.
func _rain_sound() -> AudioStreamWAV:
	const RATE := 22050
	const LENGTH := RATE * 3
	const SEAM := RATE / 4 # the end melts into the start over this long
	var samples := PackedFloat32Array()
	samples.resize(LENGTH + SEAM)
	var smooth := 0.0
	var drop := 0.0
	for i in samples.size():
		var hiss := randf_range(-1.0, 1.0)
		smooth += 0.35 * (hiss - smooth)
		if randf() < 0.004:
			drop = randf_range(0.2, 0.7)
		drop *= 0.985
		samples[i] = smooth * 0.55 + hiss * drop * 0.45
	var bytes := PackedByteArray()
	bytes.resize(LENGTH * 2)
	for i in LENGTH:
		var value := samples[i]
		if i < SEAM:
			var t := float(i) / SEAM
			value = value * sqrt(t) + samples[LENGTH + i] * sqrt(1.0 - t)
		bytes.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = LENGTH
	return stream


# --- Save / load ------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"raining": raining, "tomorrow": rain_tomorrow, "dry_days": _dry_days}


## (A save from before there was weather starts dry, with a normal chance of rain tomorrow.)
func set_state(data: Dictionary) -> void:
	raining = data.get("raining", false)
	_amount = 1.0 if raining else 0.0
	_dry_days = int(data.get("dry_days", 0))
	if data.has("tomorrow"):
		rain_tomorrow = data["tomorrow"]
	else:
		_plan_tomorrow(_world.get_node("DayNight").day + 1)
