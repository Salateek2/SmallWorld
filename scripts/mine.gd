extends Node2D
## SmallWorld old mine: the cave you reach through the timbered entrance by the pines.
## Created at runtime by map_generator (named "Mine"), past the map's right edge like the
## tavern hall, so it never touches the island's own map.
## LAYOUT below is the whole cave, one letter per tile: change it to change the mine.
## Rocks take a few swings of the pickaxe, drop ore, and are back a few days later (REGROW_DAYS).
## Past the stone door (D) lie the shards. It opens in chapter 3 (story flag "door_open").
## The door and the wall of names are "characters" in story_text.gd: TALK["mine_door"] and ["mine_wall"].

const Farm := preload("res://scripts/farm.gd")
const ART := "res://assets/mine/"
const FIRE := "res://assets/Sunnyside_World_Assets/Elements/VFX/Fire/spr_deco_fire_01_strip4.png"
const FIRE_FRAME_WIDTH := 5
const SOURCE_ID := 0
const MARGIN := 600.0 # dark space around the cave that the camera may show

## # rock wall   . floor   E the way out   D the stone door (2 wide)   W the wall of names (3 wide)
## Rocks, 2 tiles wide with the letter on the left one: s stone, k coal, c copper, b shards
const LAYOUT: Array[String] = [
	"########################################",
	"########################################",
	"###############WWW######################",
	"############...........########.....####",
	"##########..b.........b...###..b...b.###",
	"#########................b...........###",
	"#########..b..........b..........b...###",
	"##########..s............####...s...####",
	"############...........#######.....#####",
	"################..######################",
	"################..######################",
	"################DD######################",
	"################..######################",
	"######.....#####..#####......###########",
	"####..s..k...##....###..c..s...#########",
	"###..........................k..########",
	"###..c...s...................c..########",
	"####....k............s.........#########",
	"######....####....######...s..##########",
	"########..#####..########....###########",
	"########..#####..#########..############",
	"######......###..#####........##########",
	"####..k...s..........s....c....#########",
	"####............................########",
	"#####..s...c........k..s....s..#########",
	"#######.....###..####.......############",
	"###############..#######################",
	"##############....######################",
	"#############......#####################",
	"#############......#####################",
	"##############....######################",
	"###############E########################",
]
const TORCHES: Array[Vector2i] = [Vector2i(14, 26), Vector2i(17, 26), Vector2i(8, 12), Vector2i(26, 12),
	Vector2i(7, 20), Vector2i(24, 20)]
const RAIL_X := 16 # the rails run up this column from the entrance, then turn left to the cart
const RAIL_ROWS := Vector2i(17, 30)
const CART := Vector2i(13, 16)

# Tiles of the pack's cave set
const WALL := Vector2i(6, 1)
const FACE: Array[Vector2i] = [Vector2i(9, 29), Vector2i(13, 29)] # wall above a floor tile
const FACE_CORNERS: Array[Vector2i] = [Vector2i(10, 29), Vector2i(12, 29)] # floor corners: top left, top right
const FLOOR_CORNERS: Array[Vector2i] = [Vector2i(10, 31), Vector2i(12, 31)] # bottom left, bottom right
const FLOORS: Array[Vector2i] = [Vector2i(11, 30), Vector2i(11, 30), Vector2i(10, 30), Vector2i(12, 30)]
const RAIL := Vector2i(48, 8)
const RAIL_TURN := Vector2i(48, 7)
const RAIL_ACROSS := Vector2i(47, 7)
const CART_TILES := Vector2i(44, 6) # 1 x 2

## What each kind of rock looks like (top-left of the 2 x 2 tiles, one of these) and drops.
const ROCKS := {
	"s": {"tiles": [Vector2i(49, 29), Vector2i(51, 29)], "drops": {"stone": 3}},
	"k": {"tiles": [Vector2i(49, 23), Vector2i(51, 23)], "drops": {"coal": 2, "stone": 1}},
	"c": {"tiles": [Vector2i(49, 27), Vector2i(51, 27)], "drops": {"copper": 2, "stone": 1}},
	"b": {"tiles": [Vector2i(49, 25), Vector2i(51, 25)], "drops": {"shard": 2}, "glows": true},
}
const HITS := 4 # swings to break a rock...
const HITS_COPPER := 2 # ...and with the copper pickaxe
const REGROW_DAYS := 3
const ROCK_REACH := 9.0 # how close your feet must be to a rock to hit it
const LOOK_REACH := 26.0 # ...and to the door or the wall of names to look at them

const DARKNESS := Color(0.3, 0.27, 0.42) ## the light down here, whatever the time of day
const TORCH_LIGHT := Color(1.0, 0.72, 0.42)
const DAYLIGHT := Color(0.85, 0.95, 1.0)
const SHARD_LIGHT := Color(0.35, 0.8, 1.0)

var origin := Vector2i.ZERO ## the cave's top-left tile (set by map_generator)

var _world: Node
var _rocks := {} # cell of a rock's letter -> {"kind", "node", "hits"}
var _broken := {} # cell -> the day it was broken
var _door: Sprite2D
var _door_walls: Array[CollisionShape2D] = []
var _door_at := Vector2.ZERO # where you stand to look at it (and the wall): the middle of its foot
var _wall_at := Vector2.ZERO
var _player_light: PointLight2D
var _glow: Texture2D


func _ready() -> void:
	_world = get_parent()
	_glow = load(ART + "light.png")
	_build_cave()
	_build_door()
	for y in LAYOUT.size():
		for x in LAYOUT[y].length():
			if ROCKS.has(LAYOUT[y][x]):
				_add_rock(Vector2i(x, y))
	for cell in TORCHES:
		_add_torch(cell)
	var clock := _world.get_node_or_null("DayNight")
	if clock:
		clock.new_day.connect(_on_new_day)
	Story.changed.connect(_update_door)
	_update_door()


func _process(_delta: float) -> void:
	if _player_light == null or not _player_light.enabled:
		return # nobody down here
	# A rock you're standing behind is drawn in front of you
	var feet: float = _player_light.global_position.y
	for cell in _rocks:
		var rock: Node2D = _rocks[cell]["node"]
		rock.z_index = 1 if feet < rock.global_position.y - 8.0 else 0
	_player_light.texture_scale = 2.6 if Story.flags.has("lantern") else 1.5


func rect() -> Rect2i:
	return Rect2i(origin, Vector2i(LAYOUT[0].length(), LAYOUT.size()))


func exit_cell() -> Vector2i:
	var last := LAYOUT.size() - 1
	return origin + Vector2i(LAYOUT[last].find("E"), last)


## True for the part behind the stone door.
func is_deep(cell: Vector2i) -> bool:
	return rect().has_point(cell) and cell.y - origin.y < _row_of("D")


func is_floor(cell: Vector2i) -> bool:
	return _is_open(cell - origin)


## Where the camera may go while you're in the mine, in world pixels.
func camera_area() -> Rect2:
	return Rect2(_corner(Vector2i.ZERO), Vector2(rect().size * 16)).grow(MARGIN)


## Called by map_generator when the player comes in or leaves: dark in here, light outside.
func set_player_inside(player: Node2D, inside: bool) -> void:
	if _player_light == null:
		_player_light = _make_light(Color(1.0, 0.88, 0.7), 1.5, 0.75)
		player.add_child(_player_light)
	_player_light.enabled = inside
	var clock := _world.get_node_or_null("DayNight")
	if clock:
		clock.set_indoor_light(DARKNESS if inside else null)


# --- Mining --------------------------------------------------------------------

## The rock you could hit from here: its cell, or (-1, -1). One on the side you face wins.
func rock_near(world_pos: Vector2, facing: float) -> Vector2i:
	var feet := world_pos + Vector2(0, 5)
	var best := Vector2i(-1, -1)
	var best_score := INF
	for cell in _rocks:
		var foot := Rect2(_corner(cell), Vector2(32, 16))
		var nearest := feet.clamp(foot.position, foot.end)
		var distance := feet.distance_to(nearest)
		if distance > ROCK_REACH + 5.0: # (5: half the width of your feet)
			continue
		var behind := (foot.get_center().x - feet.x) * facing < 0.0
		var score := distance + (20.0 if behind else 0.0)
		if score < best_score:
			best = cell
			best_score = score
	return best


## The middle of a rock, in world pixels.
func rock_position(cell: Vector2i) -> Vector2:
	return _corner(cell) + Vector2(16, 6)


## One swing of the pickaxe. Returns true if the rock broke (its ore pops out).
func hit(cell: Vector2i, copper: bool) -> bool:
	if not _rocks.has(cell):
		return false
	var rock: Dictionary = _rocks[cell]
	rock["hits"] += 1
	if rock["hits"] < (HITS_COPPER if copper else HITS):
		var sprite: Sprite2D = rock["node"].get_node("Sprite")
		var tween := sprite.create_tween()
		for x in [1.5, -1.5, 1.0, 0.0]:
			tween.tween_property(sprite, "position:x", x, 0.04)
		return false
	var drops: Dictionary = ROCKS[rock["kind"]]["drops"]
	for item in drops:
		_world.drop_items(rock_position(cell), item, Farm.item_icon(item), drops[item], Vector2(10, 20))
	_remove_rock(cell)
	_broken[cell] = _today()
	return true


func _remove_rock(cell: Vector2i) -> void:
	_rocks[cell]["node"].queue_free()
	_rocks.erase(cell)


func _on_new_day(day: int) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	for cell in _broken.keys():
		if player and player.global_position.distance_to(rock_position(cell)) < 32.0:
			continue # you're standing there: it's back tomorrow
		if day - int(_broken[cell]) >= REGROW_DAYS:
			_broken.erase(cell)
			_add_rock(cell)


# --- The door and the wall of names ----------------------------------------------

## What E would look at from here: {"text", "at", "id"} (id = its rules in TALK), or {}.
func look_target(world_pos: Vector2) -> Dictionary:
	if world_pos.distance_to(_door_at) < LOOK_REACH and _door.visible:
		return {"text": "Look", "at": _door_at + Vector2(0, -8), "id": "mine_door"}
	if world_pos.distance_to(_wall_at) < LOOK_REACH:
		return {"text": "Read", "at": _wall_at + Vector2(0, -8), "id": "mine_wall"}
	return {}


## Where the story wants you in here right now (world position), or Vector2.INF.
func story_spot() -> Vector2:
	if _door.visible and Story.has_news("mine_door"):
		return _door_at
	if Story.has_news("mine_wall"):
		return _wall_at
	return Vector2.INF


func _update_door() -> void:
	var open := Story.flags.has("door_open")
	if _door.visible == not open:
		return
	_door.visible = not open
	for shape in _door_walls:
		shape.set_deferred("disabled", open)


# --- Building it ------------------------------------------------------------------

func _build_cave() -> void:
	var backdrop := ColorRect.new() # darkness all around
	backdrop.color = Color8(62, 39, 49) # the same as the WALL tile, so the cave has no edge
	backdrop.position = to_local(camera_area().position)
	backdrop.size = camera_area().size
	add_child(backdrop)

	var ground: TileMapLayer = _world.get_node("Ground")
	var tiles := _tile_layer(ground)
	var rails := _tile_layer(ground)
	var walls := StaticBody2D.new()
	add_child(walls)
	var size := rect().size
	for y in size.y:
		var wall_from := -1 # runs of wall become one solid block
		for x in size.x + 1:
			var cell := Vector2i(x, y)
			var solid := x < size.x and not _is_open(cell)
			if solid and wall_from < 0:
				wall_from = x
			elif not solid and wall_from >= 0:
				_add_wall(walls, Rect2(_corner(Vector2i(wall_from, y)), Vector2((x - wall_from) * 16, 16)))
				wall_from = -1
			if x < size.x:
				tiles.set_cell(origin + cell, SOURCE_ID, _tile_for(cell))
	# A wall right behind the way out, so nobody walks into the dark
	_add_wall(walls, Rect2(_corner(exit_cell() - origin + Vector2i(-1, 1)), Vector2(48, 16)))

	for y in range(RAIL_ROWS.x, RAIL_ROWS.y + 1):
		rails.set_cell(origin + Vector2i(RAIL_X, y), SOURCE_ID, RAIL)
	rails.set_cell(origin + Vector2i(RAIL_X, CART.y), SOURCE_ID, RAIL_TURN)
	for x in range(CART.x, RAIL_X):
		rails.set_cell(origin + Vector2i(x, CART.y), SOURCE_ID, RAIL_ACROSS)
	var cart := Sprite2D.new()
	cart.texture = _tiles_texture(CART_TILES, Vector2i(1, 2))
	cart.centered = false
	cart.position = to_local(_corner(CART + Vector2i(0, -1)))
	add_child(cart)
	_add_wall(walls, Rect2(_corner(CART) + Vector2(1, 0), Vector2(14, 11)))

	_add_light(_corner(exit_cell() - origin) + Vector2(8, 12), DAYLIGHT, 0.8, 0.9) # daylight at the way out

	# The wall of names hangs over the W tiles
	var names := Sprite2D.new()
	names.texture = load(ART + "names.png")
	names.centered = false
	var row := _row_of("W")
	var left := Vector2i(LAYOUT[row].find("W"), row)
	names.position = to_local(_corner(left) + Vector2(0, -16))
	add_child(names)
	_wall_at = _corner(left) + Vector2(24, 22)
	_add_light(_corner(left) + Vector2(24, 4), SHARD_LIGHT, 1.1, 0.6)


func _build_door() -> void:
	var row := _row_of("D")
	var left := Vector2i(LAYOUT[row].find("D"), row)
	_door = Sprite2D.new()
	_door.texture = load(ART + "door.png")
	_door.hframes = 2
	_door.frame = 1
	_door.centered = false
	_door.position = to_local(_corner(left) + Vector2(0, -16))
	add_child(_door)
	var light := _make_light(SHARD_LIGHT, 0.7, 0.5)
	light.position = Vector2(16, 14)
	_door.add_child(light) # goes out with the door
	var body := StaticBody2D.new()
	add_child(body)
	_door_walls.append(_add_wall(body, Rect2(_corner(left), Vector2(32, 16))))
	_door_at = _corner(left) + Vector2(16, 22)


## A cave tile you can stand on (rocks and the door stand on floor too).
func _is_open(cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= LAYOUT.size() or cell.x < 0 or cell.x >= LAYOUT[0].length():
		return false
	return not LAYOUT[cell.y][cell.x] in ["#", "W"]


## Floor with rounded corners, a rock face where a wall stands above floor, dark rock elsewhere.
func _tile_for(cell: Vector2i) -> Vector2i:
	if not _is_open(cell):
		if _is_open(cell + Vector2i(0, 1)):
			return FACE[(cell.x + cell.y) % 2]
		return WALL
	var up := _is_open(cell + Vector2i(0, -1))
	var down := _is_open(cell + Vector2i(0, 1))
	var left := _is_open(cell + Vector2i(-1, 0))
	var right := _is_open(cell + Vector2i(1, 0))
	if left != right: # against a side wall: corners
		if not up and down:
			return FACE_CORNERS[0 if right else 1]
		if not down and up:
			return FLOOR_CORNERS[0 if right else 1]
	return FLOORS[(cell.x * 7 + cell.y * 13) % FLOORS.size()]


func _add_rock(cell: Vector2i) -> void:
	var kind := LAYOUT[cell.y][cell.x]
	var looks: Array = ROCKS[kind]["tiles"]
	var rock := StaticBody2D.new()
	rock.position = to_local(_corner(cell) + Vector2(16, 16)) # the middle of its foot
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = _tiles_texture(looks[(cell.x + cell.y) % looks.size()], Vector2i(2, 2))
	sprite.offset = Vector2(0, -16)
	rock.add_child(sprite)
	_add_wall(rock, Rect2(_corner(cell) + Vector2(5, 2), Vector2(22, 11)))
	add_child(rock)
	if ROCKS[kind].get("glows", false):
		var light := _make_light(SHARD_LIGHT, 0.6, 0.55)
		light.position = Vector2(0, -12)
		rock.add_child(light)
	_rocks[cell] = {"kind": kind, "node": rock, "hits": 0}


func _add_torch(cell: Vector2i) -> void:
	var at := _corner(cell)
	var torch := Sprite2D.new()
	torch.texture = load(ART + "torch.png")
	torch.position = to_local(at + Vector2(8, 9))
	add_child(torch)
	var strip: Texture2D = load(FIRE)
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", 8.0)
	for i in 4:
		var atlas := AtlasTexture.new()
		atlas.atlas = strip
		atlas.region = Rect2(i * FIRE_FRAME_WIDTH, 0, FIRE_FRAME_WIDTH, strip.get_height())
		frames.add_frame("default", atlas)
	var fire := AnimatedSprite2D.new()
	fire.sprite_frames = frames
	fire.position = to_local(at + Vector2(8, 1))
	fire.play()
	fire.frame = cell.x % 4 # not all in step
	add_child(fire)
	_add_light(at + Vector2(8, 6), TORCH_LIGHT, 1.2, 0.7)


func _add_light(at: Vector2, colour: Color, size: float, energy: float) -> void:
	var light := _make_light(colour, size, energy)
	light.position = to_local(at)
	add_child(light)


func _make_light(colour: Color, size: float, energy: float) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = _glow
	light.color = colour
	light.texture_scale = size
	light.energy = energy
	return light


func _add_wall(body: Node2D, area: Rect2) -> CollisionShape2D:
	var shape := RectangleShape2D.new()
	shape.size = area.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = to_local(area.get_center()) - body.position
	body.add_child(collision)
	return collision


func _tile_layer(ground: TileMapLayer) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.tile_set = ground.tile_set
	layer.collision_enabled = false
	layer.position = ground.position
	add_child(layer)
	return layer


func _tiles_texture(tile: Vector2i, size: Vector2i) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	var ground: TileMapLayer = _world.get_node("Ground")
	atlas.atlas = (ground.tile_set.get_source(SOURCE_ID) as TileSetAtlasSource).texture
	atlas.region = Rect2(tile * 16, size * 16)
	return atlas


## The first row of the layout with this letter in it.
func _row_of(letter: String) -> int:
	for y in LAYOUT.size():
		if LAYOUT[y].contains(letter):
			return y
	return -1


## Top-left corner of a cave tile, in world pixels.
func _corner(cell: Vector2i) -> Vector2:
	return _world.cell_to_world(origin + cell) - Vector2(8, 8)


func _today() -> int:
	var clock := _world.get_node_or_null("DayNight")
	return clock.day if clock else 1


## The broken rocks, for the save file.
func get_state() -> Array:
	var broken := []
	for cell in _broken:
		broken.append([cell.x, cell.y, _broken[cell]])
	return broken


func set_state(data: Array) -> void:
	for cell in _broken:
		_add_rock(cell)
	_broken.clear()
	for entry in data:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		if _rocks.has(cell): # (the layout may have changed since)
			_remove_rock(cell)
			_broken[cell] = int(entry[2])
