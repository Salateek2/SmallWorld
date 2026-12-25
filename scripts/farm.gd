extends Node2D
## SmallWorld farm: tilled soil, crops, watering, harvesting and sprinklers.
## Created at runtime by map_generator (named "Farm", drawn just below the Player).
## The player calls till / plant / water / harvest with a world position.
## Crops grow in real time, also while the game is closed: a carrot takes two real minutes,
## a pumpkin four hours. Each one needs watering once; the soil then stays wet until harvest.
## Ripe crops wait for you and never go bad. Sprinklers and rain do the watering for you.
##
## This script also holds the farming numbers the shops and menus share:
## crop prices, what unlocks at which farming level, and how much XP a level takes.

const CROPS_DIR := "res://assets/Sunnyside_World_Assets/Elements/Crops/"
const FORAGE_DIR := "res://assets/forage/" # made by tools/make_forage.py
const MINE_DIR := "res://assets/mine/" # made by tools/make_mine.py
const SPRINKLER_ICON := "res://assets/farm/sprinkler.png" # made by tools/make_sprinkler.py
## Crops the player can plant, in hotbar/shop order (the order you unlock them in)
const CROP_TYPES: Array[String] = ["carrot", "wheat", "radish", "potato", "parsnip", "cabbage",
	"beetroot", "sunflower", "kale", "cauliflower", "pumpkin"]
## minutes = real minutes until ripe once watered, seed = shop price, sell = price per
## harvested crop, level = farming level that unlocks the seeds, xp = farming XP per harvest.
## Quick crops pay best if you stay and replant; slow ones earn more each time you come back.
const CROP_DATA := {
	"carrot": {"minutes": 2, "seed": 4, "sell": 10, "level": 1, "xp": 2},
	"wheat": {"minutes": 3, "seed": 3, "sell": 8, "level": 1, "xp": 2},
	"radish": {"minutes": 5, "seed": 4, "sell": 14, "level": 2, "xp": 3},
	"potato": {"minutes": 10, "seed": 6, "sell": 20, "level": 2, "xp": 4},
	"parsnip": {"minutes": 20, "seed": 8, "sell": 28, "level": 3, "xp": 5},
	"cabbage": {"minutes": 60, "seed": 10, "sell": 45, "level": 4, "xp": 8},
	"beetroot": {"minutes": 30, "seed": 10, "sell": 38, "level": 5, "xp": 7},
	"sunflower": {"minutes": 90, "seed": 14, "sell": 65, "level": 5, "xp": 11},
	"kale": {"minutes": 120, "seed": 16, "sell": 85, "level": 6, "xp": 14},
	"cauliflower": {"minutes": 180, "seed": 22, "sell": 120, "level": 7, "xp": 20},
	"pumpkin": {"minutes": 240, "seed": 28, "sell": 160, "level": 8, "xp": 26},
}
## Things you can sell that aren't crops (xp = farming XP for collecting one)
const OTHER_ITEMS := {
	"fish": {"sell": 5, "xp": 1},
	"eel": {"sell": 22, "xp": 3, "icon": FORAGE_DIR + "eel.png"}, # only bites in the rain
	"egg": {"sell": 12, "xp": 3},
	"milk": {"sell": 30, "xp": 6},
	# foraged (see forage.gd); their icons are in assets/forage
	"mushroom": {"sell": 9, "xp": 1, "icon": FORAGE_DIR + "mushroom.png"},
	"berry": {"sell": 4, "xp": 1, "icon": FORAGE_DIR + "berry.png"},
	"orange": {"sell": 5, "xp": 1, "icon": FORAGE_DIR + "orange.png"},
	"shell": {"sell": 14, "xp": 1, "icon": FORAGE_DIR + "shell.png"},
	# from the mine (see mine.gd); digging isn't farming, so no XP
	"stone": {"sell": 2, "xp": 0, "icon": MINE_DIR + "stone.png"},
	"coal": {"sell": 8, "xp": 0, "icon": MINE_DIR + "coal.png"},
	"copper": {"sell": 15, "xp": 0, "icon": MINE_DIR + "copper.png"},
	"shard": {"sell": 28, "xp": 0, "icon": MINE_DIR + "shard.png"},
}
## Total XP needed to reach each farming level: LEVEL_XP[0] is level 1, [1] is level 2...
const LEVEL_XP: Array[int] = [0, 30, 100, 220, 400, 650, 1000, 1500, 2200, 3000]
const STAGES := 5 # <crop>_00 (seed) .. <crop>_04 (ripe); <crop>_05 is the harvested item
const RIPE := STAGES - 1

var highlight_cell := Vector2i(-1, -1) ## the tile the player is aiming at (outlined)
var highlight_length := 1 ## how many tiles in a row the tool reaches (upgraded hoe / can: 3)
var highlight_dir := 1 ## which way that row runs from highlight_cell: 1 = right, -1 = left
var show_highlight := false
var highlight_ok := true ## normal gold brackets if the current tool works there, red if not

var _ground: TileMapLayer
var _soil_dry: Texture2D
var _soil_wet: Texture2D
var _corners := {} # "tl", "tr", "bl", "br" -> the pack's gold bracket textures
var _time := 0.0
var _sparkle_time := 0.0 # until the next twinkle on a ripe crop
## cell -> {soil: Sprite2D, crop: Sprite2D or null, type, stage, wet,
##          grown: real seconds of growing so far}
var _plots := {}
var _last_time := 0.0 # the computer's clock (unix seconds) when the crops last grew
var _sprinklers := {} # cell -> Sprite2D


func _ready() -> void:
	_last_time = Time.get_unix_time_from_system()
	_ground = get_parent().get_node("Ground")
	transform = _ground.transform # same space as the tiles, even if the layer is moved/scaled
	_soil_dry = load(CROPS_DIR + "soil_00.png")
	_soil_wet = load(CROPS_DIR + "soil_01.png")
	for corner in ["tl", "tr", "bl", "br"]:
		_corners[corner] = load("res://assets/Sunnyside_World_Assets/UI/selectbox_%s.png" % corner)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw() # keeps the aim brackets in sync with the player and bouncing
	# Crops grow by the computer's clock (checked twice a second)
	var now := Time.get_unix_time_from_system()
	if absf(now - _last_time) >= 0.5:
		_advance(maxf(0.0, now - _last_time)) # (0 if somebody set the clock back)
		_last_time = now
	# Ripe crops twinkle now and then, so you can spot what's ready to pick
	_sparkle_time -= delta
	if _sparkle_time <= 0.0:
		_sparkle_time = 0.5
		var ripe := _plots.keys().filter(func(cell): return _plots[cell].crop != null and _plots[cell].stage >= RIPE)
		if not ripe.is_empty():
			var spot := to_global(_ground.map_to_local(ripe.pick_random())) + Vector2(randf_range(-5, 5), randf_range(-10, 0))
			Juice.puff(spot, Juice.SPARKLE, 2, 6.0, -14.0)


## Lets `seconds` of real time pass on the farm: watered crops grow, and sprinklers
## wet the soil around them again.
func _advance(seconds: float) -> void:
	for cell in _plots:
		var plot: Dictionary = _plots[cell]
		if not plot.wet or plot.crop == null or plot.stage >= RIPE:
			continue
		plot.grown += seconds
		# Spread the 4 growth stages evenly over the crop's growing time
		var total := grow_seconds(plot.type)
		var stage := RIPE if plot.grown >= total else int(plot.grown / total * RIPE)
		if stage != plot.stage:
			plot.stage = stage
			_update_crop_sprite(cell)
			Juice.squash(plot.crop, -0.25) # stretches up as it grows
	for cell in _sprinklers:
		_sprinkle(cell)


## A word about the crop on a tile, for the player's prompt: "Needs water" or how long
## until it's ripe. "" for empty soil and ripe crops.
func status_at(world_pos: Vector2) -> String:
	var cell := cell_at(world_pos)
	if not _plots.has(cell) or _plots[cell].crop == null or _plots[cell].stage >= RIPE:
		return ""
	var plot: Dictionary = _plots[cell]
	if not plot.wet:
		return "Needs water"
	return "Ripe in " + time_text(grow_seconds(plot.type) - plot.grown)


## How many crops are planted and have been watered (for Hazel's first lesson).
func count_growing() -> int:
	return _plots.values().filter(func(plot): return plot.crop != null and (plot.wet or plot.grown > 0)).size()


## True if that tile is soil or has a sprinkler on it.
func has_plot(cell: Vector2i) -> bool:
	return _plots.has(cell) or _sprinklers.has(cell)


func has_crops() -> bool:
	return _plots.values().any(func(plot): return plot.crop != null)


func _draw() -> void:
	if not show_highlight:
		return
	# Gold corner brackets around the tile (or the row of tiles), bouncing out by a pixel and back
	var first := _ground.map_to_local(highlight_cell) - Vector2(8, 8)
	var tile := Rect2(first, Vector2(16 * highlight_length, 16))
	if highlight_dir < 0:
		tile.position.x -= 16 * (highlight_length - 1)
	var d := 3.0 + (1.0 if fmod(_time, 0.9) < 0.45 else 0.0)
	var tint := Color.WHITE if highlight_ok else Color(1.0, 0.4, 0.4)
	var size: Vector2 = _corners["tl"].get_size()
	draw_texture(_corners["tl"], tile.position + Vector2(-d, -d), tint)
	draw_texture(_corners["tr"], Vector2(tile.end.x - size.x + d, tile.position.y - d), tint)
	draw_texture(_corners["bl"], Vector2(tile.position.x - d, tile.end.y - size.y + d), tint)
	draw_texture(_corners["br"], tile.end - size + Vector2(d, d), tint)


## World position -> tile coordinates of the Ground layer.
func cell_at(world_pos: Vector2) -> Vector2i:
	return _ground.local_to_map(_ground.to_local(world_pos))


func can_till(world_pos: Vector2) -> bool:
	var cell := cell_at(world_pos)
	return not _plots.has(cell) and not _sprinklers.has(cell) and get_parent().is_farmable(cell)


func can_plant(world_pos: Vector2) -> bool:
	var cell := cell_at(world_pos)
	return _plots.has(cell) and _plots[cell].crop == null and not _sprinklers.has(cell)


func can_water(world_pos: Vector2) -> bool:
	var cell := cell_at(world_pos)
	return _plots.has(cell) and not _plots[cell].wet


## Hoe: turn a free grass tile into dry soil.
func till(world_pos: Vector2) -> bool:
	if not can_till(world_pos):
		return false
	var cell := cell_at(world_pos)
	var soil := Sprite2D.new()
	soil.texture = _soil_dry
	soil.position = _ground.map_to_local(cell)
	add_child(soil)
	Juice.pop_in(soil, 0.2)
	_plots[cell] = {"soil": soil, "crop": null, "type": "", "stage": 0, "wet": false, "grown": 0.0}
	return true


## Seeds: plant a crop on empty soil.
func plant(world_pos: Vector2, crop_type: String) -> bool:
	if not can_plant(world_pos):
		return false
	var cell := cell_at(world_pos)
	var plot: Dictionary = _plots[cell]
	plot.type = crop_type
	plot.stage = 0
	plot.grown = 0.0
	plot.crop = Sprite2D.new()
	plot.crop.centered = false
	add_child(plot.crop)
	_update_crop_sprite(cell)
	Juice.pop_in(plot.crop)
	return true


## Watering can: make soil wet. It stays wet until the crop on it is harvested.
func water(world_pos: Vector2) -> bool:
	if not can_water(world_pos):
		return false
	var plot: Dictionary = _plots[cell_at(world_pos)]
	_set_wet(plot, true)
	if plot.crop != null:
		Juice.squash(plot.crop, 0.2) # the plant wobbles under the water
	return true


## Rain: all the soil is wet (called again and again while it rains).
func soak() -> void:
	for plot in _plots.values():
		_set_wet(plot, true)


## Returns the crop name if a ripe crop was picked, otherwise "".
func harvest(world_pos: Vector2) -> String:
	var cell := cell_at(world_pos)
	if not is_ripe(world_pos):
		return ""
	var plot: Dictionary = _plots[cell]
	var crop_type: String = plot.type
	plot.crop.queue_free()
	plot.crop = null
	plot.type = ""
	_set_wet(plot, false) # the soil stays, ready for new seeds
	return crop_type


func is_ripe(world_pos: Vector2) -> bool:
	var cell := cell_at(world_pos)
	return _plots.has(cell) and _plots[cell].crop != null and _plots[cell].stage >= RIPE


# --- Sprinklers ---------------------------------------------------------------

func has_sprinkler(world_pos: Vector2) -> bool:
	return _sprinklers.has(cell_at(world_pos))


## A sprinkler needs a free tile: grass you could dig, or empty soil.
func can_place_sprinkler(world_pos: Vector2) -> bool:
	return can_till(world_pos) or can_plant(world_pos)


## Puts a sprinkler down. It keeps the soil around it wet.
func place_sprinkler(world_pos: Vector2) -> bool:
	if not can_place_sprinkler(world_pos):
		return false
	var cell := cell_at(world_pos)
	_add_sprinkler(cell)
	Juice.pop_in(_sprinklers[cell])
	_sprinkle(cell)
	return true


## Picks a sprinkler back up. False if there isn't one there.
func remove_sprinkler(world_pos: Vector2) -> bool:
	var cell := cell_at(world_pos)
	if not _sprinklers.has(cell):
		return false
	_sprinklers[cell].queue_free()
	_sprinklers.erase(cell)
	return true


func _add_sprinkler(cell: Vector2i) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load(SPRINKLER_ICON)
	sprite.position = _ground.map_to_local(cell)
	add_child(sprite)
	_sprinklers[cell] = sprite


## Wets the soil on the eight tiles around a sprinkler.
func _sprinkle(cell: Vector2i) -> void:
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			var near: Vector2i = cell + Vector2i(x, y)
			if near != cell and _plots.has(near):
				_set_wet(_plots[near], true)


# --- Save / load -------------------------------------------------------------

## Every plot (and sprinkler) as plain data, for the save file.
func get_state() -> Array:
	var list := []
	for cell in _plots:
		var plot: Dictionary = _plots[cell]
		list.append({"cell": [cell.x, cell.y], "type": plot.type, "stage": plot.stage,
			"wet": plot.wet, "seconds": plot.grown})
	for cell in _sprinklers:
		list.append({"sprinkler": [cell.x, cell.y]})
	list.append({"saved_at": Time.get_unix_time_from_system()}) # to catch up when it's loaded
	return list


## Rebuilds the farm from saved data, and lets the time since then pass.
func set_state(list: Array) -> void:
	var saved_at := 0.0
	for data in list:
		if data.has("saved_at"):
			saved_at = data["saved_at"]
			continue
		if data.has("sprinkler"):
			continue # after the soil, so they sit on top of it
		var cell := Vector2i(data["cell"][0], data["cell"][1])
		var soil := Sprite2D.new()
		soil.position = _ground.map_to_local(cell)
		add_child(soil)
		var plot := {"soil": soil, "crop": null, "type": data["type"], "stage": int(data["stage"]),
			"wet": false, "grown": float(data.get("seconds", 0.0))}
		_plots[cell] = plot
		_set_wet(plot, data["wet"])
		if plot.type != "" and not data.has("seconds"): # a save from before real time: keep its stage
			plot.grown = grow_seconds(plot.type) * plot.stage / RIPE
		if plot.type != "":
			plot.crop = Sprite2D.new()
			plot.crop.centered = false
			add_child(plot.crop)
			_update_crop_sprite(cell)
	for data in list:
		if data.has("sprinkler"):
			_add_sprinkler(Vector2i(data["sprinkler"][0], data["sprinkler"][1]))
	_last_time = Time.get_unix_time_from_system()
	if saved_at > 0.0:
		_advance(maxf(0.0, _last_time - saved_at))


# --- Shared farming numbers ---------------------------------------------------

## Icon of a crop: the seed (stage 0) or the harvested item (stage 5).
static func crop_texture(crop_type: String, stage: int) -> Texture2D:
	return load(CROPS_DIR + "%s_%02d.png" % [crop_type, stage])


## What one of these sells for (crops, fish, eggs, milk, foraged things).
static func item_price(item: String) -> int:
	return OTHER_ITEMS[item]["sell"] if OTHER_ITEMS.has(item) else CROP_DATA[item]["sell"]


static func item_icon(item: String) -> Texture2D:
	if OTHER_ITEMS.has(item):
		return load(OTHER_ITEMS[item].get("icon", CROPS_DIR + item + ".png"))
	return crop_texture(item, STAGES)


## Farming XP for harvesting / collecting one (0 for things like wood).
static func item_xp(item: String) -> int:
	if OTHER_ITEMS.has(item):
		return OTHER_ITEMS[item]["xp"]
	return CROP_DATA[item]["xp"] if CROP_DATA.has(item) else 0


## Everything you can sell, in shop order.
static func sellable_items() -> Array:
	return CROP_TYPES + OTHER_ITEMS.keys()


## Real seconds a crop needs to ripen.
static func grow_seconds(crop_type: String) -> float:
	return CROP_DATA[crop_type]["minutes"] * 60.0


## Real seconds as words: "1h 30m", "12m", "1m 30s", "45s".
static func time_text(seconds: float) -> String:
	var whole := maxi(1, ceili(seconds))
	if whole >= 600: # no need to count the seconds yet
		var minutes := ceili(whole / 60.0)
		if minutes < 60:
			return "%dm" % minutes
		return "%dh" % (minutes / 60) if minutes % 60 == 0 else "%dh %02dm" % [minutes / 60, minutes % 60]
	if whole >= 60:
		return "%dm" % (whole / 60) if whole % 60 == 0 else "%dm %02ds" % [whole / 60, whole % 60]
	return "%ds" % whole


## Farming level (1, 2, 3...) for a total amount of XP.
static func level_for(xp: int) -> int:
	var level := 1
	for i in LEVEL_XP.size():
		if xp >= LEVEL_XP[i]:
			level = i + 1
	return level


## How far through the current level you are, 0..1 (1 at the top level).
static func level_progress(xp: int) -> float:
	var level := level_for(xp)
	if level >= LEVEL_XP.size():
		return 1.0
	return float(xp - LEVEL_XP[level - 1]) / (LEVEL_XP[level] - LEVEL_XP[level - 1])


func _set_wet(plot: Dictionary, wet: bool) -> void:
	plot.wet = wet
	plot.soil.texture = _soil_wet if wet else _soil_dry


func _update_crop_sprite(cell: Vector2i) -> void:
	var plot: Dictionary = _plots[cell]
	var tex := crop_texture(plot.type, plot.stage)
	plot.crop.texture = tex
	# Crop sprites have different sizes: center them and stand them on the soil.
	# The sprite's own position is where it stands, so bounces grow from the ground up.
	var bottom := _ground.map_to_local(cell) + Vector2(0, 4)
	plot.crop.position = bottom
	plot.crop.offset = (bottom - tex.get_size() * Vector2(0.5, 1.0)).round() - bottom
