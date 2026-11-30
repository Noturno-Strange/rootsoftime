extends RefCounted

const PATH := "user://floresta.save"

static func valid(s: Variant, defaults: Dictionary) -> bool:
	if not s is Dictionary: return false
	var SurvivalScript := preload("res://systems/survival.gd")
	if s.get("version") != 13: return false
	for k: String in defaults:
		if not s.has(k) or typeof(s[k]) != typeof(defaults[k]): return false
	if not is_finite(float(s.time)) or float(s.time) < 0.0: return false
	if int(s.shelter_stage) < 0 or int(s.shelter_stage) > 3: return false
	if int(s.age_stage) < 0 or int(s.age_stage) > 3: return false
	if int(s.water) < 0 or int(s.water) > 6: return false
	for t: Variant in s.unlocked_tools:
		if not t is int or int(t) < 0 or int(t) >= SurvivalScript.TOOL_NAMES.size():
			return false
	for items: Array in [s.storage, s.book]:
		for item: Variant in items:
			if not item is String: return false
	if s.plots.size() != defaults.plots.size(): return false
	for p: Variant in s.plots:
		if not p is Dictionary or not p.get("stage") is int or not p.get("crop") is int or not p.get("ready") is float:
			return false
		if p.stage < 0 or p.stage > 4 or p.crop < 0 or p.crop >= SurvivalScript.CROPS.size():
			return false
	for fk: Variant in s.campfires:
		if not defaults.campfires.has(fk) or not s.campfires[fk] is Dictionary:
			return false
		var cf: Dictionary = s.campfires[fk]
		if not cf.get("built") is bool or not cf.get("lit") is bool or not is_finite(float(cf.get("fuel", 0.0))):
			return false
	for spot: String in defaults.herbs:
		if not s.herbs.has(spot): s.herbs[spot] = 0.0
		if not is_finite(float(s.herbs[spot])): return false
	for wspot: String in defaults.woods:
		if not s.woods.has(wspot): s.woods[wspot] = 0.0
		if not is_finite(float(s.woods[wspot])): return false
	return true

static func has_save() -> bool:
	return FileAccess.file_exists(PATH) or FileAccess.file_exists(PATH + ".bak")

static func erase_save() -> void:
	var dir := DirAccess.open("user://")
	if not dir: return
	for fname: String in ["floresta.save", "floresta.save.bak", "floresta.save.tmp"]:
		if dir.file_exists(fname): dir.remove(fname)

static func recover(defaults: Dictionary) -> Dictionary:
	for path: String in [PATH, PATH + ".bak"]:
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			if f:
				var data: Variant = f.get_var(false)
				if valid(data, defaults): return data
	return defaults

static func write(survival: RefCounted) -> bool:
	var saved: Dictionary = survival.state.duplicate(true)
	for peer: Variant in saved.vitals.keys():
		if int(peer) != 1:
			saved.vitals.erase(peer)
	var invs: Dictionary = saved.get("inventories", {})
	var smap: Dictionary = saved.get("special_storage", {})
	for peer_id: Variant in invs.keys():
		if int(peer_id) != 1:
			for sl: Dictionary in invs[peer_id]:
				for _c in range(int(sl.get("count", 0))):
					saved.storage.append(str(sl.item))
					if bool(sl.get("special", false)):
						smap[str(sl.item)] = int(smap.get(str(sl.item), 0)) + 1
			invs.erase(peer_id)
	saved.inventories = invs
	var sel_map: Dictionary = saved.get("selected_slot", {})
	for peer_id: Variant in sel_map.keys():
		if int(peer_id) != 1:
			sel_map.erase(peer_id)
	saved.selected_slot = sel_map
	if int(survival.inventory_count(1)) == 0:
		var item: String = str(survival.hands.get(1, ""))
		if item != "":
			saved.storage.append(item)
			if bool(survival.state.get("special_hands", {}).get(1, false)):
				smap[item] = int(smap.get(item, 0)) + 1
	saved.special_storage = smap
	saved.special_hands = {}
	var out := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if not out: return false
	out.store_var(saved)
	out.flush()
	var ok := out.get_error() == OK
	out.close()
	if not ok: return false
	var dir := DirAccess.open("user://")
	if dir.file_exists("floresta.save"):
		var prev := FileAccess.open(PATH, FileAccess.READ)
		if prev and valid(prev.get_var(false), survival.state):
			if DirAccess.copy_absolute(PATH, PATH + ".bak") != OK: return false
	return dir.rename("floresta.save.tmp", "floresta.save") == OK
