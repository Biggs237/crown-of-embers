extends RefCounted
## All static game data for the slice: monsters, items, spells, shops, encounter tables.
## Numbers are tuned so the slice runs about 30 to 45 minutes (see TUNING.md).

const MONSTERS := {
	"thornhare": {"name": "Thornhare", "hp": 5, "atk": 6, "def": 3, "agi": 5, "xp": 1, "gold": 3,
		"evade": 0.02, "flee": 0.30, "actions": [["attack", 100]], "backdrop": "field"},
	"capshroom": {"name": "Capshroom", "hp": 8, "atk": 8, "def": 5, "agi": 3, "xp": 3, "gold": 5,
		"evade": 0.0, "flee": 0.20, "actions": [["attack", 75], ["spores", 25]], "backdrop": "field"},
	"cinder_moth": {"name": "Cinder Moth", "hp": 11, "atk": 10, "def": 6, "agi": 12, "xp": 5, "gold": 7,
		"evade": 0.08, "flee": 0.15, "fire_resist": 0.5, "actions": [["attack", 65], ["ember_dust", 35]], "backdrop": "field"},
	"pebblecrab": {"name": "Pebblecrab", "hp": 14, "atk": 12, "def": 24, "agi": 3, "xp": 9, "gold": 16,
		"evade": 0.0, "flee": 0.10, "actions": [["attack", 80], ["harden", 20]], "backdrop": "field"},
	"bramblewolf": {"name": "Bramblewolf", "hp": 20, "atk": 16, "def": 10, "agi": 11, "xp": 10, "gold": 13,
		"evade": 0.03, "flee": 0.05, "actions": [["attack", 80], ["savage_bite", 20]], "backdrop": "forest"},
	"gravewisp": {"name": "Gravewisp", "hp": 24, "atk": 18, "def": 14, "agi": 14, "xp": 13, "gold": 17,
		"evade": 0.06, "flee": 0.0, "actions": [["attack", 70], ["chill_touch", 30]], "backdrop": "barrow"},
	"barrow_warden": {"name": "Barrow Warden", "hp": 100, "atk": 24, "def": 20, "agi": 8, "xp": 90, "gold": 160,
		"evade": 0.0, "flee": 0.0, "boss": true, "actions": [["attack", 100]], "backdrop": "barrow"},
}

const ITEMS := {
	# consumables
	"herb": {"name": "Herb", "type": "use", "price": 8, "heal": [18, 25], "desc": "Restores 18 to 25 HP."},
	"bitterroot": {"name": "Bitterroot", "type": "use", "price": 6, "cure": "poison", "desc": "Cures poison."},
	"torch": {"name": "Torch", "type": "use", "price": 8, "light": 160, "desc": "Lights dark floors for 160 steps."},
	"feather": {"name": "Homeward Plume", "type": "use", "price": 20, "warp": true, "desc": "Carries you back to Emberhold. Not usable underground."},
	# key items
	"barrow_key": {"name": "Barrow Key", "type": "key", "price": 0, "desc": "A heavy iron key."},
	"crown_shard": {"name": "Crown Shard", "type": "key", "price": 0, "desc": "A warm shard of the Crown of Embers."},
	# weapons
	"oak_cudgel": {"name": "Oak Cudgel", "type": "weapon", "price": 10, "atk": 2},
	"hunting_knife": {"name": "Hunting Knife", "type": "weapon", "price": 70, "atk": 5},
	"iron_mace": {"name": "Iron Mace", "type": "weapon", "price": 180, "atk": 10},
	"bronze_sword": {"name": "Bronze Sword", "type": "weapon", "price": 420, "atk": 15},
	# armor
	"padded_tunic": {"name": "Padded Tunic", "type": "armor", "price": 20, "def": 2},
	"leather_jerkin": {"name": "Leather Jerkin", "type": "armor", "price": 70, "def": 5},
	"chain_vest": {"name": "Chain Vest", "type": "armor", "price": 300, "def": 11},
	# shields
	"buckler": {"name": "Buckler", "type": "shield", "price": 90, "def": 4},
	# accessories
	"ember_ring": {"name": "Ember Ring", "type": "accessory", "price": 0, "sell": 100, "agi": 3, "luck": 6, "atk": 1,
		"desc": "Warm to the touch. A little luckier, a little quicker."},
}

const SLOTS := ["weapon", "armor", "shield", "accessory"]

const SPELLS := {
	"heal": {"name": "Heal", "mp": 3, "level": 2, "field": true, "battle": true, "heal": [10, 16]},
	"firebolt": {"name": "Firebolt", "mp": 2, "level": 4, "field": false, "battle": true, "dmg": [9, 14]},
}
const SPELL_ORDER := ["heal", "firebolt"]

const SHOPS := {
	"smith": ["oak_cudgel", "hunting_knife", "iron_mace", "bronze_sword", "padded_tunic", "leather_jerkin", "chain_vest", "buckler"],
	"grocer": ["herb", "bitterroot", "torch", "feather"],
}

const INN_PRICE := 6

## Steps per encounter on average (1 / chance per step). 0 = never.
const TERRAIN_RATE := {"grass": 18, "forest": 10, "hills": 9, "road": 40, "dungeon": 13, "none": 0}

## Monster weights per zone.
const ZONES := {
	"lowlands_0": [["thornhare", 60], ["capshroom", 40]],
	"lowlands_1": [["thornhare", 20], ["capshroom", 35], ["cinder_moth", 30], ["pebblecrab", 15]],
	"lowlands_2": [["capshroom", 10], ["cinder_moth", 30], ["pebblecrab", 25], ["bramblewolf", 35]],
	"barrow_1": [["bramblewolf", 40], ["gravewisp", 35], ["pebblecrab", 25]],
	"barrow_2": [["gravewisp", 55], ["bramblewolf", 45]],
}

const START_GOLD := 30
const KING_GIFT_GOLD := 50
const MAX_ITEM_KINDS := 12
const MAX_STACK := 9
