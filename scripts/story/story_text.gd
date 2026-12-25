extends RefCounted
## SmallWorld story data: every character, line of dialogue and quest in one place.
## Writing the story = editing this file. (When we add Russian, this is the text to translate.)
##
## TALK: what each character says. Rules are checked top to bottom; the first one whose
##   condition is true is used ("if" can also be a list: all must be true). Conditions:
##     "flag:name"    the story flag is set       "!flag:name"  it's not set
##     "quest:id"     the quest is active          "ready:id"    active and you have what it needs
##     "done:id"      the quest was finished       (no "if")     always
##     "hearts:npc:2" at least 2 hearts with them
##     "day:7"        day 7 or later              "evening"     5 PM or later
##     "tool:pickaxe" you have that tool
##     "after:id:1"   at least 1 day since that flag was set / that quest was finished
## DIALOGUE: lines are [speaker, text] (speaker "" = no name tag, just what you see). "do" runs after the last line:
##     "flag:name"    set a story flag
##     "quest:id"     start a quest                "finish:id"   hand in a quest (takes items, gives reward)
##     "friend:npc:30"  30 friendship points (negative takes some away)
##     "tool:hoe"     give a tool (axe, hoe, seeds, water, sword, rod)
##     "seeds:carrot:6"  give seeds              "coins:50"    give coins
##     "clue:id"      add a clue to the journal (CLUES)
##     "chapter:1"    the big "chapter complete" banner (CHAPTERS)
##   "choices": [[answer, next dialogue], ...] lets you pick what to say after the last line
##   (next "" = end the conversation).
## FRIENDSHIP: chatting once a day and gifts (one a day) fill hearts with villagers; see GIFTS.
## QUESTS: "item" + "amount" is what to bring, "to" is who to bring it to.
##   Or "friends" (befriend "amount" villagers, 1 heart each), or "hearts_with": npc
##   (reach "amount" hearts with them), or just a "goal" to read (finished by a dialogue).
##
##   Or "growing": plant and water "amount" crops.
## OPENING: a new game sets the flag "farm_start": you wake on your farm and Hazel teaches you
##   to farm first, then sends you to the village. Rules with "flag:farm_start" are that opening;
##   the older rules under them (wake by the lake, Tom first) keep saves from before it working.
## PACING: the story is meant to take many days. Steps wait for the next day ("after:"),
## for crops to grow, for friendships to grow, and for evenings, so there's always time
## to farm in between. One story step a day is plenty.
## SMALL_TALK: what villagers say when there's nothing else to talk about, by time of day
##   (morning until 11, day until 5 PM, evening until 10 PM, then night). One line per chat.

## Everyone on the island.
##   home        which house is theirs (0 = yours, 1-2 on the terrace beside the town hall,
##               3-6 around the plaza, 7 the tavern, 8 the smithy; 9-12 are the town hall,
##               the shops and the ranch barn, see _make_village). Shown when you walk in.
##   Standing still:  place + offset (tiles from a location's center; "tavern" = in its hall)
##   Walking about:   routine = [[hour, stop], ...] with stops "home", "work", "tavern":
##       work   {"spot": lake_road / forest_road / market / plaza / meadow, "offset", "anim"
##              (a Characters/Human folder), "wander": tiles to stroll around in}
##       seat   where they sit in the tavern hall (seat_face: 1 = facing right, -1 = left;
##              sit_lift: how far up their seat is, a stool by default)
##       home_spot  where they stand at home
##   hair_color tints the hair
const NPCS := {
	# Isla runs the tavern on the upper street, from behind the bar. Charming, sharp,
	# and always angling for presents. Came on "the last ship", and nobody knows when.
	"isla": {"name": "Isla", "hair": "longhair", "home": 6, "place": "tavern", "offset": Vector2i(8, 3), "reach": 56.0},
	# Gus works at the anvil in the smithy yard; E opens his shop
	"gus": {"name": "Gus", "hair": "bowlhair", "home": 8, "place": "village", "offset": Vector2i(-26, -5),
		"animation": "HAMMERING", "frames": Vector2i(14, 22), "turn_to_player": false, "shop": "res://scripts/smithy_shop.gd"},
	# Old Tom fishes at the lake from dawn, and tells stories at the bar at night
	"tom": {"name": "Old Tom", "hair": "shorthair", "hair_color": Color(0.95, 0.95, 1.0), "home": 5,
		"routine": [[6.0, "work"], [19.0, "tavern"], [23.0, "home"]],
		"work": {"spot": "lake_road", "anim": "WAITING"}, "seat": Vector2i(11, 6)},
	# Pip, Tom's grandson, runs around the plaza all day
	"pip": {"name": "Pip", "hair": "spikeyhair", "hair_color": Color(1.0, 0.9, 0.55), "home": 5, "home_spot": Vector2i(-1, -1),
		"routine": [[6.0, "home"], [8.5, "work"], [20.0, "home"]],
		"work": {"spot": "plaza", "wander": 5}},
	# Hazel: grumpy old farmer, digs in the meadow
	"hazel": {"name": "Hazel", "hair": "mophair", "hair_color": Color(0.75, 0.75, 0.8), "home": 1,
		"routine": [[6.0, "home"], [7.0, "work"], [17.0, "tavern"], [21.0, "home"]],
		"work": {"spot": "meadow", "anim": "DIG"}, "seat": Vector2i(7, 6),
		# On the first morning she waits outside your door until she has taught you to farm
		"waits": {"while": ["flag:farm_start", "!flag:farm_taught"], "offset": Vector2i(-2, 2)}},
	# Bram the woodcutter, at the edge of the pines
	"bram": {"name": "Bram", "hair": "shorthair", "hair_color": Color(0.55, 0.35, 0.25), "home": 2,
		"routine": [[6.0, "home"], [8.0, "work"], [18.0, "tavern"], [23.5, "home"]],
		"work": {"spot": "forest_road", "anim": "AXE"}, "seat": Vector2i(9, 6), "seat_face": -1.0},
	# Lily: shy, helps out at the market
	"lily": {"name": "Lily", "hair": "curlyhair", "hair_color": Color(1.0, 0.7, 0.6), "home": 3,
		"routine": [[6.0, "home"], [9.0, "work"], [17.5, "tavern"], [21.5, "home"]],
		"work": {"spot": "market", "offset": Vector2i(5, -2)}, "seat": Vector2i(1, 10), "sit_lift": -2.0},
	# Rosa keeps the plaza's flowers, and knows everyone's business
	"rosa": {"name": "Rosa", "hair": "longhair", "hair_color": Color(0.45, 0.3, 0.3), "home": 4,
		"routine": [[6.0, "home"], [8.0, "work"], [18.0, "tavern"], [22.0, "home"]],
		"work": {"spot": "plaza", "offset": Vector2i(-5, 2), "anim": "WATERING"}, "seat": Vector2i(3, 12), "sit_lift": -6.0},
}

## A line about each person for the People tab of the inventory.
const ABOUT := {
	"isla": "Runs the tavern on the upper street. Charming, sharp, and very fond of presents.",
	"gus": "The blacksmith. Hammers away at his anvil all day. Sells tools.",
	"tom": "Fishes where the road meets the lake. Full of stories.",
	"pip": "Tom's grandson. Fastest runner on the island (he says).",
	"hazel": "Grumpy old farmer. Digs in the meadow from dawn.",
	"bram": "Woodcutter at the edge of the pines. Always cheerful.",
	"lily": "Shy. Helps out at the market and likes pretty things.",
	"rosa": "Waters the plaza's flowers and knows everyone's business.",
}

## Presents: what each villager loves, likes and can't stand (everything else is fine).
## Items: carrot, wheat, potato, cabbage, sunflower, pumpkin, fish, eel, egg, milk, wood,
## the foraged ones: mushroom, berry, orange, shell, and from the mine: stone, coal, copper, shard.
const GIFTS := {
	"isla": {"love": ["milk", "pumpkin"], "like": ["egg", "sunflower", "fish", "orange", "copper", "shard"], "dislike": ["wood", "wheat", "mushroom", "stone", "coal"]},
	"tom": {"love": ["fish", "eel"], "like": ["egg", "potato", "mushroom"], "dislike": ["sunflower"]},
	"pip": {"love": ["sunflower", "pumpkin", "berry"], "like": ["carrot", "egg", "orange", "shell", "stone", "shard"], "dislike": ["cabbage"]},
	"hazel": {"love": ["carrot", "milk"], "like": ["potato", "wheat", "mushroom"], "dislike": ["fish", "eel", "shell", "stone"]},
	"bram": {"love": ["egg", "mushroom"], "like": ["potato", "wheat", "milk", "berry", "coal"], "dislike": ["wood"]},
	"lily": {"love": ["sunflower", "shell"], "like": ["cabbage", "carrot", "berry", "shard"], "dislike": ["fish", "eel", "coal"]},
	"rosa": {"love": ["pumpkin", "milk"], "like": ["egg", "wheat", "orange", "shell", "shard"], "dislike": ["wood", "stone", "coal"]},
}

## What they say when you offer a present (before you pick one)
const GIFT_ASK := {
	"isla": "A present? For me? Oh, you shouldn't have. ...Well, go on, hand it over.",
	"tom": "A present for an old man? Let's see it.",
	"pip": "Ooh! Is it a present? Is it? IS IT?",
	"hazel": "Hmph. What is it?",
	"bram": "For me? You shouldn't have! ...What is it?",
	"lily": "F-for me? Oh... you didn't have to...",
	"rosa": "A gift! Oh, you're a dear. Let me see!",
}

## How they react, by taste ("%s" = the item with "a" / "an" / "some", e.g. "an egg").
## Missing ones use "default".
const GIFT_REPLIES := {
	"isla": {
		"love": "%s! Oh, you DO know the way to my heart. And to my wallet.",
		"like": "%s! Lovely. Not the BEST present, but lovely.",
		"neutral": "%s. I'll find a use for it. ...Probably sell it.",
		"dislike": "%s? Darling, I run a tavern, not a junk shop.",
	},
	"default": {
		"love": "Oh, %s! I love these. Thank you!",
		"like": "%s, how nice. Thank you.",
		"neutral": "%s? Thanks.",
		"dislike": "...%s. Well. Thank you, I suppose.",
	},
	"tom": {
		"love": "%s! Fresh as morning. You've made an old fisherman very happy.",
		"dislike": "%s? What would I do with this... smell it?",
	},
	"pip": {
		"love": "WOW! %s! This is the best day EVER!",
		"dislike": "Eww, %s! ...Grandpa says I have to say thank you. Thank you.",
	},
	"hazel": {
		"love": "...%s. A good one, too. Hmph. Thank you.",
		"like": "%s. Grown right, by the look of it.",
		"dislike": "%s?! Get that thing away from my garden.",
	},
	"bram": {
		"love": "%s! That's breakfast sorted. You're a good friend!",
		"dislike": "Ha! %s! I've got about a thousand of those.",
	},
	"lily": {
		"love": "%s... it's beautiful. I'll keep it by my window.",
		"dislike": "Oh... %s. It's, um... very... fishy.",
	},
	"rosa": {
		"love": "%s! Oh, wait until I tell everyone what you gave me!",
		"dislike": "%s, dear? How... rustic.",
	},
}

const SMALL_TALK := {
	"isla": {
		"morning": [
			"Morning, sunshine! The tavern opens at five. Bring coins. Or presents. Presents are nice.",
			"Did you know a pumpkin is worth more than a smile? I checked.",
			"Funny... I can't remember the last time a ship came by.",
		],
		"day": [
			"Friendship is lovely. Friendship with presents is lovelier.",
			"If you find anything shiny, it's mine. Finders keepers is a tavern rule.",
			"Didn't bring me anything today? I'll pretend I didn't notice. ...I noticed.",
		],
		"evening": [
			"What'll it be? Cider's on the house. The house being you. Five coins.",
			"Everyone here tips me in gossip. You could tip me in milk.",
			"Sit, stay a while! Lonely customers buy more cider. Science.",
		],
		"night": [
			"Closing time! Unless you brought a present. Then it's opening time.",
			"Off you go, darling. Dream of me. And of paying your tab.",
		],
	},
	"tom": {
		"morning": [
			"Up with the sun, like the fish. Well... like the fish used to be.",
			"Shh. You'll scare them. Fish have ears, you know. Somewhere.",
			"Forty years I've fished this lake. Never once seen the bottom.",
		],
		"day": [
			"Caught a fish with gold scales once. Threw it back. It winked at me.",
			"If you want to fish, you need patience. And a rod. Mostly a rod.",
		],
		"evening": [
			"Pull up a stool! Did I ever tell you about the fish that winked?",
			"Isla's cider is the only thing on this island older than me.",
		],
		"night": ["Off to bed with you. The lake will still be there tomorrow."],
	},
	"pip": {
		"morning": [
			"Grandpa Tom snores like a goat! A big goat!",
			"Wanna race? I'm the fastest on the whole island!",
		],
		"day": [
			"I found a shiny stone by the statue! ...No, you can't have it.",
			"Do you think the statue gets lonely at night?",
			"Tag! You're it! ...Hey, you have to chase me!",
		],
		"evening": ["I'm NOT tired. I'm just... resting my eyes."],
		"night": ["Grandpa says if I'm not in bed, the night crabs get me."],
	},
	"hazel": {
		"morning": [
			"Hmph. You're up. Good. Lazy farmers grow lazy carrots.",
			"Don't step on my rows.",
		],
		"day": [
			"This soil remembers everything. Treat it right.",
			"Water in the morning, not at noon. Does nobody teach you young ones anything?",
			"Hmph. Your field isn't... completely terrible.",
		],
		"evening": [
			"One cider. Just one. Don't tell Rosa.",
			"My knees always know when rain is coming. A day ahead. Never wrong, these knees.",
		],
		"night": ["Go home. Sleep. Farm. That's the whole secret."],
	},
	"bram": {
		"morning": [
			"Morning! Good day for chopping. Every day is a good day for chopping.",
			"The pines grow back faster here than anywhere I've been. Strange, that.",
		],
		"day": [
			"Mind the chips! They fly further than you'd think.",
			"If you need wood, chop it yourself. Builds character. And arms.",
		],
		"evening": [
			"Nothing beats a warm fire after a day in the woods.",
			"Gus says he'll make me a better axe. He's been saying it for six years.",
		],
		"night": ["Long day. Even the trees are asleep."],
	},
	"lily": {
		"morning": [
			"Oh! H-hello. I didn't see you there.",
			"The merchant lets me arrange the vegetables. I like making them pretty.",
		],
		"day": [
			"The carrots go next to the pumpkins. Orange likes orange.",
			"I... I like your hat. Wait, you don't have a hat. Never mind.",
		],
		"evening": [
			"I don't usually come here, but Rosa insists.",
			"Isla's fire is nice. It sounds like rain.",
		],
		"night": ["G-goodnight!"],
	},
	"rosa": {
		"morning": [
			"Good morning, dear! Have you heard? No? Well, you will.",
			"These flowers won't water themselves. Well, they might. This island is odd.",
		],
		"day": [
			"Hazel pretends to be grumpy, but she leaves carrots on my doorstep.",
			"Bram has chopped half the forest and it's still all there. Curious, isn't it?",
			"Lily is sweet on someone, mark my words.",
		],
		"evening": [
			"The tavern is where you hear things, dear. Sit, sit!",
			"Did you know Isla came here on the last ship? Nobody remembers which year.",
		],
		"night": ["Off to bed! I need my beauty sleep, and so do you."],
	},
}

## What they say first on a rainy day (small talk, once a day each).
const RAIN_TALK := {
	"isla": "Rain! Lovely. Wet people drink more cider. I should charge the clouds a commission.",
	"tom": "Best fishing there is, a day like this. The eels only come up when it rains. Slippery devils.",
	"pip": "PUDDLES! I've jumped in all of them! I'm going round again!",
	"hazel": "Told you. Knees. Put that watering can away, the sky's doing your job for you.",
	"bram": "Bit of rain never hurt anyone! ...I left my socks on the line, though.",
	"lily": "I like the rain. Everybody walks a little slower. And nobody minds if you don't talk.",
	"rosa": "Oh, the flowers are thrilled, dear. My hair is not. We won't discuss my hair.",
}
## The day before it rains.
const RAIN_TOMORROW := {
	"hazel": "Ow. Knees. ...It'll rain tomorrow. You can skip the watering can in the morning.",
}

const TALK := {
	# Heart events: something personal once you're friends (each happens once)
	"tom": [
		{"if": ["flag:farm_start", "!flag:met_tom"], "say": "tom_hello_farm"},
		{"if": "quest:wake", "say": "tom_hello"},
		{"if": "quest:the_mark", "say": "tom_mark"},
		{"if": "ready:tom_lake", "say": "tom_lake_done"},
		{"if": ["hearts:tom:2", "!flag:tom_h2"], "say": "tom_h2"},
	],
	"pip": [
		{"if": "quest:ask_pip", "say": "pip_secret"},
		{"if": ["ready:pip_berries", "evening"], "say": "pip_statue"},
		{"if": "ready:pip_berries", "say": "pip_not_yet"},
		{"if": ["hearts:pip:2", "!flag:pip_h2"], "say": "pip_h2"},
	],
	"hazel": [
		{"if": "quest:empty_house", "say": "hazel_keeper"},
		{"if": ["quest:hazel_promise", "after:empty_house:1"], "say": "hazel_box"},
		{"if": "quest:hazel_promise", "say": "hazel_not_yet"},
		{"if": "quest:meet_hazel", "say": "hazel_wake"},
		{"if": "ready:first_plot", "say": "hazel_planted"},
		{"if": "quest:first_plot", "say": "hazel_plot_waiting"},
		{"if": "quest:see_hazel", "say": "hazel_seeds"},
		{"if": "quest:hazel_sack", "say": "hazel_sack"},
		{"if": "ready:hazel_potatoes", "say": "hazel_sack_done"},
		{"if": ["hearts:hazel:2", "!flag:hazel_h2"], "say": "hazel_h2"},
	],
	"bram": [{"if": ["hearts:bram:2", "!flag:bram_h2"], "say": "bram_h2"}],
	"lily": [
		{"if": "quest:lily_map", "say": "lily_map"},
		{"if": "ready:lily_shells", "say": "lily_map_done"},
		{"if": ["hearts:lily:2", "!flag:lily_h2"], "say": "lily_h2"},
	],
	"rosa": [
		{"if": ["quest:rosa_names", "evening"], "say": "rosa_remembers"},
		{"if": "quest:rosa_names", "say": "rosa_tonight"},
		{"if": ["quest:neighbours", "evening", "!flag:rosa_ship"], "say": "rosa_ship"},
		{"if": ["hearts:rosa:2", "!flag:rosa_h2"], "say": "rosa_h2"},
	],
	# Chapter 1 runs through Isla: each step she gives you the next one
	"isla": [
		{"if": ["flag:farm_start", "!flag:farm_taught"], "say": "isla_not_yet"},
		{"if": ["flag:farm_start", "quest:find_isla"], "say": "isla_hello_farm"},
		{"if": ["flag:farm_start", "ready:firewood"], "say": "isla_firewood_done_farm"},
		{"if": "quest:find_isla", "say": "isla_hello"},
		{"if": "!flag:met_isla", "say": "isla_hello"},
		{"if": "ready:firewood", "say": "isla_firewood_done"},
		{"if": "quest:firewood", "say": "isla_firewood_waiting"},
		{"if": ["quest:patience", "after:firewood:1"], "say": "isla_roots"},
		{"if": "quest:patience", "say": "isla_too_soon"},
		{"if": "quest:see_hazel", "say": "isla_go_hazel"},
		{"if": "ready:first_harvest", "say": "isla_harvest_done"},
		{"if": "quest:first_harvest", "say": "isla_harvest_waiting"},
		{"if": "ready:neighbours", "say": "isla_neighbours_done"},
		{"if": ["hearts:isla:2", "!flag:isla_h2"], "say": "isla_h2"},
		{"if": ["ready:isla_trust", "evening"], "say": "isla_locket"},
		{"if": "ready:isla_trust", "say": "isla_tonight"},
		# Chapter 2 starts with Isla the day after the locket night
		{"if": ["flag:ch1_done", "!flag:ch2_start", "after:ch1_done:1"], "say": "isla_morning_after"},
		{"if": ["ready:isla_truth", "evening"], "say": "isla_truth"},
		{"if": "ready:isla_truth", "say": "isla_truth_tonight"},
		# Chapter 3 starts with Isla the day after Tom finds her locket
		{"if": ["flag:ch2_done", "!flag:ch3_start", "after:ch2_done:1"], "say": "isla_two_lockets"},
		{"if": ["quest:the_signal", "evening"], "say": "isla_signal"},
		{"if": "quest:the_signal", "say": "isla_signal_tonight"},
	],
	# Gus opens his shop when he has nothing to say
	"gus": [
		{"if": ["quest:ask_gus", "tool:pickaxe"], "say": "gus_has_pickaxe"},
		{"if": "quest:ask_gus", "say": "gus_pickaxe"},
		{"if": "ready:gus_handle", "say": "gus_handle_done"},
		{"if": "ready:gus_copper", "say": "gus_lantern"},
		{"if": "ready:gus_shards", "say": "gus_lens"},
	],
	# Things to look at in the old mine (see mine.gd)
	"mine_door": [
		{"if": "quest:the_door", "say": "door_opens"},
		{"say": "door_shut"},
	],
	"mine_wall": [
		{"if": "quest:read_wall", "say": "wall_names"},
		{"say": "wall_again"},
	],
}

const DIALOGUE := {
	# --- Intro and chapter 1: "A New Home" ---
	"intro": {"lines": [], "do": ["clue:locket", "quest:meet_hazel"]},
	"hazel_wake": {
		"lines": [
			["Hazel", "Hmph. You're awake. Found you face down in my meadow at dawn, holding that locket like it owed you money."],
			["Hazel", "I'm Hazel. Dragged you here myself. This old farmhouse has stood empty for years, so it may as well be yours."],
			["Hazel", "But nobody lies about on my watch. Here: my old hoe, my old watering can, and some seeds."],
			["Hazel", "Found a whole sack of them on my doorstep, years ago. Never learned who left it. They grow like nothing else on this island."],
			["Hazel", "Dig three tiles with the hoe. Put a seed in each. Water them. Go on, I'll watch."],
		],
		"do": ["finish:meet_hazel", "tool:hoe", "tool:water", "tool:seeds", "seeds:carrot:6", "clue:seeds", "quest:first_plot"],
	},
	"hazel_plot_waiting": {
		"lines": [["Hazel", "Hoe first (2), then a seed in the soil (3), then water (4). Three of them. I haven't got all day. ...I have, actually."]],
	},
	"hazel_planted": {
		"lines": [
			["Hazel", "Hmph. Crooked rows. But they're in the ground."],
			["Hazel", "Carrots are quick. A couple of minutes and they're ready. One good watering is all a crop needs. Dry soil grows nothing."],
			["Hazel", "No use standing here watching them. Follow the road east to the village and find Isla at the tavern. She runs the place, and she'll have work for you."],
			["Hazel", "And if you pass the lake, old Tom usually has a spare fishing rod. I'll be in my meadow. Don't drown the carrots."],
		],
		"do": ["finish:first_plot", "flag:farm_taught", "quest:find_isla"],
	},
	"tom_hello_farm": {
		"lines": [
			["Old Tom", "Well I'll be... a new face. You're the one Hazel found in the clover!"],
			["Old Tom", "Haven't seen a new face since... huh. Since I can't remember."],
			["Old Tom", "That's a pretty locket you're holding. Never seen that mark before. Or have I...?"],
			["Old Tom", "Here, take my spare rod. Something to do while your carrots grow."],
		],
		"do": ["flag:met_tom", "tool:rod"],
	},
	"isla_not_yet": {"lines": [["Isla", "Oh! You must be Hazel's foundling. Shouldn't you be back at that farm? She hates waiting. Come see me after, darling."]]},
	"isla_hello_farm": {
		"lines": [
			["Isla", "Oh! The new face. And new faces come with new pockets..."],
			["Isla", "I'm Isla. I run the tavern. And, between you and me, most of Willowbrook."],
			["Isla", "So Hazel's put you in the old farmhouse? Nobody's lived there for years. Keep it. Rent-free... for now."],
			["Isla", "While your little carrots grow, bring me some firewood. Six logs, from the pines up north. There's coin in it for you."],
		],
		"do": ["finish:find_isla", "flag:met_isla", "quest:firewood"],
	},
	"isla_firewood_done_farm": {
		"lines": [
			["Isla", "My hero! Well... my firewood hero. That'll keep the fire going for days."],
			["Isla", "Here's your pay. Don't spend it all in one tavern. ...Actually, do. Mine."],
			["Isla", "Now, those carrots of yours. Bring me three when they're ripe and I'll buy them. At a fair price. Fair for me."],
		],
		"do": ["finish:firewood", "quest:first_harvest"],
	},
	"tom_hello": {
		"lines": [
			["Old Tom", "Easy now, easy. You were lying in the reeds like a lost boot."],
			["Old Tom", "Well I'll be... a new face. Haven't seen one of those since... huh. Since I can't remember."],
			["Old Tom", "That's a pretty locket you're holding. Never seen that mark before. Or have I...?"],
			["Old Tom", "Here, take my spare rod. A body needs to eat."],
			["Old Tom", "Now go see Isla at the tavern, up on the upper street. She'll sort you out. For a price."],
		],
		"do": ["finish:wake", "flag:met_tom", "tool:rod", "quest:find_isla"],
	},
	"isla_hello": {
		"lines": [
			["Isla", "Oh! A new face. And new faces come with new pockets..."],
			["Isla", "I'm Isla. I run the tavern. And, between you and me, most of Willowbrook."],
			["Isla", "Washed up by the lake, hm? Well, you can't sleep in my tavern for free, darling."],
			["Isla", "There's an empty farmhouse west of the village. Nobody's lived there for years. It's yours. Rent-free... for now."],
			["Isla", "Start by bringing me some firewood. Six logs, from the pines up north. There's coin in it for you."],
		],
		"do": ["finish:find_isla", "flag:met_isla", "quest:firewood"],
	},
	"isla_firewood_waiting": {
		"lines": [
			["Isla", "No firewood yet? A girl could freeze, darling. Six logs, from the pines!"],
		],
	},
	"isla_firewood_done": {
		"lines": [
			["Isla", "My hero! Well... my firewood hero. That'll keep the fire going for days."],
			["Isla", "Here's your pay. Don't spend it all in one tavern. ...Actually, do. Mine."],
			["Isla", "Come back tomorrow. I might have more work for you. I usually do."],
		],
		"do": ["finish:firewood", "quest:patience"],
	},
	"isla_too_soon": {"lines": [["Isla", "Tomorrow, darling. Patience is a virtue. So is paying rent."]]},
	"isla_roots": {
		"lines": [
			["Isla", "There you are! Now. A farmhouse without a farm is just a house."],
			["Isla", "Go see Hazel. She digs in the meadow past your farm every day. Knows dirt better than anyone."],
			["Isla", "Grow me something nice and I'll buy it. At a fair price. Fair for me."],
		],
		"do": ["finish:patience", "quest:see_hazel"],
	},
	"isla_go_hazel": {"lines": [["Isla", "Hazel's in the meadow, darling. Follow the road past your farm."]]},
	"hazel_seeds": {
		"lines": [
			["Hazel", "Hmph. Isla sent you, didn't she. Everyone wants something."],
			["Hazel", "Fine. Take my old hoe and watering can. I've got better ones."],
			["Hazel", "And these seeds. Found a whole sack of them on my doorstep, years ago."],
			["Hazel", "Never figured out who left it. They grow like nothing else on this island."],
			["Hazel", "Dig, plant, water once. A couple of minutes and you'll have carrots. Don't drown them."],
		],
		"do": ["finish:see_hazel", "tool:hoe", "tool:water", "tool:seeds", "seeds:carrot:6", "clue:seeds", "quest:first_harvest"],
	},
	"isla_harvest_waiting": {
		"lines": [["Isla", "Carrots, darling. Three of them. I'm not getting any younger. ...Or older, come to think of it."]],
	},
	"isla_harvest_done": {
		"lines": [
			["Isla", "Ooh, look at these! Crunchy. Orange. Profitable."],
			["Isla", "Here's your pay. Don't look at me like that, it's a VERY fair price."],
			["Isla", "A word of advice: people here are friendly, but they don't open up to strangers."],
			["Isla", "Chat with them every day. Bring little presents. You'll see."],
		],
		"do": ["finish:first_harvest", "quest:neighbours"],
	},
	"isla_neighbours_done": {
		"lines": [
			["Isla", "Look at you, the most popular face in Willowbrook! Well. Second most."],
			["Isla", "Everyone's talking about you. Rosa especially. Rosa always especially."],
			["Isla", "...You know, you could come by the tavern more often. For the cider. Obviously."],
		],
		"do": ["finish:neighbours", "quest:isla_trust"],
	},
	"isla_tonight": {"lines": [["Isla", "Come by the tavern tonight, darling. I'll save you a seat."]]},
	"isla_locket": {
		"lines": [
			["Isla", "There you are. Sit, sit. First cider's on the house. The second one is five coins."],
			["Isla", "...Wait. What's that around your neck?"],
			["Isla", "That mark. Where did you get that?"],
		],
		"choices": [["I woke up holding it.", "isla_locket_a"], ["Why? Do you know it?", "isla_locket_b"]],
		"do": ["finish:isla_trust"],
	},
	"isla_locket_a": {
		"lines": [
			["Isla", "You woke up... holding it."],
			["Isla", "...Never mind. It's nothing. It's late. And that cider is ten coins, by the way."],
		],
		"do": ["clue:isla_locket", "flag:ch1_done", "chapter:1"],
	},
	"isla_locket_b": {
		"lines": [
			["Isla", "Me? No! No. Of course not. Never seen it before in my life."],
			["Isla", "...Drink your cider. It's ten coins now. Inflation."],
		],
		"do": ["clue:isla_locket", "flag:ch1_done", "chapter:1"],
	},
	"rosa_ship": {
		"lines": [
			["Rosa", "Psst, dear. Come here. You've been spending time with Isla, haven't you?"],
			["Rosa", "Did you know she came here on the last ship? Nobody remembers which year. Not even her."],
			["Rosa", "And nobody remembers that ship ever leaving, either. Isn't that funny?"],
		],
		"do": ["flag:rosa_ship", "clue:last_ship", "friend:rosa:10"],
	},
	# --- Chapter 2: "The Mark" ---
	# Isla won't talk, so you follow the mark around the village: Tom -> Pip (the statue)
	# -> Lily (her map) -> Hazel (the seed sack) -> Isla tells the truth -> Tom fishes up
	# Isla's old locket from the lake.
	"isla_morning_after": {
		"lines": [
			["Isla", "Oh. It's you. About last night, darling... I'd had a little too much of my own cider."],
			["Isla", "Whatever I said, forget it. That mark means nothing to me. Nothing at all."],
			["Isla", "...If you're so curious, go bother Old Tom. He's been here longer than the fish."],
		],
		"do": ["flag:ch2_start", "quest:the_mark"],
	},
	"tom_mark": {
		"lines": [
			["Old Tom", "Let's have another look at that locket of yours. Hold it up to the light..."],
			["Old Tom", "Aye. I know that mark. I've walked past it every day for forty years and never thought twice."],
			["Old Tom", "It's carved in stone somewhere in the village. Old stone. Older than me, which is saying something."],
			["Old Tom", "My grandson Pip climbs over every stone on this island. Ask him. Just don't tell him I said he climbs things."],
		],
		"do": ["finish:the_mark", "quest:ask_pip"],
	},
	"pip_secret": {
		"lines": [
			["Pip", "A mark? Like a swirly eye with lines coming out? I KNOW where that is!"],
			["Pip", "But it's a SECRET secret. Secrets cost berries. Six of them. The red ones off the bushes."],
			["Pip", "Bring me the berries and come back when it's getting dark. The mark only does the thing in the dark!"],
		],
		"do": ["finish:ask_pip", "quest:pip_berries"],
	},
	"pip_not_yet": {
		"lines": [["Pip", "You got the berries! But it has to be getting DARK. Come back this evening, before Grandpa calls me in!"]],
	},
	"pip_statue": {
		"lines": [
			["Pip", "Berries! Okay okay okay. Come here. Look at the bottom of the statue, round the back."],
			["Pip", "See? Under all the moss. The swirly eye. Now hold your locket next to it..."],
			["Pip", "IT'S GLOWING! They're both glowing! I TOLD you it does a thing!"],
			["Pip", "...Lily draws maps of everything. I bet she's seen more of these. Don't tell Grandpa I was out this late!"],
		],
		"do": ["finish:pip_berries", "clue:statue_mark", "friend:pip:20", "quest:lily_map"],
	},
	"lily_map": {
		"lines": [
			["Lily", "Oh! H-hello. Pip told you about my map? He tells everyone everything."],
			["Lily", "I'll show you. But the shore part isn't finished. I mark the beaches with shells, so I remember where they are."],
			["Lily", "Could you... bring me four seashells? From the beach? Only if it's no trouble."],
		],
		"do": ["finish:lily_map", "quest:lily_shells"],
	},
	"lily_map_done": {
		"lines": [
			["Lily", "Four shells! They're perfect. Here, look. This is the whole island."],
			["Lily", "Every road ends in fog. I walked to the end of each one. You turn around without meaning to, and you're walking home."],
			["Lily", "And these little marks... I didn't even notice I'd drawn them. The statue. The middle of the lake. And here: Hazel's house."],
			["Lily", "It's the same mark as your locket, isn't it? ...I'm a little scared. But I'm glad it's you who asked."],
		],
		"do": ["finish:lily_shells", "clue:lily_map", "friend:lily:20", "quest:hazel_sack"],
	},
	"hazel_sack": {
		"lines": [
			["Hazel", "Hmph. A mark on my house? Lily's been drawing on my house?"],
			["Hazel", "...The seed sack. The one somebody left on my doorstep. There was something stitched on it. I kept the scrap."],
			["Hazel", "I don't show it to just anyone. Show me you're a real farmer and not a carrot tourist."],
			["Hazel", "Here, potato seeds. Grow me five good ones. Then we'll talk."],
		],
		"do": ["finish:hazel_sack", "seeds:potato:6", "quest:hazel_potatoes"],
	},
	"hazel_sack_done": {
		"lines": [
			["Hazel", "Five potatoes. Firm. Not a soft one among them. ...Hmph. Fine."],
			["Hazel", "Here. The scrap from the sack. See the stitching? Same mark as your locket."],
			["Hazel", "Funny thing. The night the sack turned up, the tavern had just opened. Isla had just arrived."],
			["Hazel", "I'm not saying anything. I'm just saying. That girl knows more than she lets on, and she likes you. Ask her."],
		],
		"do": ["finish:hazel_potatoes", "clue:seed_sack", "friend:hazel:20", "quest:isla_truth"],
	},
	"isla_truth_tonight": {"lines": [["Isla", "You've got that look again, darling. Not now. Come by tonight, when it's quiet."]]},
	"isla_truth": {
		"lines": [
			["Isla", "Sit. No cider tonight. ...You've been asking everyone about that mark. The statue, Lily's map, Hazel's sack."],
			["Isla", "Fine. You win. I had a locket too. Same mark. I followed a light through the fog, just like you did."],
			["Isla", "I brought a sack of seeds with me. Left it on the first doorstep I found. I thought the island would let me go if I gave it something."],
			["Isla", "It didn't. So one night I threw my locket into the middle of the lake. It kept... calling. I thought that would stop it."],
		],
		"choices": [["Why did you lie to me?", "isla_truth_a"], ["Do you want to leave?", "isla_truth_b"]],
		"do": ["finish:isla_truth"],
	},
	"isla_truth_a": {
		"lines": [
			["Isla", "Because you looked at me like I was the only one who might know the way out. And I don't."],
			["Isla", "...Old Tom fishes the middle of the lake. If anything could find a locket down there, it's that stubborn old man."],
		],
		"do": ["clue:isla_past", "friend:isla:20", "quest:tom_lake"],
	},
	"isla_truth_b": {
		"lines": [
			["Isla", "Leave? I used to want it more than anything. Now I'm not sure I remember what's out there."],
			["Isla", "But you... you still do. Go ask Tom. He fishes the middle of the lake. If my locket's anywhere, it's down there."],
		],
		"do": ["clue:isla_past", "friend:isla:35", "quest:tom_lake"],
	},
	"tom_lake_done": {
		"lines": [
			["Old Tom", "There you are! Hand me those fish. Best bait for the big ones down deep is their little cousins."],
			["Old Tom", "Now watch. Cast long, right out to the middle, where I've never once seen the bottom..."],
			["Old Tom", "Got something! Heaviest catch of my life, and it's no bigger than a coin. Well I'll be..."],
			["Old Tom", "A locket. Same mark as yours. Look, put them side by side. The marks fit together, like two halves of a key."],
			["Old Tom", "...And look out there. Past the fog. Is that a light?"],
		],
		"do": ["finish:tom_lake", "clue:two_lockets", "friend:tom:20", "flag:ch2_done", "chapter:2"],
	},
	# --- Chapter 3: "The Keeper" ---
	# The two lockets are a key: Isla -> Gus (a pickaxe, then a lantern) -> the stone door in
	# the old mine -> the wall of names -> Rosa remembers the Keeper -> Hazel remembers whose
	# house you live in -> Gus makes a lens from shards -> you and Isla answer the light.
	"isla_two_lockets": {
		"lines": [
			["Isla", "Tom gave me my locket back. I put it in a drawer. Then in a box, in the drawer. It hummed all night, darling. ALL night."],
			["Isla", "Hold yours up a moment. ...See? They pull. Both of them, the same way. North, past the pines."],
			["Isla", "There's an old mine up there, in the cliff where the road ends. Nobody's worked it in years. Nobody remembers why."],
			["Isla", "Here. Take mine. If I keep it, I'll only throw it in the lake again. And see Gus before you go. You can't dig with your charm."],
		],
		"do": ["flag:ch3_start", "quest:ask_gus"],
	},
	"gus_pickaxe": {
		"lines": [
			["Gus", "The old mine? Huh. Been working on a pickaxe for that place. Six years now."],
			["Gus", "Head's been done for ages. Good steel. It's the handle. Every one I make, I put it down somewhere and forget I made it."],
			["Gus", "Bring me eight wood and stand right there while I do it. Don't let me wander off."],
		],
		"do": ["finish:ask_gus", "quest:gus_handle"],
	},
	"gus_has_pickaxe": {
		"lines": [
			["Gus", "The old mine? You've got my pickaxe already. Took me six years to finish, that one. Kept forgetting I'd started."],
			["Gus", "It gets dark down there. Properly dark. Bring me six copper and I'll make you a lantern worth carrying."],
			["Gus", "Look for the rocks with orange in them."],
		],
		"do": ["finish:ask_gus", "quest:gus_copper"],
	},
	"gus_handle_done": {
		"lines": [
			["Gus", "Good wood. Straight. Hold this end. ...There. Done. Ha! Six years, and it took a minute."],
			["Gus", "She's yours. The way in is at the end of the north road, in the cliff by the pines."],
			["Gus", "It gets dark down there. Properly dark. Bring me six copper and I'll make you a lantern worth carrying. Look for the rocks with orange in them."],
		],
		"do": ["finish:gus_handle", "tool:pickaxe", "quest:gus_copper"],
	},
	"gus_lantern": {
		"lines": [
			["Gus", "Six copper. That'll do it. Mind your eyes."],
			["Gus", "There. One lantern. You'll see twice as far with that."],
			["Gus", "Listen. At the back of the mine there's a door. Stone. No handle, no hinges. I hit it with a hammer once and the HAMMER broke."],
			["Gus", "It's got a mark on it. Like a swirly eye. ...Why are you looking at me like that?"],
		],
		"do": ["finish:gus_copper", "flag:lantern", "quest:the_door"],
	},
	"door_shut": {
		"lines": [
			["", "A stone door, with no handle and no hinges. The mark from your locket is carved into it, and it's glowing."],
			["", "You push. It doesn't move at all."],
		],
	},
	"door_opens": {
		"lines": [
			["", "The mark on the door is split down the middle. Two halves, each as big as a locket."],
			["", "You hold up yours, and then Isla's. They jump out of your hands and click into the stone."],
			["", "Somewhere deep in the hill, something very old lets out its breath."],
			["", "The lockets drop back into your palm, warm. The door is gone, as if it had only been waiting to be asked."],
		],
		"do": ["finish:the_door", "flag:door_open", "clue:mine_door", "quest:read_wall"],
	},
	"wall_names": {
		"lines": [
			["", "Names, cut into the rock. Row after row of them, and the mark above them all."],
			["", "You know these names. Tom. Hazel. Bram. Rosa. Gus. Lily. Somebody carved everyone in Willowbrook, in the order they came."],
			["", "Isla's is second to last."],
			["", "The last one is yours. There's moss in the letters. It has been here for years."],
			["", "And at the bottom, very small: \"All safe. All here. I'll keep the lamp lit. - The Keeper\""],
		],
		"do": ["finish:read_wall", "clue:names", "quest:rosa_names"],
	},
	"wall_again": {
		"lines": [["", "The names of everyone in Willowbrook, in the order they came. The last one is still yours."]],
	},
	"rosa_tonight": {
		"lines": [["Rosa", "A wall with ALL our names on it? Not here, dear, people are listening! Usually me. Come to the tavern this evening."]],
	},
	"rosa_remembers": {
		"lines": [
			["Rosa", "Say it again, dear. Slowly. \"I'll keep the lamp lit.\""],
			["Rosa", "...Oh. Oh, I know that. Somebody used to say that to me. Every evening, walking past my flowers with an oil can."],
			["Rosa", "The Keeper. We called them the Keeper. They lit the big lamp, out past the point, so the boats could find us."],
			["Rosa", "I know everything about everyone, dear. How could I forget a whole person?"],
		],
		"choices": [["We'll remember them together.", "rosa_remembers_a"], ["Where did the Keeper live?", "rosa_remembers_b"]],
		"do": ["finish:rosa_names", "clue:the_keeper"],
	},
	"rosa_remembers_a": {
		"lines": [
			["Rosa", "You're a dear. You really are. I'm going to write it on my hand, so I can't lose it again."],
			["Rosa", "Ask Hazel. She was always at the Keeper's door with a basket of something. She'll say she wasn't. She was."],
		],
		"do": ["friend:rosa:30", "quest:empty_house"],
	},
	"rosa_remembers_b": {
		"lines": [
			["Rosa", "Where did they... I can see the door. I can see Hazel standing at it, with a basket of carrots. But I can't see WHERE."],
			["Rosa", "Ask Hazel. She'll grumble. Let her grumble, and then ask again."],
		],
		"do": ["friend:rosa:15", "quest:empty_house"],
	},
	"hazel_keeper": {
		"lines": [
			["Hazel", "The Keeper? Never heard of any... Hmph. Hm."],
			["Hazel", "Carrots. I took them carrots, every week. They never once ate them. Said they were saving them for somebody."],
			["Hazel", "...That's why I kept the roof mended. Swept the step. An empty house, all those years, and I never asked myself why I bothered."],
			["Hazel", "It's your house, youngster. The Keeper's house is YOUR house."],
			["Hazel", "I promised them something. It's right on the edge of my tongue. Come back tomorrow. Things come to me when I'm digging."],
		],
		"do": ["finish:empty_house", "clue:keepers_house", "friend:hazel:20", "quest:hazel_promise"],
	},
	"hazel_not_yet": {"lines": [["Hazel", "Tomorrow, I said. You can't pull a carrot up faster by shouting at it."]]},
	"hazel_box": {
		"lines": [
			["Hazel", "Got it. Four in the morning, sat straight up in bed. I'd buried it under my own cabbages."],
			["Hazel", "Here. A lamp frame. Brass. The Keeper gave it to me and said: \"Somebody will wash up one day with my locket. Give them this.\""],
			["Hazel", "And then they walked off into the fog to light the big lamp. And I went home and forgot."],
			["Hazel", "The glass is gone. Take it to Gus. If he can't fix it, hit him with it."],
		],
		"do": ["finish:hazel_promise", "clue:lamp_frame", "quest:gus_shards"],
	},
	"gus_lens": {
		"lines": [
			["Gus", "Eight shards. Look at them go. They're brighter than when you came in the door."],
			["Gus", "Glass won't do for this frame, see. It wants something that already has the light in it. Hold still..."],
			["Gus", "There. Never made anything like that before. ...Or I have. My hands knew how."],
			["Gus", "Point it at the fog after dark. And don't go on your own. Take Isla. She pretends she isn't worried."],
		],
		"do": ["finish:gus_shards", "quest:the_signal"],
	},
	"isla_signal_tonight": {"lines": [["Isla", "Is that a lamp? With MY locket's mark on it? ...Tonight, darling. When it's dark. I'll close early. I never close early."]]},
	"isla_signal": {
		"lines": [
			["Isla", "Right. Bar's closed. Everybody out. ...You, not you. You bring the lamp."],
			["", "You walk down to the water together. The fog is thick and very quiet. Isla isn't making any jokes."],
			["Isla", "If somebody's out there, they lit that light for me once. And I threw it in a lake."],
		],
		"choices": [["We'll light it together.", "isla_signal_a"], ["They'll be glad you're here.", "isla_signal_b"]],
		"do": ["finish:the_signal"],
	},
	"isla_signal_a": {
		"lines": [
			["Isla", "Together. ...Fine. But if this summons a sea monster, I'm billing you."],
			["", "Two hands on the lamp. The shards wake up, one after another, and a long blue beam goes out into the fog."],
			["", "Nothing. Then, far away, a light. It goes dark. It comes back. Dark. Light. Dark. Light."],
			["Isla", "That's not a lamp burning, darling. That's somebody ANSWERING."],
		],
		"do": ["clue:the_answer", "friend:isla:40", "flag:signal_together", "flag:ch3_done", "chapter:3"],
	},
	"isla_signal_b": {
		"lines": [
			["Isla", "You don't know that. ...But it's a nice thing to say. I'll knock one coin off your tab."],
			["", "You lift the lamp. The shards wake up, one after another, and a long blue beam goes out into the fog."],
			["", "Nothing. Then, far away, a light. It goes dark. It comes back. Dark. Light. Dark. Light."],
			["Isla", "That's not a lamp burning, darling. That's somebody ANSWERING."],
		],
		"do": ["clue:the_answer", "friend:isla:30", "flag:ch3_done", "chapter:3"],
	},
	# --- Heart events (2 hearts) ---
	"tom_h2": {
		"lines": [
			["Old Tom", "You know, you remind me of someone. Came here on a boat, just like you."],
			["Old Tom", "Funny thing is... I can't remember the boat ever leaving."],
		],
		"choices": [["Maybe it never left?", "tom_h2_a"], ["Do you want to leave?", "tom_h2_b"]],
		"do": ["flag:tom_h2"],
	},
	"tom_h2_a": {"lines": [["Old Tom", "Ha! Maybe it's at the bottom of the lake, with my patience."]], "do": ["friend:tom:20"]},
	"tom_h2_b": {
		"lines": [["Old Tom", "Leave? ...I've never once thought about it. Isn't that strange? Never once."]],
		"do": ["friend:tom:30", "flag:tom_never_left"],
	},
	"pip_h2": {
		"lines": [
			["Pip", "Wanna know a secret? The statue MOVES at night."],
			["Pip", "I put a pebble by its foot, and in the morning it was on the other side!"],
		],
		"choices": [["I believe you!", "pip_h2_a"], ["Someone moved the pebble.", "pip_h2_b"]],
		"do": ["flag:pip_h2"],
	},
	"pip_h2_a": {"lines": [["Pip", "Really?! You're the best! Don't tell Grandpa, he'll say I'm silly."]], "do": ["friend:pip:30"]},
	"pip_h2_b": {"lines": [["Pip", "Nuh-uh! ...Maybe. But what if nobody did?"]], "do": ["friend:pip:5"]},
	"hazel_h2": {
		"lines": [
			["Hazel", "Hmph. You keep at it. Most don't."],
			["Hazel", "My husband planted the first carrots on this island. Or... I think he did."],
			["Hazel", "Funny. I can't picture his face anymore."],
		],
		"choices": [["That must be hard.", "hazel_h2_a"], ["Maybe write it all down?", "hazel_h2_b"]],
		"do": ["flag:hazel_h2"],
	},
	"hazel_h2_a": {"lines": [["Hazel", "It is. ...Thank you for saying so. Now go water something."]], "do": ["friend:hazel:30"]},
	"hazel_h2_b": {
		"lines": [["Hazel", "Write it down... Not a bad idea, youngster. Not bad at all."]],
		"do": ["friend:hazel:20", "flag:hazel_journal"],
	},
	"bram_h2": {
		"lines": [
			["Bram", "Can I tell you something odd? I cut a notch in every stump I leave."],
			["Bram", "Next morning, the trees are back. Notch and all."],
		],
		"choices": [["That's amazing!", "bram_h2_a"], ["That's... creepy.", "bram_h2_b"]],
		"do": ["flag:bram_h2"],
	},
	"bram_h2_a": {"lines": [["Bram", "Magic or curse, it keeps me in work! Ha!"]], "do": ["friend:bram:20"]},
	"bram_h2_b": {"lines": [["Bram", "Aye. I try not to think about it. Chopping helps."]], "do": ["friend:bram:25"]},
	"lily_h2": {
		"lines": [
			["Lily", "I... I drew a map of the island. But I don't know what's past the edge."],
			["Lily", "Do you?"],
		],
		"choices": [["Let's find out together.", "lily_h2_a"], ["Nothing, probably.", "lily_h2_b"]],
		"do": ["flag:lily_h2"],
	},
	"lily_h2_a": {"lines": [["Lily", "T-together? ...I'd like that. Very much."]], "do": ["friend:lily:40", "flag:lily_together"]},
	"lily_h2_b": {"lines": [["Lily", "Oh. Yes. Probably nothing..."]], "do": ["friend:lily:5"]},
	"rosa_h2": {
		"lines": [
			["Rosa", "Between you and me, dear: nobody here remembers their birthday."],
			["Rosa", "I asked everyone. Not one!"],
		],
		"choices": [["When's yours?", "rosa_h2_a"], ["That's just gossip.", "rosa_h2_b"]],
		"do": ["flag:rosa_h2"],
	},
	"rosa_h2_a": {"lines": [["Rosa", "Mine? It's... oh. Oh my."]], "do": ["friend:rosa:30", "flag:rosa_birthday"]},
	"rosa_h2_b": {"lines": [["Rosa", "Gossip is just the truth wearing a nice hat, dear."]], "do": ["friend:rosa:15"]},
	"isla_h2": {
		"lines": [
			["Isla", "You keep coming back here, you know."],
			["Isla", "Is it the cider... or is it me?"],
		],
		"choices": [["It's definitely you.", "isla_h2_a"], ["It's the cider.", "isla_h2_b"]],
		"do": ["flag:isla_h2"],
	},
	"isla_h2_a": {
		"lines": [["Isla", "Ha! Smooth. That'll be five coins. ...I'm joking. Mostly."]],
		"do": ["friend:isla:30", "flag:isla_flirt"],
	},
	"isla_h2_b": {"lines": [["Isla", "Honest! I like that. Still five coins, though."]], "do": ["friend:isla:15"]},
}

const QUESTS := {
	# Chapter 1: "A New Home"
	"meet_hazel": {"title": "A New Morning", "goal": "Talk to the woman outside your house"},
	"first_plot": {
		"title": "Green Thumbs",
		"goal": "Dig (2), plant (3) and water (4) carrots",
		"growing": true,
		"amount": 3,
	},
	"wake": {"title": "Washed Ashore", "goal": "Talk to the old fisherman by the lake"},
	"find_isla": {"title": "A Roof Overhead", "goal": "Find Isla at the tavern on the upper street"},
	"firewood": {
		"title": "Firewood",
		"goal": "Bring Isla 6 wood",
		"item": "wood",
		"amount": 6,
		"to": "isla",
		"reward": {"coins": 40},
	},
	"patience": {"title": "Patience", "goal": "Visit Isla again tomorrow"},
	"see_hazel": {"title": "Roots", "goal": "Ask Hazel about farming (follow the arrow)"},
	"first_harvest": {
		"title": "First Harvest",
		"goal": "Grow 3 carrots for Isla",
		"item": "carrot",
		"amount": 3,
		"to": "isla",
		"reward": {"coins": 60},
	},
	"neighbours": {
		"title": "New Neighbours",
		"goal": "Make friends with 4 villagers",
		"friends": true,
		"not": "isla",
		"amount": 4,
	},
	"isla_trust": {
		"title": "The Tavern Keeper",
		"goal": "Hearts with Isla",
		"hearts_with": "isla",
		"amount": 3,
	},
	# Chapter 2: "The Mark"
	"the_mark": {"title": "The Mark", "goal": "Ask Old Tom about the mark on your locket"},
	"ask_pip": {"title": "Stone and Moss", "goal": "Ask Pip where the mark is carved"},
	"pip_berries": {
		"title": "A Secret Secret",
		"goal": "Bring Pip 6 berries, then see him in the evening",
		"item": "berry",
		"amount": 6,
		"to": "pip",
	},
	"lily_map": {"title": "Lily's Map", "goal": "Ask Lily about her map"},
	"lily_shells": {
		"title": "The Shore",
		"goal": "Bring Lily 4 seashells",
		"item": "shell",
		"amount": 4,
		"to": "lily",
		"reward": {"coins": 30},
	},
	"hazel_sack": {"title": "The Seed Sack", "goal": "Ask Hazel about the mark on her house"},
	"hazel_potatoes": {
		"title": "Not a Carrot Tourist",
		"goal": "Grow Hazel 5 potatoes",
		"item": "potato",
		"amount": 5,
		"to": "hazel",
		"reward": {"coins": 50},
	},
	"isla_truth": {
		"title": "The Last Ship",
		"goal": "Hearts with Isla, then visit her in the evening",
		"hearts_with": "isla",
		"amount": 5,
	},
	"tom_lake": {
		"title": "The Bottom of the Lake",
		"goal": "Bring Old Tom 5 fish",
		"item": "fish",
		"amount": 5,
		"to": "tom",
		"reward": {"coins": 80},
	},
	# Chapter 3: "The Keeper" ("place": "mine" = the arrow leads you to the mine until you have enough)
	"ask_gus": {"title": "Under the Hill", "goal": "Ask Gus about the old mine"},
	"gus_handle": {
		"title": "Six Years in the Making",
		"goal": "Bring Gus 8 wood",
		"item": "wood",
		"amount": 8,
		"to": "gus",
	},
	"gus_copper": {
		"title": "Properly Dark",
		"goal": "Dig up 6 copper in the old mine for Gus",
		"item": "copper",
		"amount": 6,
		"to": "gus",
		"place": "mine",
		"reward": {"coins": 80},
	},
	"the_door": {"title": "No Handle, No Hinges", "goal": "Find the stone door at the back of the old mine", "place": "mine"},
	"read_wall": {"title": "The Deep", "goal": "See what's behind the stone door", "place": "mine"},
	"rosa_names": {"title": "All Safe, All Here", "goal": "Tell Rosa about the names in the evening"},
	"empty_house": {"title": "The Empty House", "goal": "Ask Hazel about the Keeper"},
	"hazel_promise": {"title": "Hazel's Promise", "goal": "Visit Hazel again tomorrow"},
	"gus_shards": {
		"title": "The Lamp",
		"goal": "Bring Gus 8 shards from the Deep",
		"item": "shard",
		"amount": 8,
		"to": "gus",
		"place": "mine",
		"reward": {"coins": 120},
	},
	"the_signal": {"title": "The Signal", "goal": "Take the lamp to Isla in the evening"},
}

## Clues for the journal (the "Clues" tab of the inventory).
const CLUES := {
	"locket": {"title": "The Locket", "text": "You woke up by the lake holding it. It has a strange mark that glows faintly in the dark."},
	"seeds": {"title": "Hazel's Seeds", "text": "Someone left a sack of seeds on Hazel's doorstep years ago. Nobody knows who. They grow like nothing else on the island."},
	"last_ship": {"title": "The Last Ship", "text": "Rosa says Isla came on the last ship to reach the island. Nobody remembers when. Or the ship ever leaving."},
	"isla_locket": {"title": "Isla Knows Something", "text": "Isla went pale when she saw your locket. She says she's never seen the mark before. She's lying."},
	"statue_mark": {"title": "The Statue", "text": "The same mark is carved at the foot of the plaza statue, under the moss. In the dark, it glows when your locket is near."},
	"lily_map": {"title": "Lily's Map", "text": "Every road on the island ends in fog, and you turn back without meaning to. Lily drew the mark three times: the statue, the middle of the lake, and Hazel's house."},
	"seed_sack": {"title": "The Seed Sack", "text": "Hazel kept a scrap of the seed sack. The mark is stitched on it. The sack turned up the night Isla arrived."},
	"isla_past": {"title": "Isla's Locket", "text": "Isla had a locket with the same mark. She followed a light through the fog, left the seeds for Hazel, and threw her locket into the lake because it kept calling."},
	"two_lockets": {"title": "Two Halves", "text": "Old Tom fished Isla's locket out of the lake. Side by side, the two marks fit together like halves of a key. And out past the fog, a light."},
	"mine_door": {"title": "The Stone Door", "text": "The door at the back of the old mine opened for the two lockets. Somebody made them to be its key."},
	"names": {"title": "The Wall of Names", "text": "Everyone in Willowbrook is carved in the Deep, in the order they came. Your name is the last one, and it was there years before you were."},
	"the_keeper": {"title": "The Keeper", "text": "Rosa remembers somebody who lit a big lamp past the point, so boats could find the island. The whole village forgot them."},
	"keepers_house": {"title": "Your House", "text": "The empty farmhouse was the Keeper's. Hazel looked after it for years without knowing why."},
	"lamp_frame": {"title": "The Brass Lamp", "text": "The Keeper left it with Hazel, for \"somebody who washes up with my locket\". Then they walked into the fog."},
	"the_answer": {"title": "The Answer", "text": "You shone the lamp into the fog, and the light out there blinked back. Somebody is still keeping it lit."},
}

## The big banner at the end of each chapter.
const CHAPTERS := {
	"1": "Chapter 1 complete\nThe Locket",
	"2": "Chapter 2 complete\nThe Mark",
	"3": "Chapter 3 complete\nThe Keeper\n\nTo be continued...",
}

## The intro on New Game: lines of white text on black, one after another.
const INTRO := [
	"A storm.",
	"A boat, tossed like a leaf.",
	"A light, somewhere in the fog...",
	"...and then nothing at all.",
	"Until the smell of wet earth, and a voice: \"Hmph.\"",
]
