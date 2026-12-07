extends RefCounted
const Shop = preload("res://scripts/logic/shop.gd")
const State = preload("res://scripts/logic/state.gd")
const Data = preload("res://scripts/logic/data.gd")

func run(t) -> void:
	var s = State.new()
	s.gold = 100
	t.check(Shop.buy(s, "hunting_knife")["ok"], "buy knife")
	t.eq(s.gold, 30, "knife costs 70")
	t.eq(s.count("hunting_knife"), 1, "knife in bag")
	t.check(not Shop.buy(s, "iron_mace")["ok"], "can't afford mace")
	t.eq(s.gold, 30, "failed buy keeps gold")
	t.check(Shop.equip(s, "hunting_knife")["ok"], "equip knife")
	t.eq(s.equipment["weapon"], "hunting_knife", "knife equipped")
	t.eq(s.count("hunting_knife"), 0, "knife left bag")
	s.gold = 10
	Shop.buy(s, "oak_cudgel")
	t.eq(Shop.delta(s, "oak_cudgel"), 2 - 5, "delta shows downgrade")
	Shop.equip(s, "oak_cudgel")
	t.eq(s.count("hunting_knife"), 1, "old weapon back in bag")
	var g0: int = s.gold
	t.check(Shop.sell(s, "hunting_knife")["ok"], "sell knife")
	t.eq(s.gold, g0 + 35, "sell for half")
	t.check(not Shop.sell(s, "hunting_knife")["ok"], "can't sell what you don't have")
	s.add_item("barrow_key")
	t.check(not Shop.can_sell("barrow_key"), "key items not sellable")
	t.check(not Shop.sell(s, "barrow_key")["ok"], "key sale refused")
	t.eq(Shop.sell_price("ember_ring"), 100, "ring sells for its listed value")
	t.check(Shop.unequip(s, "weapon")["ok"], "unequip")
	t.eq(s.equipment["weapon"], "", "slot empty")
	t.check(not Shop.unequip(s, "weapon")["ok"], "unequip empty slot fails")
	t.check(not Shop.equip(s, "herb")["ok"], "can't equip a herb")
	# stacks and pack limits
	var p = State.new()
	p.gold = 10000
	for i in 9:
		t.check(Shop.buy(p, "herb")["ok"], "buy herb %d" % i)
	t.check(not Shop.buy(p, "herb")["ok"], "10th herb refused")
	t.eq(p.gold, 10000 - 72, "nine herbs cost 72")
	var kinds := ["bitterroot", "torch", "feather", "oak_cudgel", "hunting_knife", "iron_mace", "bronze_sword", "padded_tunic", "leather_jerkin", "chain_vest", "buckler"]
	var bought := 1
	for k in kinds:
		var r := Shop.buy(p, k)
		if bought < Data.MAX_ITEM_KINDS:
			t.check(r["ok"], "buy " + k)
			bought += 1
		else:
			t.check(not r["ok"], "pack full refuses " + k)
	t.eq(p.inventory.size(), Data.MAX_ITEM_KINDS, "pack holds 12 kinds")
	# every shop item exists and is priced
	for shop in Data.SHOPS.keys():
		for id in Data.SHOPS[shop]:
			t.check(Data.ITEMS.has(id), "shop item exists " + id)
			t.check(Shop.price(id) > 0, "priced " + id)
	# gold curve: each smith upgrade costs more than the last
	var w := ["oak_cudgel", "hunting_knife", "iron_mace", "bronze_sword"]
	for i in range(1, w.size()):
		t.check(Shop.price(w[i]) > Shop.price(w[i - 1]) and int(Data.ITEMS[w[i]]["atk"]) > int(Data.ITEMS[w[i - 1]]["atk"]), "weapon ladder " + w[i])
	# starting purse covers the basics but not the knife
	var start: int = Data.START_GOLD + Data.KING_GIFT_GOLD
	t.check(start >= Shop.price("oak_cudgel") + Shop.price("padded_tunic") + 2 * Shop.price("herb"), "start gold covers cudgel, tunic, herbs")
	t.check(start - Shop.price("oak_cudgel") - Shop.price("padded_tunic") < Shop.price("hunting_knife"), "knife needs a little grinding")
