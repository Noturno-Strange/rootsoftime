extends RefCounted

const Weather = preload("res://systems/weather.gd")

const LIFE_STAGES := ["Criança", "Jovem", "Adulto", "Ancião"]
const LIFE_SCALES := [70.0, 82.0, 92.0, 88.0]
const LIFE_MAX_HP := [80, 95, 115, 100]
const LIFE_MAX_STAMINA := [80, 100, 120, 95]

const INV_SLOTS := 12
const MAX_STACK := 12
const TOOL_NAMES := ["Mãos / Cesto", "Cabaça d'água", "Mudas nativas", "Vara de pesca", "Arco indígena"]
const TOOL_ICONS := ["basket", "can", "seedling", "fishing_rod", "hunting_bow"]
const ACTION_DURATION := {
	"build": 0.75, "seed": 0.58, "pour": 0.60, "fertilize": 0.58,
	"harvest": 0.65, "fish": 0.85, "cook": 0.65, "pick": 0.52, "hunt": 0.55
}

# Ferramentas construídas progressivamente na Bancada de Criação (Tronco Artesanal)
const TOOL_CRAFT_STEPS := [
	{"name": "Cabaça d'água [2]", "unlocks": [1], "cost": 1},
	{"name": "Mudas nativas [3]", "unlocks": [2], "cost": 2},
	{"name": "Vara de pesca [4]", "unlocks": [3], "cost": 2},
	{"name": "Arco indígena [5]", "unlocks": [4], "cost": 3}
]

# Estruturas externas que começam não construídas e exigem recursos da floresta
const BUILD_COSTS := {
	"storage": ["Cesto-baú do abrigo", 1],
	"oven": ["Forno de barro", 2],
	"wash": ["Tanque de mandioca", 1],
	"grater": ["Ralador artesanal", 1],
	"press": ["Tipiti de palha", 1],
	"sieve": ["Peneira de fibra", 1],
	"compost": ["Composteira da mata", 1]
}

const CROPS := ["Mandioca", "Jambu", "Pimenta-de-cheiro", "Cará"]
const GROW := [64, 48, 52, 58]
const CROP_SEASONS := [[0, 1], [0, 1], [1], [0, 1]]
const PLOTS_TOTAL := 8

const FISH_SPECIES := ["Piranha", "Tucunaré", "Tambaqui", "Pirarucu"]

const GROVES := {
	"acaizal": "Açaí",
	"castanhal": "Castanha-do-pará",
	"cupuacuzal": "Cupuaçu",
	"guaranazal": "Guaraná",
	"bananal": "Banana-da-terra"
}
const GROVE_INTERVAL := {
	"acaizal": 26.0,
	"castanhal": 30.0,
	"cupuacuzal": 28.0,
	"guaranazal": 32.0,
	"bananal": 24.0
}

const WOOD_SPOTS := {
	"wood_clareira": "Lenha",
	"wood_norte": "Lenha",
	"wood_igarape": "Lenha",
	"wood_mata_sul": "Lenha",
	"shelter_pile_1": "Material de abrigo",
	"shelter_pile_2": "Material de abrigo",
	"shelter_pile_3": "Material de abrigo",
	"breu_tree_1": "Resina de breu",
	"breu_tree_2": "Resina de breu",
	"clay_igarape_1": "Argila",
	"clay_igarape_2": "Argila",
	"clay_igarape_3": "Argila"
}
const WOOD_INTERVAL := 22.0

const HERB_SPOTS := {
	"herb_copaiba_1": "Copaíba",
	"herb_copaiba_2": "Copaíba",
	"herb_andiroba_1": "Andiroba",
	"herb_andiroba_2": "Andiroba",
	"herb_jambu_mata": "Jambu",
	"herb_capim_1": "Capim-santo",
	"herb_capim_2": "Capim-santo",
	"herb_pariri_1": "Pariri",
	"herb_pariri_2": "Pariri"
}
const HERB_INTERVAL := 22.0

const HERBS := ["Copaíba", "Andiroba", "Jambu", "Capim-santo", "Pariri"]
const RAW_FOODS := {
	"Açaí": [16, 8],
	"Cupuaçu": [18, 10],
	"Castanha-do-pará": [20, 10],
	"Guaraná": [8, 26],
	"Cará": [14, 6],
	"Banana-da-terra": [18, 12]
}
const MEAL_VALUES := {
	"Peixe moqueado": [42, 22, 12],
	"Caça moqueada": [48, 26, 16],
	"Pirarucu na brasa": [62, 34, 24],
	"Macaxeira assada": [36, 18, 8],
	"Castanha torrada": [30, 20, 8],
	"Farinha d'água": [28, 15, 5],
	"Beiju de folha": [38, 22, 10],
	"Tigela de açaí": [52, 36, 16],
	"Creme de cupuaçu": [44, 28, 14],
	"Elixir de guaraná": [18, 65, 12],
	"Tucupi fervido": [20, 12, 4],
	"Tacacá": [58, 42, 26],
	"Caldeirada de tambaqui": [64, 38, 28],
	"Banana assada": [36, 24, 10]
}
const REMEDIES := {
	"Chá antiveneno": {"cure_poison": true, "heal": 14, "stamina": 15},
	"Bálsamo de copaíba": {"cure_wound": true, "heal": 28, "stamina": 10},
	"Infusão calmante": {"cure_wound": false, "heal": 16, "stamina": 38},
	"Antídoto da floresta": {"cure_poison": true, "cure_wound": true, "heal": 45, "stamina": 30}
}

const MEALS := [
	"Peixe moqueado", "Caça moqueada", "Pirarucu na brasa", "Macaxeira assada",
	"Castanha torrada", "Farinha d'água", "Beiju de folha", "Tigela de açaí",
	"Creme de cupuaçu", "Elixir de guaraná", "Tucupi fervido", "Tacacá", "Caldeirada de tambaqui", "Banana assada"
]

const BLENDS := {
	"Farinha d'água|Polpa de açaí": "Tigela de açaí",
	"Jambu|Tucupi fervido": "Base de tacacá",
	"Pimenta-de-cheiro|Tambaqui": "Peixe temperado",
	"Andiroba|Copaíba": "Ervas de cura"
}

const SHELTER_STAGES := [
	"Ruína Abandonada",
	"Abrigo Coberto",
	"Casa Restaurada",
	"Morada Amazônica Completa"
]
const SHELTER_COSTS := [2, 3, 4]

const VILLAGE_TRADES := {
	"craftsman": {
		"Peixe moqueado": "Material de abrigo",
		"Beiju de folha": "Material de abrigo",
		"Tigela de açaí": "Resina de breu",
		"Castanha torrada": "Resina de breu"
	}
}

const NPC_NAMES := {
	"healer": "Pajé Raoni",
	"elder": "Anciã Yara",
	"hunter_npc": "Caçador Cauã",
	"craftsman": "Artesão Iuri"
}

const ICON := {
	"Mandioca": "food_01",
	"Mandioca lavada": "food_08",
	"Massa de mandioca": "food_09",
	"Massa prensada": "food_10",
	"Goma peneirada": "food_11",
	"Farinha d'água": "food_12",
	"Beiju de folha": "beiju",
	"Macaxeira assada": "food_19",
	"Jambu": "herb_cidreira_icon",
	"Pimenta-de-cheiro": "cherries",
	"Cará": "roots",
	"Copaíba": "herb_alecrim_icon",
	"Andiroba": "herb_camomila_icon",
	"Capim-santo": "herb_cidreira_icon",
	"Pariri": "herb_alecrim_icon",
	"Açaí": "acai_bunch",
	"Polpa de açaí": "acai_bowl",
	"Tigela de açaí": "acai_bowl",
	"Cupuaçu": "cupuacu_fruit",
	"Polpa de cupuaçu": "food_16",
	"Creme de cupuaçu": "food_29",
	"Castanha-do-pará": "castanha_pod",
	"Castanha torrada": "food_03",
	"Guaraná": "guarana_fruit",
	"Pó de guaraná": "food_07",
	"Elixir de guaraná": "terra_dish_6",
	"Tucupi fervido": "lime_drink",
	"Base de tacacá": "pequi_rice",
	"Tacacá": "tacaca_bowl",
	"Peixe temperado": "fish_stew",
	"Caldeirada de tambaqui": "caldeirada_bowl",
	"Piranha": "lambari",
	"Tucunaré": "tilapia",
	"Tambaqui": "traira",
	"Pirarucu": "pintado",
	"Peixe moqueado": "moquem_fish",
	"Pirarucu na brasa": "roasted_fish",
	"Carne de caça": "food_14",
	"Caça moqueada": "food_28",
	"Lenha": "firewood",
	"Resina de breu": "breu_resin",
	"Argila": "clay_lump",
	"Banana-da-terra": "banana_bunch",
	"Banana assada": "banana_roasted",
	"Material de abrigo": "shelter_bundle",
	"Adubo": "soil",
	"Mistura desandada": "ruined_dish",
	"Ervas de cura": "herb_camomila_icon",
	"Chá antiveneno": "tonic",
	"Bálsamo de copaíba": "antidote_pot",
	"Infusão calmante": "tonic",
	"Antídoto da floresta": "antidote_pot"
}

const COMPENDIUM := {
	"Açaí": ["Fruto de palmeira de várzea", "Rico em energia; prense com farinha d'água para fazer Tigela de Açaí."],
	"Cupuaçu": ["Fruto aromático de terra firme", "Sua polpa cremosa rende doces e cremes nutritivos no fogão."],
	"Castanha-do-pará": ["Semente da grande castanheira", "Pode ser comida crua ou torrada na fogueira/chapa."],
	"Guaraná": ["Fruto energético amazônico", "Rale as sementes e ferva para preparar o Elixir de Guaraná."],
	"Banana-da-terra": ["Fruto das bananeiras da mata", "Nutritiva crua com [R] ou assada diretamente na brasa da fogueira."],
	"Banana assada": ["Banana-da-terra assada na brasa", "Refeição simples de sobrevivência que aquece e recupera vigor."],
	"Argila": ["Barro úmido do igarapé", "Colhida nas margens do igarapé · essencial para moldar o Forno de barro."],
	"Mandioca": ["Raiz base da alimentação", "Asse na fogueira ou lave, rale, prense e peneire para goma, beiju e tucupi."],
	"Jambu": ["Erva amazônica que adormece a boca", "Ingrediente essencial do Tacacá e de chás contra peçonha leve."],
	"Pimenta-de-cheiro": ["Pimenta aromática de roçado", "Cultivada na Vazante; tempera o tambaqui para a caldeirada."],
	"Cará": ["Tubérculo rústico da mata", "Resistente na Cheia e na Vazante; sustenta bem em caminhadas longas."],
	"Copaíba": ["Óleo-resina cicatrizante", "Ferva na fogueira ou leve ao Pajé para curar ferimentos e cortes."],
	"Andiroba": ["Semente medicinal protetora", "Combate inflamações e compõe antídotos fortes contra peçonha."],
	"Capim-santo": ["Erva calmante da clareira", "Sua infusão restaura rapidamente o fôlego após fugir ou caçar."],
	"Pariri": ["Folha medicinal avermelhada", "Valorizada pelo Pajé Raoni para revigorar o sangue após picadas."],
	"Tambaqui": ["Peixe nobre dos igarapés", "Excelente moqueado na folha de bananeira ou em caldeirada."],
	"Pirarucu": ["Gigante das águas amazônicas", "Exige boa habilidade de pesca; rende porções muito nutritivas."],
	"Cutia": ["Roedor ágil da terra firme", "Espalha castanhas pela mata; presa arisca para quem já construiu o arco."],
	"Mutum": ["Ave de grande porte da floresta", "Caminha pelo sub-bosque; foge rápido ao menor barulho."],
	"Jararaca": ["Serpente peçonhenta camuflada", "Evite pisar perto! Seu bote injeta veneno que exige chá ou o Pajé."],
	"Lacraia": ["Artrópode peçonhento de troncos úmidos", "Rápida na estação da Cheia; afaste-se ou mantenha fogueiras acesas."],
	"Onça-pintada": ["Predador topo da floresta", "Foge do clarão das fogueiras. Crianças devem correr para o abrigo!"]
}

const COMPOST_TIME := 8.0
var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/recipes.json"))
var state: Dictionary
var hands: Dictionary = {}
var participants := 1

func _default_herbs() -> Dictionary:
	var d := {}
	for k: String in HERB_SPOTS:
		d[k] = 0.0
	return d

func _default_woods() -> Dictionary:
	var d := {}
	for k: String in WOOD_SPOTS:
		d[k] = 0.0
	return d

func _default_vitals() -> Dictionary:
	return {"hp": 80.0, "hunger": 100.0, "stamina": 80.0, "poison": 0.0, "wound": 0.0}

func _empty_inventory() -> Array:
	var slots: Array = []
	for _i in range(INV_SLOTS):
		slots.append({"item": "", "count": 0, "special": false})
	return slots

func _init() -> void:
	state = {
		"version": 14,
		"avatar": 0,
		"playtime": 0.0,
		"inventories": {1: _empty_inventory()},
		"selected_slot": {1: -1},
		"time": 0.0,
		"last_day": 0,
		"book_found": false,
		"book": [],
		"unlocked_tools": [0],
		"tool_craft_stage": 0,
		"tool_craft_progress": 0,
		"built_stations": {},
		"shelter_stage": 0,
		"shelter_progress": 0,
		"campfires": {
			"campfire": {"built": false, "lit": false, "fuel": 0.0, "resin": false},
			"camp_east": {"built": false, "lit": false, "fuel": 0.0, "resin": false},
			"camp_south": {"built": false, "lit": false, "fuel": 0.0, "resin": false}
		},
		"vitals": {1: _default_vitals()},
		"age_stage": 0,
		"hunt_xp": 0,
		"fish_xp": 0,
		"lore_xp": 0,
		"shaman_heals": 0,
		"water": 0,
		"plots": [],
		"groves": {},
		"herbs": _default_herbs(),
		"woods": _default_woods(),
		"jobs": {},
		"bowl": "",
		"storage": [],
		"special_storage": {},
		"special_hands": {}
	}
	for i in range(PLOTS_TOTAL):
		state.plots.append({
			"stage": 0,
			"crop": i % CROPS.size(),
			"ready": 0.0
		})

func ensure_peer(id: int) -> Dictionary:
	var vitals_map: Dictionary = state.get("vitals", {})
	if not vitals_map.has(id):
		var v := _default_vitals()
		v.hp = float(max_hp())
		v.stamina = float(max_stamina())
		vitals_map[id] = v
		state.vitals = vitals_map
	return vitals_map[id]

func ensure_inventory(id: int) -> Array:
	var invs: Dictionary = state.get("inventories", {})
	if not invs.has(id) or not invs[id] is Array or invs[id].size() != INV_SLOTS:
		invs[id] = _empty_inventory()
		state.inventories = invs
	return invs[id]

func selected_slot_of(id: int) -> int:
	var smap: Dictionary = state.get("selected_slot", {})
	return int(smap.get(id, -1))

func sync_hand_from_slot(id: int) -> void:
	var inv := ensure_inventory(id)
	var idx := selected_slot_of(id)
	if idx >= 0 and idx < inv.size():
		var sl: Dictionary = inv[idx]
		if int(sl.get("count", 0)) > 0 and str(sl.get("item", "")) != "":
			hands[id] = str(sl.item)
			if bool(sl.get("special", false)):
				state.special_hands[id] = true
			else:
				state.special_hands.erase(id)
			return
	var smap: Dictionary = state.get("selected_slot", {})
	smap[id] = -1
	state.selected_slot = smap
	hands[id] = ""
	state.special_hands.erase(id)

func select_inventory_slot(id: int, slot_idx: int) -> void:
	var smap: Dictionary = state.get("selected_slot", {})
	if slot_idx < 0 or slot_idx >= INV_SLOTS:
		smap[id] = -1
		state.selected_slot = smap
		hands[id] = ""
		state.special_hands.erase(id)
		return
	var inv := ensure_inventory(id)
	if int(inv[slot_idx].get("count", 0)) <= 0:
		smap[id] = -1
		state.selected_slot = smap
		hands[id] = ""
		state.special_hands.erase(id)
		return
	smap[id] = slot_idx
	state.selected_slot = smap
	sync_hand_from_slot(id)

func has_space_for(id: int, item: String, special: bool = false) -> bool:
	if item.is_empty(): return true
	var inv := ensure_inventory(id)
	for sl: Dictionary in inv:
		if str(sl.get("item", "")) == item and bool(sl.get("special", false)) == special and int(sl.get("count", 0)) < MAX_STACK:
			return true
	for sl: Dictionary in inv:
		if int(sl.get("count", 0)) <= 0 or str(sl.get("item", "")) == "":
			return true
	return false

func add_item(id: int, item: String, special: bool = false, auto_select: bool = true) -> bool:
	if item.is_empty(): return false
	var inv := ensure_inventory(id)
	var chosen := -1
	for i in range(inv.size()):
		var sl: Dictionary = inv[i]
		if str(sl.get("item", "")) == item and bool(sl.get("special", false)) == special and int(sl.get("count", 0)) < MAX_STACK:
			sl.count = int(sl.count) + 1
			chosen = i
			break
	if chosen < 0:
		for i in range(inv.size()):
			var sl: Dictionary = inv[i]
			if int(sl.get("count", 0)) <= 0 or str(sl.get("item", "")) == "":
				sl.item = item
				sl.count = 1
				sl.special = special
				chosen = i
				break
	if chosen < 0:
		return false
	if auto_select:
		var cur_slot := selected_slot_of(id)
		var cur_hand: String = hands.get(id, "")
		if cur_hand.is_empty() or cur_slot == chosen or cur_slot < 0:
			select_inventory_slot(id, chosen)
		else:
			sync_hand_from_slot(id)
	return true

func take_active_item(id: int) -> bool:
	var hand: String = hands.get(id, "")
	if hand.is_empty(): return false
	var inv := ensure_inventory(id)
	var idx := selected_slot_of(id)
	if idx >= 0 and idx < inv.size():
		var sl: Dictionary = inv[idx]
		if str(sl.get("item", "")) == hand and int(sl.get("count", 0)) > 0:
			sl.count = int(sl.count) - 1
			if int(sl.count) <= 0:
				sl.item = ""
				sl.count = 0
				sl.special = false
				var next_same := -1
				for j in range(inv.size()):
					if str(inv[j].get("item", "")) == hand and int(inv[j].get("count", 0)) > 0:
						next_same = j
						break
				select_inventory_slot(id, next_same)
			else:
				sync_hand_from_slot(id)
			return true
	hands[id] = ""
	state.special_hands.erase(id)
	return true

func swap_inventory_slots(id: int, a: int, b: int) -> void:
	if a == b or a < 0 or b < 0 or a >= INV_SLOTS or b >= INV_SLOTS: return
	var inv := ensure_inventory(id)
	var sa: Dictionary = inv[a]
	var sb: Dictionary = inv[b]
	if str(sa.get("item", "")) != "" and str(sa.get("item", "")) == str(sb.get("item", "")) and bool(sa.get("special", false)) == bool(sb.get("special", false)):
		var space := MAX_STACK - int(sb.count)
		var move := mini(space, int(sa.count))
		if move > 0:
			sb.count = int(sb.count) + move
			sa.count = int(sa.count) - move
			if int(sa.count) <= 0:
				sa.item = ""; sa.count = 0; sa.special = false
			sync_hand_from_slot(id)
			return
	var tmp := sa.duplicate()
	inv[a] = sb.duplicate()
	inv[b] = tmp
	var sel := selected_slot_of(id)
	if sel == a: select_inventory_slot(id, b)
	elif sel == b: select_inventory_slot(id, a)
	else: sync_hand_from_slot(id)

func sort_inventory(id: int) -> void:
	var inv := ensure_inventory(id)
	var cur_item := ""
	var sel := selected_slot_of(id)
	if sel >= 0 and sel < inv.size():
		cur_item = str(inv[sel].get("item", ""))
	var merged: Array = []
	for sl: Dictionary in inv:
		if int(sl.get("count", 0)) <= 0 or str(sl.get("item", "")) == "": continue
		var rem := int(sl.count)
		for m: Dictionary in merged:
			if m.item == sl.item and bool(m.special) == bool(sl.special) and int(m.count) < MAX_STACK:
				var add := mini(MAX_STACK - int(m.count), rem)
				m.count = int(m.count) + add
				rem -= add
				if rem <= 0: break
		if rem > 0:
			merged.append({"item": str(sl.item), "count": rem, "special": bool(sl.special)})
	merged.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return str(x.item) < str(y.item))
	for i in range(INV_SLOTS):
		if i < merged.size():
			inv[i] = merged[i]
		else:
			inv[i] = {"item": "", "count": 0, "special": false}
	var new_sel := -1
	if cur_item != "":
		for i in range(INV_SLOTS):
			if str(inv[i].get("item", "")) == cur_item and int(inv[i].get("count", 0)) > 0:
				new_sel = i
				break
	select_inventory_slot(id, new_sel)

func drop_inventory_slot(id: int, slot_idx: int) -> String:
	if slot_idx < 0 or slot_idx >= INV_SLOTS: return ""
	var inv := ensure_inventory(id)
	var sl: Dictionary = inv[slot_idx]
	if int(sl.get("count", 0)) <= 0 or str(sl.get("item", "")) == "": return ""
	var dropped := str(sl.item)
	sl.count = int(sl.count) - 1
	if int(sl.count) <= 0:
		sl.item = ""; sl.count = 0; sl.special = false
	sync_hand_from_slot(id)
	return "Descartou 1× %s da mochila." % dropped

func consume_slot(id: int, slot_idx: int) -> String:
	if slot_idx < 0 or slot_idx >= INV_SLOTS: return ""
	var inv := ensure_inventory(id)
	var sl: Dictionary = inv[slot_idx]
	if int(sl.get("count", 0)) <= 0: return ""
	var item := str(sl.get("item", ""))
	if not (REMEDIES.has(item) or MEAL_VALUES.has(item) or RAW_FOODS.has(item)):
		return ""
	var prev_sel := selected_slot_of(id)
	select_inventory_slot(id, slot_idx)
	var msg := consume_hand(id)
	if prev_sel != slot_idx and prev_sel >= 0 and prev_sel < inv.size() and int(inv[prev_sel].get("count", 0)) > 0:
		select_inventory_slot(id, prev_sel)
	return msg

func inventory_count(id: int, item: String = "") -> int:
	var total := 0
	for sl: Dictionary in ensure_inventory(id):
		if int(sl.get("count", 0)) > 0 and (item.is_empty() or str(sl.get("item", "")) == item):
			total += int(sl.count)
	return total

func active_stack_count(id: int) -> int:
	var idx := selected_slot_of(id)
	var inv := ensure_inventory(id)
	if idx >= 0 and idx < inv.size() and str(inv[idx].get("item", "")) == hands.get(id, ""):
		return int(inv[idx].get("count", 0))
	return 1 if not hands.get(id, "").is_empty() else 0

func carousel_entries(id: int) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for ti in range(TOOL_NAMES.size()):
		if has_tool(ti):
			entries.append({"kind": "tool", "tool_id": ti, "icon": TOOL_ICONS[ti], "count": 0, "special": false, "name": TOOL_NAMES[ti]})
	var inv := ensure_inventory(id)
	for si in range(inv.size()):
		var sl: Dictionary = inv[si]
		if int(sl.get("count", 0)) > 0 and str(sl.get("item", "")) != "":
			var nm := str(sl.item)
			entries.append({"kind": "slot", "slot": si, "item": nm, "icon": ICON.get(nm, "basket"), "count": int(sl.count), "special": bool(sl.special), "name": nm})
	return entries


func has_tool(tool_idx: int) -> bool:
	if tool_idx == 0:
		return true
	var ut: Array = state.get("unlocked_tools", [0])
	return ut.has(tool_idx)

func unlock_tool(tool_idx: int) -> void:
	var ut: Array = state.get("unlocked_tools", [0])
	if not ut.has(tool_idx):
		ut.append(tool_idx)
		state.unlocked_tools = ut

func station_built(key: String) -> bool:
	if key == "storage" and int(state.get("shelter_stage", 0)) >= 1:
		return true
	if BUILD_COSTS.has(key):
		var cur := int(state.get("built_stations", {}).get(key, 0))
		return cur >= int(BUILD_COSTS[key][1])
	if key == "mix":
		return int(state.get("shelter_stage", 0)) >= 1
	if key in ["stove", "pan"]:
		return int(state.get("shelter_stage", 0)) >= 2
	return true

func station_stake_visible(key: String) -> bool:
	if BUILD_COSTS.has(key):
		return bool(state.get("book_found", false)) and int(state.get("shelter_stage", 0)) >= 1
	return true

func campfire_built(fire_key: String = "campfire") -> bool:
	var cf: Dictionary = state.campfires.get(fire_key, {})
	return bool(cf.get("built", false))

func life_stage() -> int:
	return clampi(int(state.get("age_stage", 0)), 0, LIFE_STAGES.size() - 1)

func life_stage_name() -> String:
	return LIFE_STAGES[life_stage()]

func life_scale() -> float:
	return LIFE_SCALES[life_stage()]

func max_hp() -> int:
	return LIFE_MAX_HP[life_stage()]

func max_stamina() -> int:
	return LIFE_MAX_STAMINA[life_stage()]

func hunt_level() -> int:
	var xp := int(state.get("hunt_xp", 0))
	if xp >= 18: return 3
	if xp >= 7: return 2
	return 1

func fish_level() -> int:
	var xp := int(state.get("fish_xp", 0))
	if xp >= 16: return 3
	if xp >= 6: return 2
	return 1

func water_capacity() -> int:
	if not has_tool(1):
		return 0
	return 3 + int(state.get("shelter_stage", 0))

func is_poisoned(id: int) -> bool:
	return float(ensure_peer(id).get("poison", 0.0)) > 0.0

func is_wounded(id: int) -> bool:
	return float(ensure_peer(id).get("wound", 0.0)) > 0.0

func unwell(id: int) -> bool:
	var v := ensure_peer(id)
	return float(v.get("poison", 0.0)) > 0.0 or float(v.get("wound", 0.0)) > 0.0 or float(v.get("hunger", 100.0)) < 20.0

func sore(id: int) -> bool:
	var v := ensure_peer(id)
	return float(v.get("stamina", 80.0)) < 15.0 or float(v.get("wound", 0.0)) > 0.0

func discover(entry: String) -> void:
	if entry.is_empty(): return
	if not state.book.has(entry):
		state.book.append(entry)
		state.lore_xp = int(state.get("lore_xp", 0)) + 2
		_check_growth_milestone()

func _check_growth_milestone() -> int:
	var day := Weather.day_index(state.time)
	var shelter := int(state.get("shelter_stage", 0))
	var lore := int(state.book.size())
	var current := life_stage()
	var target_stage := current
	if current == 0 and bool(state.get("book_found", false)) and day >= 3 and shelter >= 1:
		target_stage = 1
	if target_stage <= 1 and current <= 1 and day >= 7 and shelter >= 2 and lore >= 6:
		target_stage = 2
	if target_stage <= 2 and current <= 2 and day >= 12 and shelter >= 3 and lore >= 10:
		target_stage = 3
	if target_stage > current:
		state.age_stage = target_stage
		for pid: Variant in state.vitals:
			var v: Dictionary = state.vitals[pid]
			v.hp = float(max_hp())
			v.stamina = float(max_stamina())
	return target_stage

func campfire_lit(fire_key: String = "campfire") -> bool:
	var cf: Dictionary = state.campfires.get(fire_key, {})
	return bool(cf.get("built", false)) and bool(cf.get("lit", false)) and float(cf.get("fuel", 0.0)) > 0.0

func near_any_lit_fire(pos: Vector2, anchors: Dictionary, radius: float = 175.0) -> bool:
	for fk: String in state.campfires:
		if campfire_lit(fk) and anchors.has(fk) and pos.distance_to(anchors[fk]) <= radius:
			return true
	return false

func apply_hazard_hit(id: int, species: String) -> String:
	var v := ensure_peer(id)
	discover(species)
	if species in ["Jararaca", "Lacraia"]:
		var dmg := 16.0 if species == "Jararaca" else 11.0
		v.hp = maxf(0.0, float(v.hp) - dmg)
		v.poison = minf(60.0, float(v.poison) + (28.0 if species == "Jararaca" else 18.0))
		if float(v.hp) <= 0.0:
			return trigger_faint(id, true)
		return "Picada de %s! Veneno ativo — tome chá antiveneno ou procure o Pajé!" % species.to_lower()
	else:
		var dmg := 26.0 if life_stage() == 0 else 18.0
		v.hp = maxf(0.0, float(v.hp) - dmg)
		v.wound = minf(45.0, float(v.wound) + 22.0)
		if float(v.hp) <= 0.0:
			return trigger_faint(id, false)
		return "Ataque de %s! Você sofreu ferimento — fuja para a fogueira ou abrigo!" % species.to_lower()

func trigger_faint(id: int, by_poison: bool = false, by_hunger: bool = false) -> String:
	var day := Weather.day_index(state.time)
	var next_morning := Weather.time_at(day, Weather.DAY_START_MINUTE)
	if next_morning <= state.time:
		next_morning = Weather.time_at(day + 1, Weather.DAY_START_MINUTE)
	var pre := ensure_peer(id)
	pre.hunger = maxf(45.0, float(pre.hunger))
	pre.hp = maxf(float(pre.hp), float(max_hp()) * 0.65)
	if next_morning > state.time:
		tick(next_morning - state.time, [], false)
	var v := ensure_peer(id)
	v.hp = float(max_hp()) * 0.65
	v.hunger = maxf(45.0, float(v.hunger))
	v.stamina = float(max_stamina()) * 0.75
	v.poison = 0.0
	v.wound = 0.0
	take_active_item(id)
	if by_hunger:
		return "Você desmaiou de fome e despertou no abrigo ao amanhecer · perdeu o que carregava."
	if by_poison:
		return "Você desmaiou pelo veneno e foi socorrido pelo Pajé ao amanhecer."
	return "Exausto e ferido, você despertou no abrigo ao amanhecer."

func consume_hand(id: int) -> String:
	var hand: String = hands.get(id, "")
	if hand.is_empty() or not (REMEDIES.has(hand) or MEAL_VALUES.has(hand) or RAW_FOODS.has(hand)):
		var inv := ensure_inventory(id)
		var found_idx := -1
		for si in range(inv.size()):
			var sl: Dictionary = inv[si]
			var nm := str(sl.get("item", ""))
			if int(sl.get("count", 0)) > 0 and (REMEDIES.has(nm) or MEAL_VALUES.has(nm) or RAW_FOODS.has(nm)):
				found_idx = si
				break
		if found_idx < 0:
			return ""
		return consume_slot(id, found_idx)
	var v := ensure_peer(id)
	var is_sp := bool(state.special_hands.get(id, false))
	var mult := 1.25 if is_sp else 1.0
	if life_stage() == 3:
		mult *= 1.2
	if REMEDIES.has(hand):
		var rem: Dictionary = REMEDIES[hand]
		if bool(rem.get("cure_poison", false)): v.poison = 0.0
		if bool(rem.get("cure_wound", false)): v.wound = 0.0
		v.hp = minf(float(max_hp()), float(v.hp) + float(rem.get("heal", 15)) * mult)
		v.stamina = minf(float(max_stamina()), float(v.stamina) + float(rem.get("stamina", 15)) * mult)
		take_active_item(id)
		return "Você usou %s · saúde e vigor restaurados!" % hand.to_lower()
	if MEAL_VALUES.has(hand):
		var vals: Array = MEAL_VALUES[hand]
		v.hunger = minf(100.0, float(v.hunger) + float(vals[0]) * mult)
		v.stamina = minf(float(max_stamina()), float(v.stamina) + float(vals[1]) * mult)
		v.hp = minf(float(max_hp()), float(v.hp) + float(vals[2]) * mult)
		take_active_item(id)
		state["meals_eaten"] = int(state.get("meals_eaten", 0)) + 1
		return "Você comeu %s · nutrição e forças renovadas!" % hand
	if RAW_FOODS.has(hand):
		var rvals: Array = RAW_FOODS[hand]
		v.hunger = minf(100.0, float(v.hunger) + float(rvals[0]))
		v.stamina = minf(float(max_stamina()), float(v.stamina) + float(rvals[1]))
		take_active_item(id)
		state["meals_eaten"] = int(state.get("meals_eaten", 0)) + 1
		return "Você comeu %s fresco da mata." % hand.to_lower()
	return ""

func spend_stamina(id: int, cost: float) -> void:
	var v := ensure_peer(id)
	v.stamina = maxf(0.0, float(v.stamina) - cost)

func crop_season_ok(crop_idx: int, at_time: float = -1.0) -> bool:
	var t: float = state.time if at_time < 0.0 else at_time
	var season := Weather.season_index(t)
	return season in CROP_SEASONS[clampi(crop_idx, 0, CROPS.size() - 1)]

func plot_unlocked(index: int) -> bool:
	if index < 0 or index >= state.plots.size(): return false
	if not has_tool(2):
		return false
	if index < 4: return true
	return int(state.get("shelter_stage", 0)) >= 1

func plot_growth_stage(p: Dictionary) -> int:
	var stage := int(p.stage)
	if stage < 3: return 0
	if stage >= 4: return 4
	var dur := float(GROW[clampi(int(p.crop), 0, CROPS.size() - 1)])
	if bool(p.get("fertilized", false)): dur *= 0.6
	var remaining := maxf(0.0, float(p.ready) - state.time)
	var progress := clampf(1.0 - remaining / maxf(dur, 1.0), 0.0, 1.0)
	if progress < 0.34: return 1
	if progress < 0.67: return 2
	return 3

func tick(delta: float, warm_peers: Array = [], allow_faint: bool = true) -> Array:
	var events: Array = []
	var prev_day := int(state.get("last_day", Weather.day_index(state.time)))
	var raining_now := Weather.raining(state.time)
	var rain_at: float = state.time + Weather.seconds_until_rain(state.time)
	state.time += delta
	if allow_faint:
		state.playtime = float(state.get("playtime", 0.0)) + minf(delta, 5.0)

	for fk: String in state.campfires:
		var cf: Dictionary = state.campfires[fk]
		if not bool(cf.get("built", false)) or not bool(cf.get("lit", false)): continue
		var sheltered := (fk == "campfire" and int(state.get("shelter_stage", 0)) >= 1)
		if raining_now and not sheltered and not bool(cf.get("resin", false)):
			cf.lit = false
			cf.fuel = maxf(0.0, float(cf.fuel) * 0.5)
			continue
		cf.fuel = maxf(0.0, float(cf.fuel) - delta)
		if float(cf.fuel) <= 0.0:
			cf.lit = false
			cf.resin = false

	for p: Dictionary in state.plots:
		if p.stage == 2 and state.time >= rain_at:
			if crop_season_ok(int(p.crop), rain_at):
				p.stage = 3
				p.ready = rain_at + GROW[int(p.crop)]
			else:
				p.stage = 0
		if p.stage == 3 and state.time >= p.ready:
			p.stage = 4

	var metab_dt := minf(delta, 45.0)
	var hunger_rate := 0.12 if life_stage() == 0 else 0.15
	for pid: Variant in state.vitals.keys():
		var v: Dictionary = state.vitals[pid]
		v.hunger = maxf(0.0, float(v.hunger) - metab_dt * hunger_rate)
		var near_fire: bool = warm_peers.has(pid)
		var stam_regen := (5.5 if near_fire else 2.2) * (0.5 if float(v.wound) > 0.0 else 1.0)
		v.stamina = minf(float(max_stamina()), float(v.stamina) + metab_dt * stam_regen)
		if float(v.poison) > 0.0:
			var pd := minf(float(v.poison), metab_dt * 1.2)
			v.poison = maxf(0.0, float(v.poison) - pd)
			v.hp = maxf(1.0, float(v.hp) - pd * 0.85)
		if float(v.wound) > 0.0:
			v.wound = maxf(0.0, float(v.wound) - metab_dt * 0.35)
		if float(v.hunger) <= 0.0:
			v.hp = maxf(1.0, float(v.hp) - metab_dt * 0.6)
			if allow_faint and float(v.hp) <= 1.0:
				events.append(pid)
		elif float(v.hunger) >= 65.0 and float(v.poison) <= 0.0:
			v.hp = minf(float(max_hp()), float(v.hp) + metab_dt * (1.4 if near_fire else 0.5))

	var new_day := Weather.day_index(state.time)
	if new_day > prev_day:
		state.last_day = new_day
		_check_growth_milestone()

	var out: Array = []
	for fainted: Variant in events:
		out.append({"peer": fainted, "message": trigger_faint(int(fainted), false, true)})
	return out

func _add_special_storage(item_name: String) -> void:
	var smap: Dictionary = state.get("special_storage", {})
	smap[item_name] = int(smap.get(item_name, 0)) + 1
	state.special_storage = smap

func _pop_special_storage(item_name: String) -> bool:
	var smap: Dictionary = state.get("special_storage", {})
	var count := int(smap.get(item_name, 0))
	if count <= 0: return false
	if count == 1: smap.erase(item_name)
	else: smap[item_name] = count - 1
	state.special_storage = smap
	return true

func release(id: int) -> void:
	var inv := ensure_inventory(id)
	var dumped := false
	for sl: Dictionary in inv:
		var cnt := int(sl.get("count", 0))
		var nm := str(sl.get("item", ""))
		if cnt > 0 and nm != "":
			dumped = true
			for _c in range(cnt):
				state.storage.append(nm)
				if bool(sl.get("special", false)):
					_add_special_storage(nm)
	if not dumped:
		var hand: String = hands.get(id, "")
		if hand != "":
			state.storage.append(hand)
			if bool(state.special_hands.get(id, false)):
				_add_special_storage(hand)
	state.inventories.erase(id)
	state.selected_slot.erase(id)
	hands.erase(id)
	state.special_hands.erase(id)

func take_from_storage(id: int, item_name: String) -> String:
	var idx: int = state.storage.rfind(item_name)
	if idx < 0: return ""
	var is_sp := int(state.get("special_storage", {}).get(item_name, 0)) > 0
	if not has_space_for(id, item_name, is_sp): return ""
	state.storage.remove_at(idx)
	var popped_sp := _pop_special_storage(item_name)
	add_item(id, item_name, popped_sp, true)
	return ("%s ★ guardado na mochila." if popped_sp else "%s guardado na mochila.") % item_name

func can_tend(target: String) -> bool:
	if not state.jobs.has(target): return false
	var job: Dictionary = state.jobs[target]
	if bool(job.get("tended", false)) or state.time >= float(job.ready): return false
	var duration := maxf(float(job.get("duration", 4.0)), 1.0)
	var progress: float = 1.0 - (float(job.ready) - state.time) / duration
	return progress >= 0.25 and progress <= 0.94

func _pick_fish(special: bool) -> String:
	var lvl := fish_level()
	var cheia := Weather.season_index(state.time) == 0
	var roll := (int(state.get("fish_xp", 0)) + int(state.time)) % 10
	if special and (lvl >= 2 or cheia or roll >= 6):
		return "Pirarucu"
	if lvl >= 2 or roll >= 5:
		return "Tambaqui"
	if roll >= 3:
		return "Tucunaré"
	return "Piranha"

func blend_key(first: String, second: String) -> String:
	var ingredients := [first, second]
	ingredients.sort()
	return "|".join(ingredients)

func _handle_craft_bench(id: int) -> String:
	if not bool(state.get("book_found", false)):
		return ""
	var st := int(state.get("tool_craft_stage", 0))
	if st >= TOOL_CRAFT_STEPS.size():
		return ""
	var hand: String = hands.get(id, "")
	if hand not in ["Lenha", "Material de abrigo", "Resina de breu"]:
		return ""
	var step_cfg: Dictionary = TOOL_CRAFT_STEPS[st]
	var gain := 2 if hand in ["Material de abrigo", "Resina de breu"] else 1
	take_active_item(id)
	spend_stamina(id, 7.0)
	var prog := int(state.get("tool_craft_progress", 0)) + gain
	var needed := int(step_cfg.cost)
	if prog >= needed:
		for t_idx: int in step_cfg.unlocks:
			unlock_tool(t_idx)
			if t_idx == 1:
				state.water = maxi(1, int(state.water))
		state.tool_craft_stage = st + 1
		state.tool_craft_progress = 0
		return "Ferramenta construída: %s!" % str(step_cfg.name)
	state.tool_craft_progress = prog
	return "Construindo %s (%d/%d recursos aplicados)." % [str(step_cfg.name), prog, needed]

func _handle_station_build(id: int, target: String) -> String:
	if not bool(state.get("book_found", false)):
		return ""
	var hand: String = hands.get(id, "")
	if target == "oven":
		if hand != "Argila":
			return ""
	elif hand not in ["Lenha", "Material de abrigo"]:
		return ""
	var cfg: Array = BUILD_COSTS[target]
	var gain := 1 if target == "oven" else (2 if hand == "Material de abrigo" else 1)
	take_active_item(id)
	spend_stamina(id, 6.0)
	var bmap: Dictionary = state.get("built_stations", {})
	var cur := int(bmap.get(target, 0)) + gain
	bmap[target] = cur
	state.built_stations = bmap
	if cur >= int(cfg[1]):
		return "Construído no acampamento: %s!" % str(cfg[0])
	return "Construindo %s (%d/%d materiais)." % [str(cfg[0]), cur, int(cfg[1])]

func _handle_campfire(id: int, fire_key: String) -> String:
	var cf: Dictionary = state.campfires[fire_key]
	var hand: String = hands.get(id, "")
	var sheltered := (fire_key == "campfire" and int(state.get("shelter_stage", 0)) >= 1)

	# 0. Must build campfire first if unbuilt!
	if not bool(cf.get("built", false)):
		if hand not in ["Lenha", "Material de abrigo"]:
			return ""
		take_active_item(id)
		spend_stamina(id, 5.0)
		cf.built = true
		cf.lit = false
		cf.fuel = 0.0
		return "Fogueira construída! Traga mais Lenha ou Resina de breu para acendê-la."

	# 1. If a cooking job is on this campfire
	if state.jobs.has(fire_key):
		var job: Dictionary = state.jobs[fire_key]
		if state.time < float(job.ready):
			if can_tend(fire_key):
				job.tended = true
				job.ready = maxf(state.time + 0.5, float(job.ready) - 1.4)
				return "No ponto na brasa! %s ficará especial ★" % job.product
			return ""
		var prod := str(job.product)
		var is_sp := bool(job.get("tended", false)) or bool(job.get("special_in", false)) or life_stage() == 3
		if not has_space_for(id, prod, is_sp): return ""
		add_item(id, prod, is_sp, true)
		discover(prod)
		state.jobs.erase(fire_key)
		return ("%s especial na brasa! ★" if is_sp else "%s pronto na fogueira.") % prod

	# 2. Add breu resin to waterproof fire
	if hand == "Resina de breu":
		take_active_item(id)
		cf.lit = true
		cf.resin = true
		state["first_fire_lit"] = true
		cf.fuel = minf(240.0, float(cf.fuel) + 110.0)
		return "Resina de breu acesa! Fogueira protegida contra a chuva."

	# 3. Light or stoke with firewood
	if hand == "Lenha":
		if Weather.raining(state.time) and not sheltered and not bool(cf.get("resin", false)) and not bool(cf.get("lit", false)):
			return "Chuva forte! Use Resina de breu ou restaure o telhado do abrigo para acender."
		take_active_item(id)
		var was_lit := bool(cf.get("lit", false))
		cf.lit = true
		state["first_fire_lit"] = true
		cf.fuel = minf(240.0, float(cf.fuel) + 95.0)
		return "Lenha adicionada à fogueira." if was_lit else "Fogueira acesa! Luz, calor e brasa prontos."

	# 4. Cook campfire recipe when lit
	if campfire_lit(fire_key) and recipes["campfire"].has(hand):
		var rec: Array = recipes["campfire"][hand]
		var prep := float(rec[1])
		state.jobs[fire_key] = {
			"product": rec[0],
			"ready": state.time + prep,
			"duration": prep,
			"tended": false,
			"special_in": bool(state.special_hands.get(id, false))
		}
		take_active_item(id)
		return "Assando %s na fogueira..." % str(rec[0]).to_lower()

	# 5. Warm up / rest by lit fire with empty hands
	if campfire_lit(fire_key) and hand.is_empty():
		var v := ensure_peer(id)
		v.stamina = minf(float(max_stamina()), float(v.stamina) + 25.0)
		return "Você se aqueceu junto à fogueira · fôlego recuperado."

	return ""

func act(id: int, target: String, tool: int = 0, seed_type: int = -1) -> String:
	ensure_peer(id)
	var hand: String = hands.get(id, "")

	# Forest Book discovery inside abandoned cabin
	if target == "forest_book":
		if not bool(state.get("book_found", false)):
			state.book_found = true
			for entry in ["Mandioca", "Açaí", "Copaíba", "Jararaca"]:
				discover(entry)
			var prev_age := life_stage()
			_check_growth_milestone()
			if life_stage() > prev_age:
				return "Você encontrou o Livro da Floresta e deu o primeiro passo para crescer (%s)!" % life_stage_name()
			return "Você encontrou o Livro da Floresta! Saia para colher frutos, fazer sua fogueira e sobreviver."
		return "Livro da Floresta · progresso salvo e saberes revisados."

	# Tool crafting stump
	if target == "craft_bench":
		return _handle_craft_bench(id)

	# Unbuilt outdoor survival stations must be constructed physically first
	if BUILD_COSTS.has(target) and not station_built(target):
		return _handle_station_build(id, target)

	# Shelter restoration (physical workbench/beam by the cabin)
	if target == "shelter_work":
		var st := int(state.get("shelter_stage", 0))
		if st >= SHELTER_COSTS.size():
			return ""
		if hand != "Material de abrigo" and hand != "Lenha":
			return ""
		var gain := 2 if hand == "Material de abrigo" else 1
		take_active_item(id)
		spend_stamina(id, 10.0)
		state.shelter_progress = int(state.get("shelter_progress", 0)) + gain
		var needed: int = SHELTER_COSTS[st]
		if int(state.shelter_progress) >= needed:
			state.shelter_stage = st + 1
			state.shelter_progress = 0
			var prev_age := life_stage()
			_check_growth_milestone()
			var age_note := (" · Você cresceu para %s!" % life_stage_name()) if life_stage() > prev_age else ""
			return "Abrigo evoluído: %s!%s" % [SHELTER_STAGES[int(state.shelter_stage)], age_note]
		return "Reforma do abrigo: %d/%d materiais aplicados." % [int(state.shelter_progress), needed]

	# Campfires (main shelter + forest camps)
	if state.campfires.has(target):
		return _handle_campfire(id, target)

	# Indigenous Village — Pajé & Villagers
	if target == "healer":
		var v := ensure_peer(id)
		if hand in HERBS or hand == "Ervas de cura":
			discover(hand)
			take_active_item(id)
			state.shaman_heals = int(state.get("shaman_heals", 0)) + 1
			state.lore_xp = int(state.get("lore_xp", 0)) + 3
			var had_affliction := float(v.poison) > 0.0 or float(v.wound) > 0.0 or float(v.hp) < float(max_hp())
			v.poison = 0.0
			v.wound = 0.0
			v.hp = float(max_hp())
			v.stamina = float(max_stamina())
			_check_growth_milestone()
			if had_affliction:
				return "Pajé Raoni · Com %s preparei a cura espiritual e física. Veneno e feridas cessaram!" % hand.to_lower()
			add_item(id, "Antídoto da floresta", false, true)
			discover("Antídoto da floresta")
			return "Pajé Raoni · Recebi sua %s e entreguei um Antídoto da Floresta para suas expedições!" % hand.to_lower()
		if float(v.poison) > 0.0 or float(v.wound) > 0.0 or float(v.hp) < float(max_hp()):
			v.poison = 0.0
			v.wound = 0.0
			v.hp = maxf(float(v.hp), float(max_hp()) * 0.85)
			v.stamina = maxf(float(v.stamina), float(max_stamina()) * 0.65)
			return "Pajé Raoni · Tratei suas aflições e restaurei suas forças. Quando puder, traga ervas da mata para a aldeia."
		return "Pajé Raoni · A floresta ensina quem sabe ouvir. Traga copaíba, andiroba, jambu ou pariri para prepararmos curas."

	if target == "elder":
		return "Anciã Yara · Na Cheia as chuvas apagam o fogo aberto: construa sua fogueira, proteja com breu-branco e erga um telhado firme."

	if target == "hunter_npc":
		if not has_tool(4):
			return "Caçador Cauã · Você ainda não tem um arco! Reúna madeira, fibra e resina de breu no Tronco de Criação do seu abrigo para construir seu Arco Indígena."
		if life_stage() == 0 and int(state.get("hunt_xp", 0)) < 3:
			return "Caçador Cauã · Enquanto criança, não enfrente a onça! Use a luz da fogueira e treine seu arco nas cutias e mutuns da mata."
		return "Caçador Cauã · Seu nível de caça é %d. Equipe o Arco [5] e dispare com firmeza para obter carne de caça." % hunt_level()

	if target == "craftsman":
		var trades: Dictionary = VILLAGE_TRADES["craftsman"]
		if trades.has(hand):
			var reward: String = trades[hand]
			take_active_item(id)
			add_item(id, reward, false, true)
			discover(reward)
			return "Artesão Iuri · Bela comida! Troquei seu preparo por %s." % reward.to_lower()
		return "Artesão Iuri · Traga peixe moqueado, beiju, tigela de açaí ou castanha torrada para trocarmos por materiais de abrigo e resina."

	# Water stream source (igarapé)
	if target == "stream_water":
		if not has_tool(1) or tool != 1 or int(state.water) >= water_capacity(): return ""
		state.water = water_capacity()
		return "Cabaça abastecida nas águas limpas do igarapé."

	# Fishing on the igarapé
	if target == "pier":
		if not has_tool(3) or tool != 3: return ""
		if state.jobs.has("pier"):
			var job: Dictionary = state.jobs["pier"]
			if state.time < float(job.ready):
				if can_tend("pier"):
					job.tended = true
					job.ready = maxf(state.time + 0.4, float(job.ready) - 1.2)
					job.product = _pick_fish(true)
					return "Fisgada forte no igarapé! Puxe agora ★"
				return ""
			var caught := str(job.product)
			var is_sp := bool(job.get("tended", false)) or caught == "Pirarucu"
			if not has_space_for(id, caught, is_sp): return ""
			add_item(id, caught, is_sp, true)
			discover(caught)
			state.jobs.erase("pier")
			state.fish_xp = int(state.get("fish_xp", 0)) + (3 if is_sp else 1)
			spend_stamina(id, 6.0)
			return ("Captura amazônica ★: %s!" if is_sp else "Pescou %s no igarapé!") % caught
		if not has_space_for(id, "Piranha"): return ""
		var dur := maxf(2.0, 4.0 - 0.55 * float(fish_level() - 1))
		state.jobs["pier"] = {"product": _pick_fish(false), "ready": state.time + dur, "duration": dur, "tended": false}
		return "Linha lançada no igarapé..."

	# Biodiversity groves (Açaí, Castanha, Cupuaçu, Guaraná)
	var grove_root := target.get_slice("/", 0)
	if GROVES.has(grove_root):
		var fruit: String = GROVES[grove_root]
		var sp_fruit := life_stage() == 3
		if not has_space_for(id, fruit, sp_fruit) or state.time < float(state.groves.get(target, 0.0)): return ""
		add_item(id, fruit, sp_fruit, true)
		state.groves[target] = state.time + float(GROVE_INTERVAL[grove_root])
		discover(fruit)
		spend_stamina(id, 4.0)
		return "%s colhido na floresta (×%d)." % [fruit, inventory_count(id, fruit)]

	# Firewood, shelter materials, and breu resin
	if WOOD_SPOTS.has(target):
		var mat: String = WOOD_SPOTS[target]
		if not has_space_for(id, mat) or state.time < float(state.woods.get(target, 0.0)): return ""
		add_item(id, mat, false, true)
		state.woods[target] = state.time + WOOD_INTERVAL
		discover(mat)
		spend_stamina(id, 5.0)
		return "%s recolhido (×%d)." % [mat, inventory_count(id, mat)]

	# Medicinal herbs
	if HERB_SPOTS.has(target):
		var herb: String = HERB_SPOTS[target]
		var sp_herb := life_stage() == 3
		if not has_space_for(id, herb, sp_herb) or state.time < float(state.herbs.get(target, 0.0)): return ""
		add_item(id, herb, sp_herb, true)
		state.herbs[target] = state.time + HERB_INTERVAL
		discover(herb)
		return "%s colhida na mata (×%d)." % [herb, inventory_count(id, herb)]

	# Composting (built station)
	if target == "compost":
		if not station_built("compost"): return ""
		if state.jobs.has("compost"):
			var cjob: Dictionary = state.jobs["compost"]
			if state.time < float(cjob.ready) or not has_space_for(id, "Adubo"): return ""
			add_item(id, "Adubo", false, true)
			state.jobs.erase("compost")
			return "Adubo orgânico pronto!"
		var organic := hand == "Mistura desandada" or hand in CROPS or hand in HERBS or hand in GROVES.values()
		if organic:
			take_active_item(id)
			state.jobs["compost"] = {"product": "Adubo", "ready": state.time + COMPOST_TIME, "duration": COMPOST_TIME, "tended": false}
			return "Compostagem iniciada na mata."
		return ""

	# Agroforestry roçado plots (direct planting with Mudas nativas — sem enxada agrícola!)
	if target.begins_with("plot"):
		var index := target.trim_prefix("plot").to_int()
		if not plot_unlocked(index): return ""
		var p: Dictionary = state.plots[index]
		if hand == "Adubo" and (p.stage == 2 or p.stage == 3):
			take_active_item(id)
			p.fertilized = true
			if p.stage == 3:
				p.stage = 4
				return "Adubo aplicado · raiz pronta para colher!"
			return "Terra adubada!"
		match int(p.stage):
			0, 1:
				if not has_tool(2) or tool != 2: return ""
				var chosen := seed_type if seed_type >= 0 and seed_type < CROPS.size() else int(p.crop)
				if not crop_season_ok(chosen):
					p.stage = 0
					p.erase("fertilized")
					return "Estação inadequada! %s não vinga na %s." % [CROPS[chosen], Weather.season_name(state.time)]
				p.crop = chosen
				p.stage = 2
				spend_stamina(id, 4.0)
				return "Mudas de %s plantadas na mata." % CROPS[chosen].to_lower()
			2:
				if not has_tool(1) or tool != 1 or int(state.water) <= 0: return ""
				state.water = int(state.water) - 1
				if not crop_season_ok(int(p.crop)):
					p.stage = 0
					return ""
				p.stage = 3
				var dur := float(GROW[int(p.crop)]) * (0.6 if bool(p.get("fertilized", false)) else 1.0)
				p.ready = state.time + dur
				return "Roçado regado."
			4:
				var harvested: String = CROPS[int(p.crop)]
				if tool != 0 or not has_space_for(id, harvested): return ""
				add_item(id, harvested, false, true)
				p.stage = 0
				p.erase("fertilized")
				discover(harvested)
				spend_stamina(id, 4.0)
				return "%s colhida no roçado." % harvested
		return ""

	# Processing & Cooking Stations
	if recipes.has(target) and target != "campfire":
		if not station_built(target):
			return ""
		if state.jobs.has(target):
			var job: Dictionary = state.jobs[target]
			if state.time < float(job.ready):
				if can_tend(target):
					job.tended = true
					job.ready = maxf(state.time + 0.5, float(job.ready) - 1.4)
					return "No ponto! %s ficará especial ★" % job.product
				return ""
			var prod_st := str(job.product)
			var is_sp := bool(job.get("tended", false)) or bool(job.get("special_in", false)) or life_stage() == 3
			if not has_space_for(id, prod_st, is_sp): return ""
			add_item(id, prod_st, is_sp, true)
			discover(prod_st)
			state.jobs.erase(target)
			return ("%s especial pronto! ★" if is_sp else "%s pronto.") % prod_st
		if not recipes[target].has(hand): return ""
		var recipe: Array = recipes[target][hand]
		var prep_time := float(recipe[1]) * (0.8 if int(state.get("shelter_stage", 0)) >= 3 else 1.0)
		state.jobs[target] = {
			"product": recipe[0],
			"ready": state.time + prep_time,
			"duration": prep_time,
			"tended": false,
			"special_in": bool(state.special_hands.get(id, false))
		}
		take_active_item(id)
		return "Preparo artesanal iniciado."

	match target:
		"mix":
			if not station_built("mix"): return ""
			var first: String = state.bowl
			if first == "" and hand != "":
				state.bowl = hand
				take_active_item(id)
				return "Ingrediente apoiado na cuia."
			if first != "" and hand == "":
				if not has_space_for(id, first): return ""
				add_item(id, first, false, true)
				state.bowl = ""
				return "Ingrediente retirado da cuia."
			var pair := blend_key(first, hand)
			if BLENDS.has(pair):
				var blended: String = BLENDS[pair]
				take_active_item(id)
				add_item(id, blended, false, true)
				state.bowl = ""
				discover(blended)
				return "Mistura amazônica pronta: %s." % blended
			if first != "" and hand != "":
				state.bowl = ""
				take_active_item(id)
				add_item(id, "Mistura desandada", false, true)
				return "Combinação incompatível! A mistura desandou."
		"table":
			if not hand.is_empty():
				return consume_hand(id)
		"storage":
			if not station_built("storage"): return ""
			if not hand.is_empty():
				var was_sp := bool(state.special_hands.get(id, false))
				state.storage.append(hand)
				if was_sp:
					_add_special_storage(hand)
				take_active_item(id)
				return "Guardado no cesto-baú do abrigo."
			if not state.storage.is_empty():
				var popped: String = state.storage[-1]
				var is_sp := int(state.get("special_storage", {}).get(popped, 0)) > 0
				if not has_space_for(id, popped, is_sp): return ""
				state.storage.pop_back()
				add_item(id, popped, _pop_special_storage(popped), true)
				return "Retirado do abrigo."
		"bed":
			var day := Weather.day_index(state.time)
			var next_morning := Weather.time_at(day, Weather.DAY_START_MINUTE)
			if next_morning <= state.time:
				next_morning = Weather.time_at(day + 1, Weather.DAY_START_MINUTE)
			if next_morning > state.time:
				tick(next_morning - state.time, [], false)
			var v := ensure_peer(id)
			var shelter := int(state.get("shelter_stage", 0))
			var rest_ratio := 0.75 if (shelter == 0 and Weather.raining(state.time)) else 1.0
			v.hp = maxf(float(v.hp), float(max_hp()) * rest_ratio)
			v.stamina = float(max_stamina()) * rest_ratio
			v.wound = maxf(0.0, float(v.wound) - 20.0)
			var prev_age := life_stage()
			_check_growth_milestone()
			if life_stage() > prev_age:
				return "Novo amanhecer na Amazônia · Você amadureceu para a fase %s!" % life_stage_name()
			return "Bom dia! Você descansou na rede até o amanhecer."
	return ""

func required_tool(target: String) -> int:
	if target == "stream_water": return 1
	if target == "pier": return 3
	if not target.begins_with("plot"): return -1
	var index := target.trim_prefix("plot").to_int()
	if index < 0 or index >= state.plots.size(): return -1
	var stage: int = state.plots[index].stage
	return [2, 2, 1, -1, 0][stage]

func unavailable_reason(id: int, target: String, _tool: int) -> String:
	var hand: String = hands.get(id, "")
	if target == "craft_bench":
		if not bool(state.get("book_found", false)):
			return "Tronco de Criação · encontre primeiro o Livro da Floresta na casa abandonada"
		var tc_st := int(state.get("tool_craft_stage", 0))
		if tc_st >= TOOL_CRAFT_STEPS.size():
			return "Todas as ferramentas de sobrevivência já foram construídas"
		var next_step: Dictionary = TOOL_CRAFT_STEPS[tc_st]
		if hand not in ["Lenha", "Material de abrigo", "Resina de breu"]:
			return "Construir %s (%d/%d) · traga Lenha, Material de abrigo ou Resina" % [str(next_step.name), int(state.get("tool_craft_progress", 0)), int(next_step.cost)]
		return ""
	if BUILD_COSTS.has(target) and not station_built(target):
		if not bool(state.get("book_found", false)):
			return "Encontre o Livro da Floresta para aprender a construir esta estação"
		var bcfg: Array = BUILD_COSTS[target]
		var bcur := int(state.get("built_stations", {}).get(target, 0))
		if target == "oven":
			if hand != "Argila":
				return "Construir Forno de barro (%d/%d) · colha Argila na margem do igarapé" % [bcur, int(bcfg[1])]
		elif hand not in ["Lenha", "Material de abrigo"]:
			return "Construir %s (%d/%d) · traga Material de abrigo ou Lenha" % [str(bcfg[0]), bcur, int(bcfg[1])]
		return ""
	if target == "shelter_work":
		var st := int(state.get("shelter_stage", 0))
		if st >= SHELTER_COSTS.size(): return "Abrigo totalmente restaurado (%s)" % SHELTER_STAGES[st]
		if hand != "Material de abrigo" and hand != "Lenha":
			return "Restaurar abrigo (%d/%d) · traga Material de abrigo ou Lenha" % [int(state.get("shelter_progress", 0)), SHELTER_COSTS[st]]
	if state.campfires.has(target):
		if not campfire_built(target):
			if hand not in ["Lenha", "Material de abrigo"]:
				return "Local de fogueira · traga Lenha para construir a fogueira"
			return ""
		if state.jobs.has(target):
			var j: Dictionary = state.jobs[target]
			if state.time < float(j.ready) and not can_tend(target):
				return "Assando %s · %d s" % [str(j.product).to_lower(), ceili(float(j.ready) - state.time)]
			if state.time >= float(j.ready) and not has_space_for(id, str(j.product)):
				return "Mochila cheia (12/12) · abra com [I] para organizar"
			return ""
		if not campfire_lit(target) and hand not in ["Lenha", "Resina de breu"]:
			return "Fogueira apagada · traga Lenha ou Resina de breu para acender"
		if campfire_lit(target) and hand != "" and hand not in ["Lenha", "Resina de breu"] and not recipes["campfire"].has(hand):
			return "A fogueira assa peixes, caça, mandioca, castanha ou ervas"
	var grove_root := target.get_slice("/", 0)
	if GROVES.has(grove_root):
		var rem: float = float(state.groves.get(target, 0.0)) - state.time
		if rem > 0.0: return "%s maturando · %d s" % [GROVES[grove_root], ceili(rem)]
		if not has_space_for(id, GROVES[grove_root], life_stage() == 3): return "Mochila cheia (12/12) · abra com [I] para organizar"
	if WOOD_SPOTS.has(target):
		var rem_w: float = float(state.woods.get(target, 0.0)) - state.time
		if rem_w > 0.0: return "Recurso recompondo na mata · %d s" % ceili(rem_w)
		if not has_space_for(id, WOOD_SPOTS[target]): return "Mochila cheia (12/12) · abra com [I] para organizar"
	if HERB_SPOTS.has(target):
		var rem_h: float = float(state.herbs.get(target, 0.0)) - state.time
		if rem_h > 0.0: return "Erva brotando na mata · %d s" % ceili(rem_h)
		if not has_space_for(id, HERB_SPOTS[target], life_stage() == 3): return "Mochila cheia (12/12) · abra com [I] para organizar"
	if target == "stream_water":
		if not has_tool(1): return "Construa primeiro a Cabaça d'água no Tronco de Criação"
		if int(state.water) >= water_capacity(): return "Cabaça d'água cheia"
	if target == "pier":
		if not has_tool(3): return "Construa primeiro a Vara de pesca no Tronco de Criação"
		if state.jobs.has("pier"):
			var pjob: Dictionary = state.jobs["pier"]
			if state.time >= float(pjob.ready) and not has_space_for(id, str(pjob.product)): return "Mochila cheia (12/12) · abra com [I]"
			if state.time < float(pjob.ready) and not can_tend("pier"): return "Aguardando peixe no igarapé..."
			return ""
		if not has_space_for(id, "Piranha"): return "Mochila cheia (12/12) · abra com [I]"
	if target == "mix" and not station_built("mix"):
		return "Restaure o Abrigo (Nv. 1) para usar a cuia de mistura"
	if target in ["stove", "pan"] and not station_built(target):
		return "Restaure o abrigo até Casa Restaurada (Nv. 2) para construir a cozinha interna"
	if target == "storage" and hand.is_empty() and state.storage.is_empty():
		return "Cesto-baú do abrigo vazio"
	if target == "mix" and state.bowl == "" and hand == "":
		return "Cuia de mistura vazia · traga um ingrediente"
	if target == "table":
		if hand.is_empty(): return "Traga um alimento ou remédio para consumir (ou pressione R)"
		if not MEAL_VALUES.has(hand) and not RAW_FOODS.has(hand) and not REMEDIES.has(hand):
			return "Este item precisa ser preparado antes de consumir"
	if target == "compost":
		if state.jobs.has("compost"):
			var cj: Dictionary = state.jobs["compost"]
			if state.time < float(cj.ready): return "Decompondo matéria orgânica · %d s" % ceili(float(cj.ready) - state.time)
			if not has_space_for(id, "Adubo"): return "Mochila cheia (12/12) · abra com [I]"
		elif hand == "":
			return "Traga restos vegetais, frutos ou raízes para compostar"
	if target.begins_with("plot"):
		var idx := target.trim_prefix("plot").to_int()
		if not has_tool(2): return "Prepare as Mudas nativas no Tronco de Criação para cultivar na clareira"
		if not plot_unlocked(idx): return "Restaure o Abrigo (Nv. 1) para ampliar o plantio"
		var p: Dictionary = state.plots[idx]
		if hand == "Adubo" and (p.stage == 2 or p.stage == 3): return ""
		if p.stage == 2 and not has_tool(1): return "Construa a Cabaça d'água para regar (ou aguarde chuva)"
		if p.stage == 2 and int(state.water) <= 0: return "Encha a cabaça d'água no igarapé"
		if p.stage == 3: return "Crescendo (%s) · estágio %d/3" % [CROPS[int(p.crop)], plot_growth_stage(p)]
		if p.stage == 4 and not has_space_for(id, CROPS[int(p.crop)]): return "Mochila cheia (12/12) · abra com [I]"
	return ""

func hint_is_passive(id: int, target: String, tool: int = 0) -> bool:
	if unavailable_reason(id, target, tool) != "": return true
	var hand: String = hands.get(id, "")
	if target == "mix" and state.bowl != "" and hand != "" and not BLENDS.has(blend_key(state.bowl, hand)):
		return true
	if recipes.has(target) and target != "campfire" and station_built(target):
		if state.jobs.has(target):
			if can_tend(target): return false
			return state.time < float(state.jobs[target].ready) or not hand.is_empty()
		return not recipes[target].has(hand)
	return false

func prompt(id: int, target: String, tool: int = 0, seed_type: int = -1) -> String:
	var reason := unavailable_reason(id, target, tool)
	if reason != "": return reason
	var hand: String = hands.get(id, "")
	if target == "forest_book":
		return "Examinar o Livro da Floresta encontrado na casa" if not bool(state.get("book_found", false)) else "Consultar / salvar no Livro da Floresta"
	if target == "craft_bench":
		var tc_st := int(state.get("tool_craft_stage", 0))
		var step_cfg: Dictionary = TOOL_CRAFT_STEPS[tc_st]
		return "Usar %s para construir %s (%d/%d)" % [hand.to_lower(), str(step_cfg.name), int(state.get("tool_craft_progress", 0)), int(step_cfg.cost)]
	if BUILD_COSTS.has(target) and not station_built(target):
		var bcfg: Array = BUILD_COSTS[target]
		var bcur := int(state.get("built_stations", {}).get(target, 0))
		return "Usar %s para construir %s (%d/%d)" % [hand.to_lower(), str(bcfg[0]), bcur, int(bcfg[1])]
	if target == "shelter_work":
		var st := int(state.get("shelter_stage", 0))
		return "Aplicar %s na reforma → %s (%d/%d)" % [hand.to_lower(), SHELTER_STAGES[st + 1], int(state.get("shelter_progress", 0)), SHELTER_COSTS[st]]
	if state.campfires.has(target):
		if not campfire_built(target):
			return "Construir fogueira com %s" % hand.to_lower()
		if state.jobs.has(target):
			var j: Dictionary = state.jobs[target]
			if can_tend(target): return "Virar %s na brasa! ★" % str(j.product).to_lower()
			return "Retirar %s da fogueira" % str(j.product).to_lower()
		if hand == "Resina de breu": return "Aplicar resina de breu (proteger fogo da chuva)"
		if hand == "Lenha": return "Alimentar fogueira com lenha" if campfire_lit(target) else "Acender fogueira com lenha"
		if campfire_lit(target) and recipes["campfire"].has(hand):
			return "Assar %s → %s" % [hand.to_lower(), str(recipes["campfire"][hand][0])]
		return "Aquecer-se e recuperar fôlego na fogueira (%d s de brasa)" % ceili(float(state.campfires[target].fuel))
	if target == "healer":
		if hand in HERBS or hand == "Ervas de cura":
			return "Entregar %s ao Pajé Raoni (cura completa / antídoto)" % hand.to_lower()
		if is_poisoned(id) or is_wounded(id) or float(ensure_peer(id).hp) < float(max_hp()):
			return "Pedir tratamento urgente ao Pajé Raoni"
		return "Conversar com o Pajé Raoni"
	if target == "elder": return "Ouvir conselhos da Anciã Yara"
	if target == "hunter_npc": return "Conversar com o Caçador Cauã"
	if target == "craftsman":
		if VILLAGE_TRADES["craftsman"].has(hand):
			return "Trocar %s por %s" % [hand, VILLAGE_TRADES["craftsman"][hand]]
		return "Conversar com o Artesão Iuri (trocas indígenas)"
	if target == "stream_water":
		return "Encher cabaça no igarapé · %d/%d" % [int(state.water), water_capacity()]
	if target == "pier":
		if state.jobs.has("pier"):
			if can_tend("pier"): return "Puxar fisgada agora! ★"
			return "Recolher peixe pescado"
		return "Pescar no igarapé · Nv. %d" % fish_level()
	var grove_root := target.get_slice("/", 0)
	if GROVES.has(grove_root):
		return "Colher %s" % GROVES[grove_root]
	if WOOD_SPOTS.has(target):
		return "Recolher %s" % WOOD_SPOTS[target].to_lower()
	if HERB_SPOTS.has(target):
		return "Colher %s (erva medicinal)" % HERB_SPOTS[target].to_lower()
	if target == "compost":
		if state.jobs.has("compost"): return "Retirar adubo orgânico"
		return "Compostar %s" % hand.to_lower()
	if target.begins_with("plot"):
		var idx := target.trim_prefix("plot").to_int()
		var p: Dictionary = state.plots[idx]
		if hand == "Adubo" and (p.stage == 2 or p.stage == 3): return "Aplicar adubo orgânico"
		var chosen_crop: String = CROPS[seed_type] if (int(p.stage) <= 1 and seed_type >= 0 and seed_type < CROPS.size()) else CROPS[int(p.crop)]
		return ["Plantar muda (%s)" % chosen_crop, "Plantar muda (%s)" % chosen_crop, "Regar muda", "Crescendo", "Colher " + chosen_crop.to_lower()][int(p.stage)]
	if recipes.has(target) and target != "campfire":
		if state.jobs.has(target):
			var rjob: Dictionary = state.jobs[target]
			if can_tend(target): return "Mexer %s no ponto! ★" % str(rjob.product).to_lower()
			return ("Retirar " if state.time >= float(rjob.ready) else "Preparando ") + str(rjob.product).to_lower()
		if recipes[target].has(hand): return "Preparar " + str(recipes[target][hand][0])
		return {
			"wash": "Tanque d'água · lavar mandioca",
			"grater": "Ralador · mandioca lavada ou guaraná",
			"press": "Tipiti · massa, açaí ou cupuaçu",
			"sieve": "Peneira · goma de mandioca",
			"pan": "Chapa de barro · beiju, castanha ou peixe",
			"stove": "Fogão de barro · tacacá, caldeirada, tucupi, farinha",
			"oven": "Moquém / Forno · caça, pirarucu ou macaxeira"
		}.get(target, target)
	match target:
		"mix":
			if state.bowl == "": return "Colocar %s na cuia" % hand
			if hand == "": return "Retirar %s da cuia" % str(state.bowl)
			var k := blend_key(state.bowl, hand)
			if BLENDS.has(k): return "Misturar → " + str(BLENDS[k])
			return "Mistura incompatível"
		"table": return "Consumir %s" % hand
		"bed": return "Deitar na rede e descansar até o amanhecer"
		"storage": return ("Guardar " + hand) if hand != "" else ("Abrir cesto-baú · %d itens" % state.storage.size())
	return ""
