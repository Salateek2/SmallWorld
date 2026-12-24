extends CanvasLayer
## Gus's smithy: buy tools, copper upgrades and sprinklers from the blacksmith.
## Most of it unlocks with your farming level.
## Opened by talking to Gus (E) at his anvil. Built in code in the pack's pixel style.
## Click Buy (or arrow keys + Enter). Esc or E closes it.

signal closed

const UIStyle := preload("res://scripts/ui_style.gd")
const Farm := preload("res://scripts/farm.gd")
const UI := "res://assets/Sunnyside_World_Assets/UI/"
const DARK_TEXT := Color(0.24, 0.16, 0.12)
const SOFT_TEXT := Color(0.42, 0.3, 0.24)
const CREAM := Color(1.0, 0.94, 0.82)

## What Gus makes. One of:  tool = the player's Tool it gives ,
## upgrade = the Tool it turns into copper (reaches 3 tiles), sprinkler = one more sprinkler.
## needs = ore to hand over as well as the coins. unless = not for sale while this story condition holds.
## level = farming level needed (1 if left out).
const WARES := [
	{"name": "Copper Hoe", "icon": "shovel.png", "price": 150, "upgrade": 1, "level": 2, # Tool.HOE
		"text": "Digs three tiles in a row with one swing."},
	{"name": "Copper Watering Can", "icon": "water.png", "price": 220, "upgrade": 3, "level": 3, # Tool.WATER
		"text": "Waters three tiles in a row at once."},
	{"name": "Sprinkler", "icon": Farm.SPRINKLER_ICON, "price": 120, "sprinkler": true, "level": 4,
		"text": "Waters the 8 tiles around it every morning. Pick it on your tool bar to place."},
	{"name": "Iron Sword", "icon": "sword.png", "price": 60, "tool": 4, # Tool.SWORD
		"text": "Slashes bushes and flowers, and keeps goblins at bay."},
	{"name": "Pickaxe", "icon": "pickaxe.png", "price": 120, "tool": 7, "level": 3, # Tool.PICKAXE
		"unless": "quest:gus_handle", # he's making you one
		"text": "Breaks rocks. The old mine is in the cliff by the pines."},
	{"name": "Copper Pickaxe", "icon": "pickaxe.png", "price": 200, "upgrade": 7, "level": 4,
		"needs": {"copper": 8},
		"text": "Breaks rocks in half the swings. Bring Gus 8 copper for it."},
]

var player: Node ## set by the player when it opens the window

var _coins: Label
var _rows: VBoxContainer


func _ready() -> void:
	layer = 10
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.nine("dt", 4, 20))
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)

	var header := HBoxContainer.new()
	var title := _label("Gus's Smithy", 24, CREAM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_coins = _label("", 16, Color(1, 0.85, 0.35))
	header.add_child(_coins)
	column.add_child(header)
	column.add_child(_label("Gus: \"Need something forged? Best steel on the island.\"", 8, Color(1, 0.9, 0.75)))

	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 8)
	column.add_child(_rows)

	var close := Button.new()
	close.text = "Close (Esc)"
	close.pressed.connect(close_shop)
	column.add_child(close)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("use"):
		get_viewport().set_input_as_handled()
		close_shop()


func close_shop() -> void:
	closed.emit()
	queue_free()


func _refresh() -> void:
	_coins.text = "%d coins" % player.coins
	for child in _rows.get_children():
		child.queue_free()
	for ware in WARES:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", UIStyle.nine("lt", 3, 10))
		row.custom_minimum_size = Vector2(560, 0)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		row.add_child(line)

		var icon := TextureRect.new()
		icon.texture = load(ware["icon"] if ware["icon"].begins_with("res://") else UI + ware["icon"])
		if ware.has("upgrade"):
			icon.modulate = Color(1.0, 0.72, 0.5) # copper
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		line.add_child(icon)

		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_theme_constant_override("separation", 6)
		texts.add_child(_label(ware["name"], 16, DARK_TEXT))
		texts.add_child(_label(ware["text"], 8, SOFT_TEXT))
		line.add_child(texts)

		var button := Button.new()
		button.custom_minimum_size = Vector2(120, 0)
		var owned: bool = player.owned_tools.has(ware.get("tool", -1)) or player.upgrades.has(ware.get("upgrade", -1))
		if ware.has("unless") and Story.check(ware["unless"]):
			button.text = "Soon"
			button.disabled = true
		elif player.level() < ware.get("level", 1):
			button.text = "Farm Lv %d" % ware["level"]
			button.disabled = true
		elif ware.has("upgrade") and not player.owned_tools.has(ware["upgrade"]):
			button.text = "No tool" # nothing to upgrade yet
			button.disabled = true
		elif owned:
			button.text = "Owned"
			button.disabled = true
		else:
			button.text = "%dc" % ware["price"]
			button.disabled = not _can_pay(ware)
			button.pressed.connect(_buy.bind(ware))
		line.add_child(button)
		_rows.add_child(row)


func _can_pay(ware: Dictionary) -> bool:
	for item in ware.get("needs", {}):
		if Story.item_count(item) < ware["needs"][item]:
			return false
	return player.coins >= ware["price"]


func _buy(ware: Dictionary) -> void:
	if not _can_pay(ware):
		return
	for item in ware.get("needs", {}):
		Story.take_item(item, ware["needs"][item])
	player.coins -= ware["price"]
	Juice.sound("confirm")
	if ware.has("upgrade"):
		player.upgrades.append(ware["upgrade"])
		player.give_tool(ware["upgrade"]) # puts it in your hand
	elif ware.has("sprinkler"):
		player.sprinklers += 1
		player.give_tool(6) # Tool.SPRINKLER
	else:
		player.give_tool(ware["tool"])
	player.notify("Gus hands you the %s!" % ware["name"].to_lower())
	_refresh()


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
