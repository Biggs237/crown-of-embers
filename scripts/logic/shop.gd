extends RefCounted
## Buying, selling and equipping. Every function returns {"ok": bool, "msg": String}.

const Data = preload("res://scripts/logic/data.gd")


static func price(id: String) -> int:
	return int(Data.ITEMS[id]["price"])


static func sell_price(id: String) -> int:
	var it: Dictionary = Data.ITEMS[id]
	if it.has("sell"):
		return int(it["sell"])
	return int(it["price"]) / 2


static func is_gear(id: String) -> bool:
	return Data.SLOTS.has(str(Data.ITEMS[id]["type"]))


static func can_sell(id: String) -> bool:
	return str(Data.ITEMS[id]["type"]) != "key" and sell_price(id) > 0


static func buy(state, id: String) -> Dictionary:
	var cost := price(id)
	if state.gold < cost:
		return {"ok": false, "msg": "You can't afford that."}
	if not state.can_add(id):
		return {"ok": false, "msg": "Your pack is full."}
	state.gold -= cost
	state.add_item(id)
	return {"ok": true, "msg": "Thank you kindly."}


static func sell(state, id: String) -> Dictionary:
	if not can_sell(id) or state.count(id) <= 0:
		return {"ok": false, "msg": "I can't buy that."}
	state.remove_item(id)
	state.gold += sell_price(id)
	return {"ok": true, "msg": "Here is %d gold." % sell_price(id)}


## Equips an item from the bag. Whatever was in that slot goes back into the bag.
static func equip(state, id: String) -> Dictionary:
	if not is_gear(id) or state.count(id) <= 0:
		return {"ok": false, "msg": "You can't equip that."}
	var slot: String = Data.ITEMS[id]["type"]
	var old: String = state.equipment[slot]
	state.remove_item(id)
	if old != "":
		if not state.add_item(old):
			state.add_item(id)
			return {"ok": false, "msg": "Your pack is too full to swap."}
	state.equipment[slot] = id
	return {"ok": true, "msg": "You equip the %s." % Data.ITEMS[id]["name"]}


static func unequip(state, slot: String) -> Dictionary:
	var old: String = state.equipment[slot]
	if old == "":
		return {"ok": false, "msg": "Nothing to remove."}
	if not state.add_item(old):
		return {"ok": false, "msg": "Your pack is full."}
	state.equipment[slot] = ""
	return {"ok": true, "msg": "You take off the %s." % Data.ITEMS[old]["name"]}


## Stat change if this gear were equipped (positive is better). Used by the shop list.
static func delta(state, id: String) -> int:
	var it: Dictionary = Data.ITEMS[id]
	var slot: String = it["type"]
	var key := "atk" if slot == "weapon" else "def"
	var cur := 0
	if state.equipment[slot] != "":
		cur = int(Data.ITEMS[state.equipment[slot]].get(key, 0))
	return int(it.get(key, 0)) - cur
