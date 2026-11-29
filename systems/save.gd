extends RefCounted

const PATH := "user://vila.save"

static func valid(s: Variant, defaults: Dictionary) -> bool:
	if not s is Dictionary: return false
	var FarmScript := preload("res://systems/farm.gd")
	if s.get("version") == 1:
		s.version = 2
		s.tray = []
		s.served_item = ""
	if s.get("version") == 2:
		s.version = 3
		s.levels = [1,1,1,1]
		s.water = 2
	if s.get("version") == 3:
		s.version = 4
		s.fallen = defaults.fallen.duplicate()
		s.effort = {}
	if s.get("version") == 4:
		if not s.get("plots") is Array or s.plots.size() != 8: return false
		for i in range(8,12): s.plots.append({"stage":0,"crop":i%4,"ready":0.0})
		s.land = false
		s.stock = {}
		s.version = 5
	if s.get("version") == 5:
		s.safras = {}
		s.version = 6
	if s.get("version") == 6:
		s.land_tier = 1 if s.get("land", false) else 0
		s.herbs = defaults.herbs.duplicate()
		s.special_hands = {}
		if s.get("plots") is Array and s.plots.size() >= 8 and s.plots.size() < 20:
			for i in range(s.plots.size(), 20): s.plots.append({"stage":0,"crop":i%4,"ready":0.0})
		s.version = 7
	if s.get("version") == 7:
		s.animal_care = {}
		s.energy_max = defaults.energy_max
		s.tool_xp = [0,0,0,0]
		s.farm_xp = 0
		s.rod_level = 1
		s.rod_xp = 0
		s.house_tier = 0
		s.coop_tier = 0
		s.commerce_tier = 0
		s.relations = defaults.relations.duplicate()
		s.gifted_day = {}
		s.spouse = ""
		s.married = false
		s.extra_kids = 0
		s.sold_log = {}
		s.last_day = 0
		s.hen_fed = true
		s.version = 8
	if not s.get("safras") is Dictionary: return false
	for key: Variant in s.safras:
		if not key is String or not FarmScript.CULTIVOS.has(key.get_slice("/",0)) or not s.safras[key] is float or not is_finite(s.safras[key]): return false
	if s.get("version") != 8 or not s.get("stock") is Dictionary: return false
	if not s.get("land_tier") is int or s.land_tier < 0 or s.land_tier > 3: return false
	if not s.get("herbs") is Dictionary or not s.get("special_hands") is Dictionary: return false
	for spot: String in defaults.herbs:
		if not s.herbs.has(spot): s.herbs[spot] = 0.0
		if not s.herbs.get(spot) is float or not is_finite(s.herbs[spot]): return false
	for animal: Variant in s.stock:
		if not FarmScript.ALL_STOCK_PRICE.has(animal) or not s.stock[animal] is float or not is_finite(s.stock[animal]): return false
	if not s.get("fallen") is Dictionary or not s.get("effort") is Dictionary: return false
	for spot: String in defaults.fallen:
		if not s.fallen.get(spot) is float or not is_finite(s.fallen[spot]): return false
	var emax: int = clampi(int(s.get("energy_max", FarmScript.HARVEST_LIMIT)), FarmScript.HARVEST_LIMIT, FarmScript.MAX_ENERGY)
	if not s.get("energy_max") is int or s.energy_max < FarmScript.HARVEST_LIMIT or s.energy_max > FarmScript.MAX_ENERGY: return false
	for peer: Variant in s.effort:
		if not peer is int or not s.effort[peer] is int or s.effort[peer] < 0 or s.effort[peer] > emax + 2: return false
	if not s.get("levels") is Array or s.levels.size() != 4: return false
	for level: Variant in s.levels:
		if not level is int or level < 1 or level > 3: return false
	if not s.get("tool_xp") is Array or s.tool_xp.size() != 4: return false
	if not s.get("rod_level") is int or s.rod_level < 1 or s.rod_level > 3: return false
	if not s.get("house_tier") is int or s.house_tier < 0 or s.house_tier > 2: return false
	if not s.get("coop_tier") is int or s.coop_tier < 0 or s.coop_tier > 1: return false
	if not s.get("commerce_tier") is int or s.commerce_tier < 0 or s.commerce_tier > 1: return false
	if not s.get("water") is int or s.water < 0 or s.water > 2 * int(s.levels[2]): return false
	for k: String in defaults:
		if not s.has(k) or typeof(s[k]) != typeof(defaults[k]): return false
	if s.order < 0 or s.order >= FarmScript.ORDERS.size(): return false
	if s.family not in ["home","school","eating"] or s.escort != 0: return false
	if s.quota < 1 or s.quota > 3 or s.delivered < 0 or s.delivered >= s.quota: return false
	if s.tray.size() > 4: return false
	for items: Array in [s.storage,s.book,s.tray]:
		for item: Variant in items:
			if not item is String: return false
	if s.plots.size() != defaults.plots.size(): return false
	for p: Variant in s.plots:
		if not p is Dictionary or not p.get("stage") is int or not p.get("crop") is int or not p.get("ready") is float: return false
		if p.stage < 0 or p.stage > 4 or p.crop < 0 or p.crop > 3: return false
	for k: Variant in s.jobs:
		var j: Variant = s.jobs[k]
		if k not in ["mill","stove","press","oven","pan","wash","grater","sieve","pier","compost"] or not j is Dictionary or not j.get("product") is String or not j.get("ready") is float: return false
	return true

static func has_save() -> bool:
	return FileAccess.file_exists(PATH) or FileAccess.file_exists(PATH + ".bak")

static func erase_save() -> void:
	var dir := DirAccess.open("user://")
	if not dir: return
	for fname: String in ["vila.save", "vila.save.bak", "vila.save.tmp"]:
		if dir.file_exists(fname): dir.remove(fname)

static func recover(defaults: Dictionary) -> Dictionary:
	for path: String in [PATH, PATH + ".bak"]:
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			if f:
				var data: Variant = f.get_var(false)
				if valid(data, defaults): return data
	return defaults

static func write(farm: RefCounted) -> bool:
	var saved: Dictionary = farm.state.duplicate(true)
	# IDs ENet de convidados valem apenas para a sessão atual.
	for peer: int in saved.effort.keys():
		if peer != 1: saved.effort.erase(peer)
	for item: String in farm.hands.values():
		if item != "": saved.storage.append(item)
	if saved.escort != 0:
		saved.family = "home" if saved.family == "out" else "school"
		saved.escort = 0
	var out := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if not out: return false
	out.store_var(saved)
	out.flush()
	var ok := out.get_error() == OK
	out.close()
	if not ok: return false
	var dir := DirAccess.open("user://")
	if dir.file_exists("vila.save"):
		var prev := FileAccess.open(PATH, FileAccess.READ)
		if prev and valid(prev.get_var(false), farm.state):
			if DirAccess.copy_absolute(PATH, PATH + ".bak") != OK: return false
	return dir.rename("vila.save.tmp", "vila.save") == OK
