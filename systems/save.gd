extends RefCounted

const Weather = preload("res://systems/weather.gd")
const SurvivalScript = preload("res://systems/survival.gd")
const SLOT_COUNT := 3
const V16_NEW_KEYS := ["cook_xp", "cooked_dishes", "visited_zones", "village_visited", "breu_protected_fire", "special_crafted", "buffs", "quests_completed", "active_quest", "achievements", "rested_until", "table_feast", "village_trust", "daily_order_done_day", "usable_bar", "active_usable"]
const V16_OPTIONAL_KEYS := ["usable_bar", "active_usable", "hunting_drops", "next_hunting_drop"]
static var active_slot := 0

static func slot_path(slot: int = -1) -> String:
	var s := active_slot if slot < 0 else clampi(slot, 0, SLOT_COUNT - 1)
	return "user://floresta_slot%d.save" % (s + 1)

static func valid(s: Variant, defaults: Dictionary) -> bool:
	if not s is Dictionary: return false
	var ver := int(s.get("version", -1))
	if not (ver in [15, 16]): return false
	for k: String in defaults:
		if (ver == 15 and k in V16_NEW_KEYS) or (k in V16_OPTIONAL_KEYS):
			if s.has(k) and typeof(s[k]) != typeof(defaults[k]):
				return false
			continue
		if not s.has(k) or typeof(s[k]) != typeof(defaults[k]): return false
	for arr_k: String in ["quests_completed", "achievements", "visited_zones", "cooked_dishes"]:
		if s.has(arr_k):
			for el: Variant in s[arr_k]:
				if not el is String: return false
	if not is_finite(float(s.time)) or float(s.time) < 0.0: return false
	if int(s.shelter_stage) < 0 or int(s.shelter_stage) > 5: return false
	if int(s.age_stage) < 0 or int(s.age_stage) > 3: return false
	if int(s.avatar) < 0 or int(s.avatar) > 3: return false
	if int(s.water) < 0 or int(s.water) > 9: return false
	for t: Variant in s.unlocked_tools:
		if not t is int or (t != 2 and not SurvivalScript.TOOL_NAMES.has(t)):
			return false
	for u: Variant in s.get("crafted_utensils", []):
		if not u is String: return false
	for items: Array in [s.storage, s.book]:
		for item: Variant in items:
			if not item is String: return false
	for inv_key: Variant in s.get("inventories", {}):
		var inv: Variant = s.inventories[inv_key]
		if not inv is Array or inv.size() < SurvivalScript.INV_SLOTS:
			return false
	if not s.plots.is_empty() and s.plots.size() != 8: return false
	for p: Variant in s.plots:
		if not p is Dictionary or not p.get("stage") is int or not p.get("crop") is int or not p.get("ready") is float:
			return false
		if p.stage < 0 or p.stage > 4 or p.crop < 0 or p.crop > 3:
			return false
	var next_drop: int = s.get("next_hunting_drop", 1)
	if next_drop <= 0: return false
	var drops: Dictionary = s.get("hunting_drops", {})
	for key: Variant in drops:
		if not key is String or not key.begins_with("hunt_") or not key.trim_prefix("hunt_").is_valid_int():
			return false
		var number := int(key.trim_prefix("hunt_"))
		if number <= 0 or number >= next_drop or not drops[key] is Dictionary: return false
		var drop: Dictionary = drops[key]
		var pos: Variant = drop.get("pos")
		if not pos is Vector2 or not pos.is_finite(): return false
		if drop.get("item") not in ["Carne de caça", "Carne suína"]: return false
		if not drop.get("qty") is int or int(drop.qty) <= 0: return false
		if not drop.get("species") is String or not drop.get("special") is bool: return false
	for fk: Variant in s.campfires:
		if not fk is String or not s.campfires[fk] is Dictionary:
			return false
		var cf: Dictionary = s.campfires[fk]
		if not cf.get("built") is bool or not cf.get("lit") is bool or not is_finite(float(cf.get("fuel", 0.0))):
			return false
		if cf.has("pos") and (not cf.pos is Array or cf.pos.size() != 2):
			return false
	for sk: Variant in s.get("placed_stations", {}):
		if not sk is String or not s.placed_stations[sk] is Dictionary:
			return false
		var ps: Dictionary = s.placed_stations[sk]
		if not ps.get("type") is String or not ps.get("pos") is Array or ps.pos.size() != 2:
			return false
	for spot: String in defaults.herbs:
		if not s.herbs.has(spot): s.herbs[spot] = 0.0
		if not is_finite(float(s.herbs[spot])): return false
	for wspot: String in defaults.woods:
		if not s.woods.has(wspot): s.woods[wspot] = 0.0
		if not is_finite(float(s.woods[wspot])): return false
	return true

static func has_save(slot: int = -1) -> bool:
	if slot < 0:
		return any_save()
	var path := slot_path(slot)
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")

static func any_save() -> bool:
	for i in range(SLOT_COUNT):
		var path := slot_path(i)
		if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
			return true
	return false

static func erase_save(slot: int = -1) -> void:
	var dir := DirAccess.open("user://")
	if not dir: return
	var s := active_slot if slot < 0 else clampi(slot, 0, SLOT_COUNT - 1)
	var base := "floresta_slot%d.save" % (s + 1)
	for fname: String in [base, base + ".bak", base + ".tmp"]:
		if dir.file_exists(fname): dir.remove(fname)

static func recover(defaults: Dictionary, slot: int = -1) -> Dictionary:
	var path := slot_path(slot)
	for p: String in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			if f:
				var data: Variant = f.get_var(false)
				if valid(data, defaults):
					for dk: String in defaults:
						if not data.has(dk):
							var dv: Variant = defaults[dk]
							data[dk] = dv.duplicate(true) if (dv is Dictionary or dv is Array) else dv
					data["version"] = 16
					data.unlocked_tools.erase(2)
					data.tool_craft_stage = SurvivalScript.next_tool_stage(data.unlocked_tools)
					clear_fishing_jobs(data.jobs)
					var pm: Dictionary = data.get("placed_stations", {})
					for lk: String in pm.keys():
						if lk.begins_with("engenho_"):
							pm.erase(lk)
					for station: Dictionary in pm.values():
						if station.get("type") == "fogao_lenha": station.type = "panela_barro"
					if data.jobs.has("stove"):
						pm["st_panela_casa"] = {"type": "panela_barro", "pos": [4380, 658], "lit": true, "fuel": 180.0, "spot": "", "flip_h": false}
						data.jobs["st_panela_casa"] = data.jobs.stove
						data.jobs.erase("stove")
					data.get("crafted_utensils", []).erase("utensil_iron_pot")
					data["placed_stations"] = pm
					return data
	return defaults

static func slot_summary(slot: int, defaults: Dictionary) -> Dictionary:
	var path := slot_path(slot)
	for p: String in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			if f:
				var data: Variant = f.get_var(false)
				if valid(data, defaults):
					return {
						"exists": true,
						"slot": slot,
						"avatar": int(data.get("avatar", 0)),
						"playtime": float(data.get("playtime", 0.0)),
						"day": Weather.day_index(float(data.get("time", 0.0))) + 1,
						"day_of_month": Weather.day_of_month(float(data.get("time", 0.0))),
						"month": Weather.month_name(float(data.get("time", 0.0))),
						"season": Weather.season_name(float(data.get("time", 0.0))),
						"age_stage": int(data.get("age_stage", 0)),
						"shelter_stage": int(data.get("shelter_stage", 0)),
						"book_count": int(data.get("book", []).size())
					}
	return {"exists": false, "slot": slot}

static func clear_fishing_jobs(jobs: Dictionary) -> void:
	jobs.erase("pier")
	for key: String in jobs.keys():
		if key.begins_with("shore_"): jobs.erase(key)

static func write(survival: RefCounted, slot: int = -1) -> bool:
	var s := active_slot if slot < 0 else clampi(slot, 0, SLOT_COUNT - 1)
	var path := slot_path(s)
	var base := "floresta_slot%d.save" % (s + 1)
	var saved: Dictionary = survival.state.duplicate(true)
	clear_fishing_jobs(saved.jobs)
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
					if _c < survival.star_count(sl):
						smap[str(sl.item)] = int(smap.get(str(sl.item), 0)) + 1
			invs.erase(peer_id)
	saved.inventories = invs
	var sel_map: Dictionary = saved.get("selected_slot", {})
	for peer_id: Variant in sel_map.keys():
		if int(peer_id) != 1:
			sel_map.erase(peer_id)
	saved.selected_slot = sel_map
	for uk: String in ["usable_bar", "active_usable"]:
		var umap: Dictionary = saved.get(uk, {})
		for peer_id: Variant in umap.keys():
			if int(peer_id) != 1:
				umap.erase(peer_id)
		saved[uk] = umap
	var hand_item: String = str(survival.hands.get(1, ""))
	if hand_item != "" and (int(survival.inventory_count(1)) == 0 or int(survival.inventory_total(1, hand_item)) == 0):
		saved.storage.append(hand_item)
		if bool(survival.state.get("special_hands", {}).get(1, false)):
			smap[hand_item] = int(smap.get(hand_item, 0)) + 1
	saved.special_storage = smap
	saved.special_hands = {}
	var out := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not out: return false
	out.store_var(saved)
	out.flush()
	var ok := out.get_error() == OK
	out.close()
	if not ok: return false
	var dir := DirAccess.open("user://")
	if dir.file_exists(base):
		var prev := FileAccess.open(path, FileAccess.READ)
		if prev and valid(prev.get_var(false), survival.state):
			if DirAccess.copy_absolute(path, path + ".bak") != OK: return false
	return dir.rename(base + ".tmp", base) == OK
