extends RefCounted

const Weather = preload("res://systems/weather.gd")
const ORDER_BONUS := 3
# Receitas com mais etapas ou misturas rendem mais na feira.
const ARTISAN_PRICES := {"Arroz com pequi":10,"Creme de acerola":8,"Angu":7, "Pamonha":7, "Creme de manga":8, "Broa de milho":10,
	"Baião da vila":12, "Farinha de mandioca":13, "Beiju":13,
	"Queijo fresco":9, "Queijo assado":11, "Peixe assado":9, "Peixada da vila":14, "Canjica":10}

func sale_price(item: String) -> int:
	return ARTISAN_PRICES.get(item, 5 if item in MEALS else 0)

func market_payout(item: String, special: bool = false) -> int:
	var price := sale_price(item)
	if price <= 0: return 0
	if int(state.get("commerce_tier", 0)) >= 1 and item in ["Broa de milho", "Beiju", "Queijo fresco", "Queijo assado", "Peixe assado", "Peixada da vila"]:
		price += 2
	if item == ORDERS[int(state.order)] and state.delivered + 1 >= state.quota:
		price += ORDER_BONUS
	if special: price += 3
	return price

const FRUIT_SPOTS := {"pequi_drop":"Pequi", "lime_drop":"Limão", "acerola_drop":"Acerola"}
const FALL_INTERVAL := {"pequi_drop":32.0,"lime_drop":24.0,"acerola_drop":20.0}
const HERB_SPOTS := {
	"herb_cidreira":"Erva-cidreira", "herb_camomila":"Camomila", "herb_alecrim":"Alecrim",
	"herb_cidreira_norte":"Erva-cidreira", "herb_camomila_escola":"Camomila", "herb_alecrim_oeste":"Alecrim",
	"herb_cidreira_sul":"Erva-cidreira", "herb_camomila_sul":"Camomila", "herb_alecrim_acude":"Alecrim"
}
const HERB_TEAS := {"Erva-cidreira":"Chá de erva-cidreira", "Camomila":"Chá de camomila", "Alecrim":"Chá de alecrim"}
const HEALING_TEAS := ["Chá de erva-cidreira", "Chá de camomila", "Chá de alecrim"]
const HERB_INTERVAL := 22.0
const NEIGHBORS := {
	"gardener":"No pomar a oeste das casas, procure os frutos maduros que caíram.",
	"weaver":"Eu cuido das cestarias. Leve um fruto por vez ou divida o transporte com a turma.",
	"cook":"Aqui fazemos arroz com pequi. Junte arroz cru e pequi na bancada e leve a mistura ao fogão."
}
const MARRIAGEABLE := ["gardener", "weaver", "cook"]
const NPC_NAMES := {
	"market":"Dona Dica", "fruit_stall":"Seu Chico", "grain_stall":"Luzia",
	"dairy_stall":"Zeca", "teacher":"Professora Célia", "healer":"Pajé",
	"gardener":"Horticultora", "weaver":"Artesão", "cook":"Cozinheira"
}
const HARVEST_LIMIT := 10
const MAX_ENERGY := 20
const TONIC_PRICE := 18

func get_energy_max() -> int:
	return clampi(int(state.get("energy_max", HARVEST_LIMIT)), HARVEST_LIMIT, MAX_ENERGY)

func unwell(id: int) -> bool:
	return int(state.effort.get(id,0)) >= get_energy_max()

func sore(id: int) -> bool:
	return int(state.effort.get(id,0)) == get_energy_max() + 1

func should_faint(id: int) -> bool:
	return int(state.effort.get(id,0)) >= get_energy_max() + 2

func record_harvest(id: int, from_bed: bool = false) -> bool:
	var cap := get_energy_max()
	var current := int(state.effort.get(id,0))
	if current >= cap + 1:
		state.effort[id] = cap + 2
		return true
	if current >= cap:
		if from_bed:
			state.effort[id] = cap + 1
		return false
	var count := current + 1
	state.effort[id] = count + 1 if count == cap and from_bed else count
	return false

func trigger_faint(id: int) -> String:
	var day := Weather.day_index(state.time)
	var next_morning := float(day + 1) * Weather.SECONDS_PER_DAY
	if next_morning > state.time:
		tick(next_morning - state.time)
	state.effort[id] = maxi(0, get_energy_max() - 4)
	if state.family == "eating": state.family = "home"
	return "Exaustão! Você desmaiou na lida e acordou ao amanhecer."

const CROPS := ["Milho", "Mandioca", "Arroz", "Feijão"]
const GROW := [14, 20, 12, 16]
# Estações favoráveis por cultivo (0=Verão, 1=Outono, 2=Inverno, 3=Primavera).
# Milho e Arroz não vingam no Inverno; Mandioca e Feijão são resistentes o ano todo.
const CROP_SEASONS := [[0,1,3], [0,1,2,3], [0,1,3], [0,1,2,3]]
const FISH_SPECIES := ["Lambari", "Tilápia", "Traíra", "Pintado"]
const FISH_PRICES := {"Lambari":4, "Tilápia":6, "Traíra":8, "Pintado":14}
const MEALS := ["Angu", "Milho cozido", "Mandioca cozida", "Feijão de panela", "Arroz branco", "Doce de manga", "Ovos mexidos", "Leite quente", "Broa de milho", "Pamonha", "Beiju", "Baião da vila", "Creme de manga", "Arroz com pequi", "Sumo de limão", "Suco de acerola", "Geleia de acerola", "Creme de acerola", "Suco de uva", "Suco de jabuticaba", "Compota de uva", "Geleia de uva", "Calda de jabuticaba", "Geleia de jabuticaba", "Café coado", "Arroz de leite", "Creme de café", "Café com leite", "Queijo fresco", "Queijo assado", "Peixe assado", "Peixada da vila", "Canjica"]
const ORDERS := ["Angu","Pamonha","Baião da vila","Broa de milho","Doce de manga","Queijo assado","Peixada da vila","Canjica"]
var participants := 1
const BLENDS := {
	"Arroz|Leite":"Arroz com leite cru",
	"Café coado|Leite":"Leite com infusão de café",
	"Café coado|Fubá":"Mistura de café e fubá",
	"Arroz|Pequi":"Arroz cru com pequi",
	"Acerola|Leite":"Leite com acerola",
	"Arroz branco|Feijão de panela":"Arroz e feijão",
	"Fubá|Ovos":"Massa de broa",
	"Leite|Manga":"Leite com manga",
	"Leite|Milho":"Milho com leite cru"
}
const ICON := {
 "Uva": "grapes", "Jabuticaba": "jabuticabas", "Café em coco": "cherries", "Pó de café": "food_07", "Café torrado": "food_03", "Mistura de café e fubá": "food_14", "Arroz com leite cru": "food_02", "Leite com infusão de café": "food_24", "Suco de uva": "terra_dish_0", "Suco de jabuticaba": "terra_dish_1", "Compota de uva": "terra_dish_2", "Geleia de uva": "terra_dish_3", "Calda de jabuticaba": "terra_dish_4", "Geleia de jabuticaba": "terra_dish_5", "Café coado": "terra_dish_6", "Arroz de leite": "terra_dish_9", "Creme de café": "terra_dish_8", "Café com leite": "terra_dish_7",
 "Milho com leite cru": "food_00",
 "Lambari": "lambari", "Tilápia": "tilapia", "Traíra": "traira", "Pintado": "pintado",
 "Queijo fresco": "cheese_fresh", "Queijo assado": "cheese_grilled",
 "Peixe assado": "roasted_fish", "Peixada da vila": "fish_stew", "Canjica": "canjica",
 "Lã": "wool", "Tônico de raiz": "tonic", "Mistura desandada": "ruined_dish",
 "Chá de erva-cidreira": "tonic", "Chá de camomila": "tonic", "Chá de alecrim": "tonic",
 "Adubo":"soil",
 "Erva-cidreira":"herb_cidreira_icon", "Camomila":"herb_camomila_icon", "Alecrim":"herb_alecrim_icon",
 "Pequi":"pequi_fruit","Limão":"lime_fruit","Acerola":"acerola_fruit",
 "Arroz cru com pequi":"pequi_rice","Arroz com pequi":"pequi_rice","Sumo de limão":"lime_drink",
 "Suco de acerola":"acerola_fruit","Geleia de acerola":"acerola_jam","Leite com acerola":"food_16","Creme de acerola":"food_29",
 "Milho": "food_00", "Mandioca": "food_01", "Arroz": "food_02", "Feijão": "food_03",
 "Manga": "food_04", "Ovos": "food_05", "Leite": "food_06", "Fubá": "food_07",
 "Mandioca lavada": "food_08", "Massa ralada": "food_09", "Massa prensada": "food_10",
 "Massa peneirada": "food_11", "Farinha de mandioca": "food_12", "Massa de milho": "food_13",
 "Massa de broa": "food_14", "Arroz e feijão": "food_15", "Leite com manga": "food_16",
 "Angu": "food_17", "Milho cozido": "food_18", "Mandioca cozida": "food_19",
 "Feijão de panela": "food_20", "Arroz branco": "food_21", "Doce de manga": "food_22",
 "Ovos mexidos": "food_23", "Leite quente": "food_24", "Broa de milho": "food_25",
 "Pamonha": "food_26", "Beiju": "food_27", "Baião da vila": "food_28", "Creme de manga": "food_29"
}
const TOOL_NAMES := ["Enxada","Sementes","Regador","Cesto","Vara de pescar"]
const ACTION_DURATION := {"hoe": 0.78, "seed": 0.55, "pour": 0.62, "fertilize": 0.60, "harvest": 0.70, "fish": 0.85, "cook": 0.65, "pick": 0.55}
const COMPOST_TIME := 8.0
const UPGRADE_COST := [0,10,25]
const ROD_COST := [0,12,28]
const MARRIAGE_RING_COST := 30

func water_capacity() -> int:
	return 2 * int(state.levels[2])

func tool_reach(tool_idx: int) -> int:
	return [1, 2, 4][clampi(int(state.levels[clampi(tool_idx, 0, 3)]) - 1, 0, 2)]

func crop_season_ok(crop_idx: int, at_time: float = -1.0) -> bool:
	var t: float = state.time if at_time < 0.0 else at_time
	var season := Weather.season_index(t)
	return season in CROP_SEASONS[clampi(crop_idx, 0, CROPS.size() - 1)]

func add_xp(tool_idx: int, amount: int) -> void:
	state.farm_xp = int(state.get("farm_xp", 0)) + amount
	if tool_idx >= 0 and tool_idx < 4:
		var xp_arr: Array = state.get("tool_xp", [0,0,0,0])
		xp_arr[tool_idx] = int(xp_arr[tool_idx]) + amount
		state.tool_xp = xp_arr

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

func tend_row(index: int, stage: int, seed_type: int = -1) -> int:
	var reach := 1 if stage == 2 else tool_reach(stage)
	var done := 0
	for i in range(index,mini(index+reach,(index/4+1)*4)):
		if not plot_unlocked(i): continue
		var p: Dictionary = state.plots[i]
		if int(p.stage) != stage: continue
		if stage == 1 and seed_type >= 0 and seed_type < CROPS.size():
			p.crop = seed_type
		if stage == 2:
			if state.water <= 0: break
			state.water -= 1
			if not crop_season_ok(int(p.crop)):
				p.stage = 0
				p.erase("fertilized")
				continue
			p.stage = 3
			var dur := float(GROW[int(p.crop)]) * (0.6 if bool(p.get("fertilized", false)) else 1.0)
			p.ready = state.time + dur
		else:
			p.stage = stage + 1
		done += 1
	return done

const PLOTS_TOTAL := 20
const LAND_PRICE := 25
const LAND_PRICES := [25, 40, 60]
const STOCK_PRICE := {"farm_cat":5,"farm_hen":8,"farm_pig":12}
const EXTRA_STOCK_PRICE := {"farm_duck":10,"farm_goat":14,"farm_sheep":16}
const ALL_STOCK_PRICE := {"farm_cat":5,"farm_hen":8,"farm_pig":12,"farm_duck":10,"farm_goat":14,"farm_sheep":16}
const CULTIVOS := {"vinhedo":"Uva","jabuticabal":"Jabuticaba","cafezal":"Café em coco"}
const SAFRA := {"vinhedo":28.0,"jabuticabal":32.0,"cafezal":38.0}
const STOCK_NAME := {"farm_cat":"gato","farm_hen":"galinha","farm_pig":"porco","farm_duck":"pato","farm_goat":"cabra","farm_sheep":"ovelha"}
const STALL_NAMES := {"market":"Dona Dica · cozinha", "fruit_stall":"Seu Chico · frutas","grain_stall":"Luzia · roça","dairy_stall":"Zeca · ovos, queijo e lã"}
const GREETINGS := {
	"market":"Dona Dica · Tem prato feito? Traga o pedido da vila que eu pago um extra.",
	"fruit_stall":"Seu Chico · Compro frutas e peixes do açude: traga manga, pequi, acerola ou peixe fresco.",
	"grain_stall":"Luzia · Traga milho, arroz, feijão, mandioca ou fubá. Eu compro a sua colheita.",
	"dairy_stall":"Zeca · Leite fresco, ovos, queijo ou lã? Eu compro toda a produção do curral."
}
const OFFERS := {
	"fruit_stall":{"Uva":4,"Jabuticaba":4,"Manga":3,"Pequi":4,"Limão":3,"Acerola":3,"Lambari":4,"Tilápia":6,"Traíra":8,"Pintado":14},
	"grain_stall":{"Café em coco":4,"Milho":2,"Arroz":2,"Feijão":3,"Mandioca":3,"Fubá":4},
	"dairy_stall":{"Ovos":4,"Leite":4,"Queijo fresco":9,"Lã":7}
}

func plot_unlocked(index: int) -> bool:
	if index < 0 or index >= state.plots.size(): return false
	if index < 8: return true
	if index < 12: return int(state.land_tier) >= 1
	if index < 16: return int(state.land_tier) >= 2
	return int(state.land_tier) >= 3

func animal_unlocked(target: String) -> bool:
	if STOCK_PRICE.has(target): return state.land
	return state.land and int(state.get("coop_tier", 0)) >= 1

func _animal_care(target: String) -> Dictionary:
	var care: Dictionary = state.get("animal_care", {})
	if not care.has(target):
		care[target] = {"affection":1, "sick":false, "fed_day":Weather.day_index(state.time)}
		state.animal_care = care
	return care[target]

func homestead_action(id: int, target: String) -> String:
	if target == "homestead":
		var tier := int(state.land_tier)
		if tier >= LAND_PRICES.size() or state.coins < LAND_PRICES[tier]: return ""
		state.coins -= LAND_PRICES[tier]
		state.land_tier = tier + 1
		state.land = true
		return [
			"Terra adquirida · canteiros, vinhedo, jabuticabal e cafezal liberados!",
			"Lavoura ampliada · +4 canteiros ao sul liberados!",
			"Horta grande completa · todos os 20 canteiros liberados!"
		][tier]
	if not animal_unlocked(target): return ""
	if not state.stock.has(target):
		var price: int = ALL_STOCK_PRICE[target]
		if state.coins < price: return ""
		state.coins -= price
		state.stock[target] = 0.0
		_animal_care(target)
		return "Chegou à terra: %s!" % STOCK_NAME[target]
	var care := _animal_care(target)
	var hand: String = hands.get(id,"")
	if bool(care.get("sick", false)):
		if hand in HERB_SPOTS.values() or hand in CROPS:
			care.sick = false
			care.affection = mini(10, int(care.affection) + 1)
			care.fed_day = Weather.day_index(state.time)
			hands[id] = ""
			state.special_hands.erase(id)
			return "%s tratado e recuperado!" % str(STOCK_NAME[target]).capitalize()
		return ""
	if state.time < state.stock[target]: return ""
	var high_quality := int(care.get("affection", 1)) >= 3
	match target:
		"farm_cat":
			state.effort.erase(id)
		"farm_hen", "farm_duck":
			if hand != "Milho": return ""
			hands[id] = "Ovos"
			if high_quality: state.special_hands[id] = true
			else: state.special_hands.erase(id)
		"farm_pig":
			if hand not in CROPS: return ""
			hands[id] = "Adubo"
			state.special_hands.erase(id)
		"farm_goat":
			if hand not in CROPS: return ""
			hands[id] = "Leite"
			if high_quality: state.special_hands[id] = true
			else: state.special_hands.erase(id)
		"farm_sheep":
			if hand not in CROPS: return ""
			hands[id] = "Lã"
			if high_quality: state.special_hands[id] = true
			else: state.special_hands.erase(id)
	care.affection = mini(10, int(care.get("affection", 1)) + 1)
	care.fed_day = Weather.day_index(state.time)
	state.stock[target] = state.time + 35.0
	var msg := {
		"farm_cat":"Carinho no gato · disposição recuperada.",
		"farm_hen":"Galinha alimentada · ovos no cesto.",
		"farm_duck":"Pato alimentado · ovos frescos no cesto.",
		"farm_pig":"Chiqueiro cuidado · adubo no cesto.",
		"farm_goat":"Cabra cuidada · leite fresco no cesto.",
		"farm_sheep":"Ovelha tosquiada com cuidado · lã no cesto."
	}[target] as String
	if high_quality and target != "farm_cat" and target != "farm_pig":
		msg += " ★"
	return msg

func homestead_prompt(id: int, target: String) -> String:
	if target == "homestead":
		var tier := int(state.land_tier)
		if tier >= LAND_PRICES.size(): return "Terra da família · expansão completa"
		var label: String = ["Comprar Terra", "Ampliar Lavoura (+4 canteiros)", "Horta Grande (+4 canteiros)"][tier]
		return "%s · %d/%d moedas" % [label, state.coins, LAND_PRICES[tier]]
	if not state.land: return "Compre a terra na placa"
	if not animal_unlocked(target): return "Amplie o curral na placa de obras"
	if not state.stock.has(target): return "Trazer %s · %d/%d moedas" % [STOCK_NAME[target],state.coins,ALL_STOCK_PRICE[target]]
	var care := _animal_care(target)
	if bool(care.get("sick", false)): return "%s adoentado · traga cultivo ou erva para cuidar" % str(STOCK_NAME[target]).capitalize()
	if state.time < state.stock[target]: return "%s descansando · %d s" % [str(STOCK_NAME[target]).capitalize(),ceili(state.stock[target]-state.time)]
	return {
		"farm_cat":"Acariciar o gato",
		"farm_hen":"Dar milho à galinha e recolher ovos",
		"farm_duck":"Dar milho ao pato e recolher ovos",
		"farm_pig":"Dar uma colheita ao porco e recolher adubo",
		"farm_goat":"Alimentar a cabra e tirar leite",
		"farm_sheep":"Alimentar a ovelha e recolher lã"
	}[target]

const TRAY_CAPACITY := 4
var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/recipes.json"))
var state: Dictionary
var hands: Dictionary = {}

func _default_relations() -> Dictionary:
	var rel := {}
	for k: String in NPC_NAMES:
		rel[k] = 10
	return rel

func _default_herbs() -> Dictionary:
	var h := {}
	for k: String in HERB_SPOTS:
		h[k] = 0.0
	return h

func _init() -> void:
	state = {
		"version":8, "safras":{}, "land":false, "land_tier":0, "stock":{},
		"animal_care":{}, "fallen":{"pequi_drop":0.0,"lime_drop":0.0,"acerola_drop":0.0},
		"herbs":_default_herbs(),
		"special_hands":{}, "effort":{}, "energy_max":HARVEST_LIMIT,
		"levels":[1,1,1,1], "tool_xp":[0,0,0,0], "farm_xp":0, "rod_level":1, "rod_xp":0,
		"house_tier":0, "coop_tier":0, "commerce_tier":0,
		"relations":_default_relations(), "gifted_day":{}, "spouse":"", "married":false, "extra_kids":0,
		"sold_log":{}, "last_day":0,
		"water":2, "tray":[], "served_item":"", "time":0.0, "plots":[], "jobs":{},
		"storage":[], "coins":0, "sales":0, "served":0, "book":[], "fruit":0.0,
		"family":"home", "escort":0, "bell":0.0, "trips":0, "upgrade":false,
		"hen":0.0, "cow":0.0, "hen_fed":true, "bowl":"", "order":0, "delivered":0, "quota":1, "feasts":0
	}
	for i in range(PLOTS_TOTAL):
		state.plots.append({"stage":0 if i<4 or i>=8 else (4 if i==4 else 3), "crop":i % CROPS.size(), "ready":0.0 if i<5 else float(4*i)})

func tick(delta: float) -> void:
	var prev_day := int(state.get("last_day", Weather.day_index(state.time)))
	var rain_at: float = state.time + Weather.seconds_until_rain(state.time)
	state.time += delta
	for p: Dictionary in state.plots:
		if p.stage == 2 and state.time >= rain_at:
			if crop_season_ok(int(p.crop), rain_at):
				p.stage = 3
				p.ready = rain_at + GROW[int(p.crop)]
			else:
				p.stage = 0
		if p.stage == 3 and state.time >= p.ready:
			p.stage = 4
	var new_day := Weather.day_index(state.time)
	if new_day > prev_day:
		state.last_day = new_day
		_on_new_day(new_day)

func _on_new_day(new_day: int) -> void:
	var season := Weather.season_index(state.time)
	var bad_weather := Weather.raining(state.time) or season == 2
	for p: Dictionary in state.plots:
		if int(p.stage) >= 2 and not crop_season_ok(int(p.crop)):
			p.stage = 0
			p.ready = 0.0
	var care_map: Dictionary = state.get("animal_care", {})
	for animal: String in state.stock:
		if animal == "farm_cat": continue
		var c := _animal_care(animal)
		var missed := new_day - int(c.get("fed_day", new_day))
		if bad_weather and int(state.get("coop_tier", 0)) == 0:
			c.affection = maxi(0, int(c.get("affection", 1)) - 1)
		if missed >= 2:
			c.affection = maxi(0, int(c.get("affection", 1)) - 1)
			c.sick = true
		care_map[animal] = c
	state.animal_care = care_map

func release(id: int) -> void:
	var hand: String = hands.get(id, "")
	if hand != "":
		state.storage.append(hand)
	hands.erase(id)
	state.special_hands.erase(id)
	state.effort.erase(id)
	if state.escort == id:
		state.family = "home" if state.family == "out" else "school"
		state.escort = 0

func take_from_storage(id: int, item_name: String) -> String:
	if not hands.get(id, "").is_empty(): return ""
	var idx: int = state.storage.rfind(item_name)
	if idx < 0: return ""
	state.storage.remove_at(idx)
	hands[id] = item_name
	state.special_hands.erase(id)
	return "%s no cesto." % item_name

func can_tend(target: String) -> bool:
	if not state.jobs.has(target): return false
	var job: Dictionary = state.jobs[target]
	if bool(job.get("tended", false)) or state.time >= float(job.ready): return false
	var duration := maxf(float(job.get("duration", 4.0)), 1.0)
	var progress: float = 1.0 - (float(job.ready) - state.time) / duration
	return progress >= 0.25 and progress <= 0.94

func add_relation(npc_key: String, delta: int) -> int:
	if not NPC_NAMES.has(npc_key): return 0
	var rel: Dictionary = state.get("relations", _default_relations())
	var next := clampi(int(rel.get(npc_key, 10)) + delta, 0, 100)
	rel[npc_key] = next
	state.relations = rel
	return next

func _record_sale(item: String) -> void:
	var log_map: Dictionary = state.get("sold_log", {})
	log_map[item] = int(log_map.get(item, 0)) + 1
	state.sold_log = log_map

func builder_target_info() -> Dictionary:
	if int(state.get("house_tier", 0)) < 2:
		var t := int(state.get("house_tier", 0))
		return {"field":"house_tier", "tier":t + 1, "cost":[35, 65][t], "label":["Ampliar Casa e Cozinha", "Cozinha Artesanal Nv. 2"][t]}
	if int(state.get("coop_tier", 0)) < 1:
		return {"field":"coop_tier", "tier":1, "cost":30, "label":"Ampliar Curral (patos, cabras e ovelhas)"}
	if int(state.get("commerce_tier", 0)) < 1:
		return {"field":"commerce_tier", "tier":1, "cost":45, "label":"Abrir Cooperativa e Peixaria da Feira"}
	return {}

func _pick_fish(special: bool) -> String:
	var rod := int(state.get("rod_level", 1))
	var raining_now := Weather.raining(state.time)
	var roll := (int(state.get("rod_xp", 0)) + int(state.time)) % 10
	if special and (rod >= 2 or raining_now or roll >= 6):
		return "Pintado"
	if rod >= 2 and (raining_now or roll >= 5):
		return "Traíra"
	if roll >= 4 or rod >= 2:
		return "Tilápia"
	return "Lambari"

func drink_tea(id: int) -> String:
	var hand: String = hands.get(id, "")
	if hand not in HEALING_TEAS: return ""
	hands[id] = ""
	state.special_hands.erase(id)
	state.effort.erase(id)
	return "Você tomou %s · disposição restaurada!" % hand.to_lower()

func act(id: int, target: String, tool: int = 0, seed_type: int = -1) -> String:
	var hand: String = hands.get(id, "")
	if target == "homestead" or ALL_STOCK_PRICE.has(target): return homestead_action(id,target)
	if target == "builder":
		var info := builder_target_info()
		if info.is_empty() or state.coins < int(info.cost): return ""
		state.coins -= int(info.cost)
		state[info.field] = int(info.tier)
		return "%s concluída!" % info.label
	if target == "tackle":
		var rod := int(state.get("rod_level", 1))
		if rod >= 3 or state.coins < ROD_COST[rod]: return ""
		state.coins -= ROD_COST[rod]
		state.rod_level = rod + 1
		return "Vara de pesca · nível %d!" % state.rod_level
	if target == "compost":
		if state.jobs.has("compost"):
			var cjob: Dictionary = state.jobs["compost"]
			if state.time < float(cjob.ready): return ""
			if not hand.is_empty(): return ""
			hands[id] = "Adubo"
			state.special_hands.erase(id)
			state.jobs.erase("compost")
			return "Adubo natural pronto no cesto!"
		var organic := hand == "Mistura desandada" or hand in CROPS or hand == "Manga" or hand in FRUIT_SPOTS.values() or hand in HERB_SPOTS.values() or hand in CULTIVOS.values()
		if organic:
			hands[id] = ""
			state.special_hands.erase(id)
			state.jobs["compost"] = {"product":"Adubo", "ready":state.time + COMPOST_TIME, "duration":COMPOST_TIME, "tended":false}
			return "Compostagem iniciada · adubo natural em %d s." % int(COMPOST_TIME)
		if hand != "":
			hands[id] = ""
			state.special_hands.erase(id)
			for npc: String in NPC_NAMES:
				add_relation(npc, -5)
			return "Descarte inadequado na vila · amizade reduzida."
		return ""
	if target == "diary":
		return "Diário da casa atualizado · progresso salvo."
	if target == "pier":
		if tool != 4: return ""
		if state.jobs.has("pier"):
			var job: Dictionary = state.jobs["pier"]
			if state.time < float(job.ready):
				if can_tend("pier"):
					job.tended = true
					job.ready = maxf(state.time + 0.4, float(job.ready) - 1.2)
					job.product = _pick_fish(true)
					return "Fisgada firme! Puxe agora ★"
				return ""
			if not hand.is_empty(): return ""
			var caught := str(job.product)
			var is_special := bool(job.get("tended", false)) or caught == "Pintado"
			hands[id] = caught
			if is_special: state.special_hands[id] = true
			else: state.special_hands.erase(id)
			if not state.book.has(caught): state.book.append(caught)
			state.jobs.erase("pier")
			state.rod_xp = int(state.get("rod_xp", 0)) + (3 if is_special else 1)
			if record_harvest(id, true):
				return trigger_faint(id)
			return ("Captura especial ★: %s!" if is_special else "Pescou %s!") % caught
		if not hand.is_empty(): return ""
		var dur := maxf(2.0, 4.0 - 0.6 * float(int(state.get("rod_level", 1)) - 1))
		state.jobs["pier"] = {"product":_pick_fish(false), "ready":state.time + dur, "duration":dur, "tended":false}
		return "Linha lançada no açude com a vara..."
	if CULTIVOS.has(target.get_slice("/",0)):
		if unavailable_reason(id,target,tool) != "": return ""
		hands[id] = CULTIVOS[target.get_slice("/",0)]
		state.special_hands.erase(id)
		state.safras[target] = state.time + SAFRA[target.get_slice("/",0)]
		add_xp(3, 1)
		if record_harvest(id): return trigger_faint(id)
		return "%s no cesto." % hands[id]
	if OFFERS.has(target):
		if hand.is_empty():
			add_relation(target, 1)
			return GREETINGS[target]
		if not OFFERS[target].has(hand):
			return ""
		var price: int = OFFERS[target][hand]
		if bool(state.special_hands.get(id, false)): price += 2
		if int(state.get("commerce_tier", 0)) >= 1: price += 1
		state.coins += price
		state.sales += 1
		_record_sale(hand)
		add_relation(target, 2)
		hands[id] = ""
		state.special_hands.erase(id)
		return "%s vendido · +%d moedas" % [hand,price]
	if FRUIT_SPOTS.has(target):
		if hand != "" or state.time < state.fallen[target]: return ""
		hands[id] = FRUIT_SPOTS[target]
		state.special_hands.erase(id)
		state.fallen[target] = state.time + FALL_INTERVAL[target]
		if record_harvest(id): return trigger_faint(id)
		return "%s recolhido do chão." % hands[id]
	if HERB_SPOTS.has(target):
		if hand != "" or state.time < float(state.herbs.get(target, 0.0)): return ""
		hands[id] = HERB_SPOTS[target]
		state.special_hands.erase(id)
		state.herbs[target] = state.time + HERB_INTERVAL
		return "%s colhida para o pajé." % hands[id]
	if NEIGHBORS.has(target):
		if hand == "Mistura desandada":
			hands[id] = ""
			state.special_hands.erase(id)
			add_relation(target, -8)
			return "%s · Que coisa estragada é essa? A amizade diminuiu." % NPC_NAMES[target]
		if not hand.is_empty():
			var pts := 14 if (hand in MEALS or bool(state.special_hands.get(id, false))) else 8
			hands[id] = ""
			state.special_hands.erase(id)
			var total := add_relation(target, pts)
			return "%s · Que presente generoso! Afeição: %d/10 ♥" % [NPC_NAMES[target], total / 10]
		var rel_pts := int(state.get("relations", {}).get(target, 10))
		if target in MARRIAGEABLE and not bool(state.get("married", false)) and rel_pts >= 80 and state.coins >= MARRIAGE_RING_COST:
			state.coins -= MARRIAGE_RING_COST
			state.married = true
			state.spouse = target
			state.extra_kids = int(state.get("extra_kids", 0)) + 1
			return "%s · Aceito casar com você! Nossa família cresceu!" % NPC_NAMES[target]
		add_relation(target, 2)
		return NEIGHBORS[target]
	if target == "healer":
		if hand in HEALING_TEAS:
			return drink_tea(id)
		if HERB_TEAS.has(hand):
			var tea_name: String = HERB_TEAS[hand]
			state.special_hands.erase(id)
			add_relation("healer", 6)
			if not state.book.has(tea_name): state.book.append(tea_name)
			if unwell(id):
				hands[id] = ""
				state.effort.erase(id)
				return "Pajé · Com %s preparo um %s forte. Sua disposição foi restaurada!" % [hand.to_lower(), tea_name.to_lower()]
			hands[id] = tea_name
			return "Pajé · Troquei sua %s por um %s de cura!" % [hand.to_lower(), tea_name.to_lower()]
		if hand.is_empty() and not unwell(id) and get_energy_max() < MAX_ENERGY and state.coins >= TONIC_PRICE:
			state.coins -= TONIC_PRICE
			state.energy_max = mini(MAX_ENERGY, get_energy_max() + 2)
			return "Pajé · Tônico de raiz! Fôlego permanente aumentou para %d." % get_energy_max()
		if unwell(id):
			return "Pajé · Traga erva-cidreira, camomila ou alecrim da mata ao redor para eu preparar seu chá de cura."
		add_relation("healer", 1)
		return "Pajé · Colha ervas medicinais pelo mapa e traga aqui para trocar por chás de cura. Com %d moedas preparo o Tônico de Raiz." % TONIC_PRICE
	if target.begins_with("plot"):
		var index := target.trim_prefix("plot").to_int()
		if not plot_unlocked(index): return ""
		var p: Dictionary = state.plots[index]
		if hand == "Adubo" and (p.stage == 2 or p.stage == 3):
			hands[id] = ""
			state.special_hands.erase(id)
			p.fertilized = true
			if p.stage == 3:
				p.stage = 4
				return "Adubo natural aplicado · colheita pronta!"
			return "Adubo natural aplicado na terra preparada!"
		match int(p.stage):
			0:
				tend_row(index,0)
				add_xp(0, 1)
				return "Terra preparada."
			1:
				var chosen := seed_type if seed_type >= 0 and seed_type < CROPS.size() else int(p.crop)
				if not crop_season_ok(chosen):
					tend_row(index,1,chosen)
					p.stage = 0
					return "Fora da estação! As sementes de %s não vingam no %s." % [CROPS[chosen].to_lower(), Weather.season_name(state.time).to_lower()]
				tend_row(index,1,seed_type)
				add_xp(1, 1)
				return "Sementes de %s na terra." % CROPS[int(p.crop)].to_lower()
			2:
				if state.water <= 0: return ""
				tend_row(index,2)
				add_xp(2, 1)
				return "Canteiro regado."
			4:
				if hand.is_empty():
					hands[id] = CROPS[int(p.crop)]
					state.special_hands.erase(id)
					p.stage = 0
					p.erase("fertilized")
					var bonus := int(state.levels[3]) + (1 if int(state.get("farm_xp", 0)) >= 25 else 0)
					for extra in range(1, bonus): state.storage.append(hands[id])
					add_xp(3, 2)
					if record_harvest(id,true): return trigger_faint(id)
					return "Colheita no cesto."
		return ""
	if recipes.has(target):
		if state.jobs.has(target):
			var job: Dictionary = state.jobs[target]
			if state.time < job.ready:
				if can_tend(target):
					job.tended = true
					job.ready = maxf(state.time + 0.6, float(job.ready) - 1.5)
					return "No ponto! %s ficará especial ★" % job.product
				return ""
			if not hand.is_empty(): return ""
			hands[id] = job.product
			var is_special := bool(job.get("tended", false)) or (int(state.get("house_tier", 0)) >= 2 and target in ["stove","pan","oven"])
			if is_special: state.special_hands[id] = true
			else: state.special_hands.erase(id)
			if not state.book.has(job.product): state.book.append(job.product)
			state.jobs.erase(target)
			return ("%s especial no cesto! ★" if is_special else "%s no cesto.") % hands[id]
		if not recipes[target].has(hand): return ""
		var recipe: Array = recipes[target][hand]
		var prep_time := float(recipe[1]) * (0.75 if int(state.get("house_tier", 0)) >= 1 else 1.0)
		state.jobs[target] = {"product":recipe[0], "ready":state.time + prep_time, "duration":prep_time, "tended":false}
		hands[id] = ""
		state.special_hands.erase(id)
		return "Preparo iniciado."
	match target:
		"teacher":
			add_relation("teacher", 2)
			match str(state.family):
				"school":
					if state.time >= state.bell: return "Profª Célia · A aula terminou! Pode buscar a turma na porta."
					return "Profª Célia · Estamos em aula. O sino toca em %d s." % ceili(state.bell-state.time)
				"out": return "Profª Célia · A turma chegou? Vamos nos encontrar na entrada."
				"back": return "Profª Célia · Até amanhã, crianças! Boa volta para casa."
			return "Profª Célia · Bom dia! Pode trazer as crianças quando estiverem prontas."
		"well":
			if tool != 2 or state.water == water_capacity(): return ""
			state.water = water_capacity()
			return "Regador abastecido no poço."
		"warehouse":
			if tool < 0 or tool >= 4: return ""
			var level := int(state.levels[tool])
			if level >= 3 or state.coins < UPGRADE_COST[level]: return ""
			state.coins -= UPGRADE_COST[level]
			state.levels[tool] = level+1
			return "%s · nível %d" % [TOOL_NAMES[tool],level+1]
		"hen":
			if not bool(state.get("hen_fed", true)) and hand == "Milho":
				state.hen_fed = true
				hands[id] = ""
				state.special_hands.erase(id)
				return "Galinheiro alimentado com milho!"
			if hand.is_empty() and state.time >= state.hen:
				if not bool(state.get("hen_fed", true)): return ""
				hands[id] = "Ovos"
				state.hen = state.time + 28.0
				return "Produto recolhido."
		"cow":
			if hand.is_empty() and state.time >= state.cow:
				hands[id] = "Leite"
				state.cow = state.time + 28.0
				return "Produto recolhido."
		"mix":
			var first: String = state.bowl
			if first == "" and hand != "":
				state.bowl = hand
				hands[id] = ""
				state.special_hands.erase(id)
				return "Ingrediente na tigela."
			if first != "" and hand == "":
				hands[id] = first
				state.special_hands.erase(id)
				state.bowl = ""
				return "Ingrediente retirado."
			var pair := blend_key(first,hand)
			if BLENDS.has(pair):
				hands[id] = BLENDS[pair]
				state.special_hands.erase(id)
				state.bowl = ""
				return "Ingredientes misturados."
			if first != "" and hand != "":
				state.bowl = ""
				hands[id] = "Mistura desandada"
				state.special_hands.erase(id)
				return "Receita incorreta! Os ingredientes desandaram."
		"tray":
			if hand != "" and state.tray.size() < TRAY_CAPACITY:
				state.tray.append(hand)
				hands[id] = ""
				state.special_hands.erase(id)
				return "%s na mesa compartilhada." % hand
			if hand == "" and not state.tray.is_empty():
				hands[id] = state.tray.pop_back()
				state.special_hands.erase(id)
				return "%s no cesto." % hands[id]
		"storage":
			if not hand.is_empty():
				state.storage.append(hand)
				hands[id] = ""
				state.special_hands.erase(id)
				return "Guardado no depósito."
			if not state.storage.is_empty():
				hands[id] = state.storage.pop_back()
				state.special_hands.erase(id)
				return "Retirado do depósito."
		"orchard":
			if hand.is_empty() and state.time >= state.fruit:
				hands[id] = "Manga"
				state.special_hands.erase(id)
				state.fruit = state.time + 35
				return "Manga colhida."
		"market":
			var is_special := bool(state.special_hands.get(id, false))
			var payout := market_payout(hand, is_special)
			if payout > 0:
				state.coins += payout
				state.sales += 1
				_record_sale(hand)
				add_relation("market", 2)
				hands[id] = ""
				state.special_hands.erase(id)
				if hand == ORDERS[int(state.order)]:
					state.delivered += 1
					if state.delivered >= state.quota:
						state.order = (int(state.order)+1)%ORDERS.size()
						state.delivered = 0
						state.quota = clampi(ceili(participants/2.0),1,3)
						if state.order == 0:
							state.feasts += 1
							return "Festa da colheita! Encomenda completa · +%d moedas" % payout
						return "Encomenda completa · +%d moedas" % payout
					return "Entrega parcial · %d/%d · +%d moedas" % [state.delivered,state.quota,payout]
				return ("Venda especial ★ · +%d moedas" if is_special else "Venda na feira · +%d moedas") % payout
			if hand.is_empty() and state.coins >= 15 and not state.upgrade:
				state.coins -= 15
				state.upgrade = true
				return "Banco da praça restaurado!"
			if hand.is_empty():
				add_relation("market", 1)
				return GREETINGS.market
		"table":
			if hand in HEALING_TEAS:
				return drink_tea(id)
			if MEALS.has(hand) and state.family == "home":
				hands[id] = ""
				state.special_hands.erase(id)
				state.served_item = hand
				state.served += 1
				state.family = "eating"
				state.bell = state.time + 4
				return "Refeição servida para as crianças."
		"bed":
			var day := Weather.day_index(state.time)
			var next_morning := float(day + 1) * Weather.SECONDS_PER_DAY
			if next_morning > state.time:
				tick(next_morning - state.time)
			state.effort.erase(id)
			if state.family == "eating": state.family = "home"
			return "Bom dia! Você descansou até o amanhecer."
		"home":
			if state.family == "home" or (state.family == "eating" and state.time >= state.bell):
				state.escort = id
				state.family = "out"
				return "As crianças acompanham você até a escola."
			if state.family == "back" and state.escort == id:
				state.escort = 0
				state.family = "home"
				state.trips += 1
				return "As crianças chegaram em casa."
		"school":
			if state.family == "out" and state.escort == id:
				state.family = "school"
				state.escort = 0
				state.bell = state.time + 24
				return "A aula começou."
			if state.family == "school" and state.time >= state.bell:
				state.family = "back"
				state.escort = id
				return "Hora de voltar para casa."
	return ""

func blend_key(first: String, second: String) -> String:
	var ingredients := [first,second]
	ingredients.sort()
	return "|".join(ingredients)

func unavailable_reason(id: int, target: String, tool: int) -> String:
	var hand: String = hands.get(id,"")
	if CULTIVOS.has(target.get_slice("/",0)):
		if not state.land: return "Compre a terra na placa"
		if hand != "": return "Esvazie o cesto para colher"
		var remaining: float = state.safras.get(target,0.0) - state.time
		if remaining > 0: return "Próxima colheita · %d s" % ceili(remaining)
	if HERB_SPOTS.has(target):
		if state.time < float(state.herbs.get(target, 0.0)): return "Erva brotando · aguarde"
		if hand != "": return "Esvazie o cesto para colher ervas"
	if target == "pier":
		if state.jobs.has("pier"):
			var job: Dictionary = state.jobs["pier"]
			if state.time >= float(job.ready) and hand != "": return "Esvazie o cesto para recolher o peixe"
			return ""
		if hand != "": return "Esvazie o cesto para pescar"
	match target:
		"well":
			if state.water >= water_capacity(): return "Regador cheio"
		"warehouse":
			var level: int = state.levels[clampi(tool,0,3)]
			if level >= 3: return "Ferramenta no nível máximo"
			if state.coins < UPGRADE_COST[level]: return "Melhoria · %d de %d moedas" % [state.coins,UPGRADE_COST[level]]
		"tackle":
			var rod := int(state.get("rod_level", 1))
			if rod >= 3: return "Vara no nível máximo"
			if state.coins < ROD_COST[rod]: return "Melhorar vara · %d/%d moedas" % [state.coins, ROD_COST[rod]]
		"builder":
			var info := builder_target_info()
			if info.is_empty(): return "Todas as ampliações concluídas"
			if state.coins < int(info.cost): return "%s · %d/%d moedas" % [info.label, state.coins, int(info.cost)]
		"compost":
			if state.jobs.has("compost"):
				var cjob: Dictionary = state.jobs["compost"]
				if state.time < float(cjob.ready): return "Compostando adubo natural · %d s" % ceili(float(cjob.ready) - state.time)
				if hand != "": return "Esvazie o cesto para retirar o adubo natural"
				return ""
			if hand == "": return "Traga matéria orgânica (colheita, fruta, erva ou mistura) para fazer adubo natural"
		"storage":
			if hand.is_empty() and state.storage.is_empty(): return "Depósito vazio"
		"tray":
			if hand.is_empty() and state.tray.is_empty(): return "Mesa compartilhada vazia"
			if not hand.is_empty() and state.tray.size() >= TRAY_CAPACITY: return "Mesa compartilhada cheia"
		"mix":
			if state.bowl == "" and hand == "": return "Tigela vazia · traga um ingrediente"
		"table":
			if hand in HEALING_TEAS: return ""
			if state.family != "home": return "Aguarde a família voltar à mesa"
			if hand not in MEALS: return "Traga um prato pronto para servir"
		"school":
			if state.family == "school" and state.time < state.bell: return "Aula em andamento · %d s" % ceili(state.bell-state.time)
			if state.family not in ["out","school"]: return "As crianças estão voltando para casa" if state.family == "back" else "Chame as crianças em casa"
			if state.family == "out" and state.escort != id: return "Outro jogador acompanha a turma"
		"home":
			if state.family == "school": return "A turma está na escola"
			if state.family == "out": return "Leve a turma à escola" if state.escort == id else "Outro jogador acompanha a turma"
			if state.family == "back" and state.escort != id: return "Outro jogador acompanha a turma"
			if state.family == "eating" and state.time < state.bell: return "As crianças estão comendo"
		"hen","cow","orchard":
			if target == "hen" and not bool(state.get("hen_fed", true)):
				return "" if hand == "Milho" else "Galinhas com fome · traga milho"
			if hand != "": return "Esvazie o cesto para recolher"
			var ready: float = state.fruit if target == "orchard" else state[target]
			if state.time < ready: return "Aguarde a próxima coleta · %d s" % ceili(ready-state.time)
	if FRUIT_SPOTS.has(target):
		if state.time < state.fallen[target]: return "Aguardando outro fruto cair"
		if hand != "": return "Esvazie o cesto para recolher"
	return ""

func hint_is_passive(id: int, target: String, tool: int = 0) -> bool:
	if unavailable_reason(id,target,tool) != "": return true
	var hand: String = hands.get(id,"")
	if target == "mix" and state.bowl != "" and hand != "" and not BLENDS.has(blend_key(state.bowl, hand)):
		return true
	if target == "pier":
		if state.jobs.has("pier"):
			if can_tend("pier"): return false
			return state.time < float(state.jobs["pier"].ready) or not hand.is_empty()
		return not hand.is_empty()
	if OFFERS.has(target): return not hand.is_empty() and not OFFERS[target].has(hand)
	if target == "market": return not hand.is_empty() and market_payout(hand) <= 0
	if recipes.has(target):
		if state.jobs.has(target):
			if can_tend(target): return false
			return state.time < state.jobs[target].ready or not hand.is_empty()
		return not recipes[target].has(hand)
	if target == "homestead":
		var tier := int(state.land_tier)
		return tier >= LAND_PRICES.size() or state.coins < LAND_PRICES[tier]
	if ALL_STOCK_PRICE.has(target):
		if not animal_unlocked(target): return true
		if not state.stock.has(target): return state.coins < ALL_STOCK_PRICE[target]
		var care := _animal_care(target)
		if bool(care.get("sick", false)): return hand not in HERB_SPOTS.values() and hand not in CROPS
		return state.time < state.stock[target] or (target in ["farm_hen","farm_duck"] and hand != "Milho") or (target in ["farm_pig","farm_goat","farm_sheep"] and hand not in CROPS)
	if target.begins_with("plot"):
		var index := target.trim_prefix("plot").to_int()
		if not plot_unlocked(index): return true
		var stage: int = state.plots[index].stage
		return (stage == 3 and hand != "Adubo") or (stage == 4 and hand != "") or (stage == 2 and state.water == 0)
	return false

func prompt(id: int, target: String, tool: int = 0, seed_type: int = -1) -> String:
	var reason := unavailable_reason(id,target,tool)
	if reason != "": return reason
	var hand: String = hands.get(id, "")
	if target == "homestead" or ALL_STOCK_PRICE.has(target): return homestead_prompt(id,target)
	if target == "builder":
		var info := builder_target_info()
		return "%s · %d moedas" % [info.label, int(info.cost)]
	if target == "tackle":
		var rod := int(state.get("rod_level", 1))
		return "Melhorar vara de pesca · Nv. %d → %d · %d moedas" % [rod, rod + 1, ROD_COST[rod]]
	if target == "diary":
		return "Registrar e salvar no diário da casa"
	if target == "compost":
		if state.jobs.has("compost"): return "Retirar adubo natural da composteira"
		var organic := hand == "Mistura desandada" or hand in CROPS or hand == "Manga" or hand in FRUIT_SPOTS.values() or hand in HERB_SPOTS.values() or hand in CULTIVOS.values()
		return "Compostar %s em adubo natural" % hand.to_lower() if organic else "Descartar %s na vila (reduz amizade)" % hand.to_lower()
	if target == "pier":
		if state.jobs.has("pier"):
			var job: Dictionary = state.jobs["pier"]
			if can_tend("pier"): return "Puxar fisgada agora! ★"
			return "Recolher peixe pescado" if state.time >= float(job.ready) else "Aguardando peixe morder..."
		return "Pescar no açude · Vara Nv. %d" % int(state.get("rod_level", 1))
	if OFFERS.has(target):
		if hand.is_empty(): return "Conversar com " + STALL_NAMES[target].get_slice(" · ",0)
		if OFFERS[target].has(hand): return "%s · vender %s por %d" % [STALL_NAMES[target],hand,OFFERS[target][hand]]
		return "%s · compra %s" % [STALL_NAMES[target],", ".join(OFFERS[target].keys())]
	if CULTIVOS.has(target.get_slice("/",0)): return "%s · colher %s" % [target.get_slice("/",0).capitalize(),str(CULTIVOS[target.get_slice("/",0)]).to_lower()]
	if FRUIT_SPOTS.has(target):
		return "Recolher %s do chão" % str(FRUIT_SPOTS[target]).to_lower()
	if HERB_SPOTS.has(target):
		return "Colher %s (erva do pajé)" % str(HERB_SPOTS[target]).to_lower()
	if NEIGHBORS.has(target):
		if hand != "": return "Presentear %s com %s" % [NPC_NAMES[target], hand.to_lower()]
		var rel_pts := int(state.get("relations", {}).get(target, 10))
		if target in MARRIAGEABLE and not bool(state.get("married", false)) and rel_pts >= 80 and state.coins >= MARRIAGE_RING_COST:
			return "Pedir %s em casamento (%d moedas)" % [NPC_NAMES[target], MARRIAGE_RING_COST]
		return {"gardener":"Conversar com a horticultora","weaver":"Conversar com o artesão","cook":"Conversar com a cozinheira"}[target]
	if target == "healer":
		if hand in HEALING_TEAS:
			return "Beber %s (restaurar disposição)" % hand.to_lower()
		if HERB_TEAS.has(hand):
			return "Trocar %s por %s" % [hand.to_lower(), str(HERB_TEAS[hand]).to_lower()]
		if hand == "" and not unwell(id) and get_energy_max() < MAX_ENERGY and state.coins >= TONIC_PRICE:
			return "Beber Tônico de Raiz (+2 energia máx.) · %d moedas" % TONIC_PRICE
		return "Pajé precisa de erva medicinal" if unwell(id) else "Conversar com o pajé"
	if target.begins_with("plot"):
		var index := target.trim_prefix("plot").to_int()
		if not plot_unlocked(index): return "Terreno à venda · consulte a placa"
		var p: Dictionary = state.plots[index]
		if hand == "Adubo" and (p.stage == 2 or p.stage == 3): return "Aplicar adubo natural"
		if p.stage == 2 and Weather.seconds_until_rain(state.time) <= 15:
			return "Regar ou aguardar a chuva" if state.water > 0 else "Aguarde a chuva ou busque água"
		if p.stage == 2 and state.water == 0: return "Busque água no poço"
		if p.stage == 4 and hand != "": return "Esvazie o cesto para colher"
		var chosen_crop: String = CROPS[seed_type] if (int(p.stage) == 1 and seed_type >= 0 and seed_type < CROPS.size()) else CROPS[int(p.crop)]
		var stage_prompt: String = ["Preparar a terra", "Escolher semente e plantar", "Regar o canteiro", "Crescendo · estágio %d/3" % plot_growth_stage(p), "Colher " + chosen_crop.to_lower()][int(p.stage)]
		if int(p.stage) == 1 and not crop_season_ok(seed_type if seed_type >= 0 else int(p.crop)):
			stage_prompt += " (fora de estação)"
		return stage_prompt
	if recipes.has(target):
		if state.jobs.has(target):
			var job: Dictionary = state.jobs[target]
			if can_tend(target): return "Mexer / virar %s no ponto! ★" % str(job.product).to_lower()
			if state.time >= job.ready and hand != "": return "Esvazie o cesto para retirar " + str(job.product).to_lower()
			return ("Retirar " if state.time >= job.ready else "Preparando ") + str(job.product).to_lower()
		if recipes[target].has(hand): return "Preparar " + str(recipes[target][hand][0]).to_lower()
		return {"mill":"Moinho · milho ou café", "press":"Prensa · massa, frutas ou leite (queijo)", "stove":"Fogão a lenha", "wash":"Tanque · traga mandioca", "grater":"Ralar milho ou mandioca lavada", "sieve":"Peneirar massa prensada", "pan":"Chapa · ovos, leite, queijo ou peixes", "oven":"Forno · massa de milho ou de broa"}[target]
	match target:
		"teacher": return "Conversar com a professora Célia"
		"well": return "Encher regador no poço · %d/%d" % [state.water,water_capacity()]
		"warehouse":
			var level := int(state.levels[clampi(tool,0,3)])
			var name: String = TOOL_NAMES[clampi(tool,0,3)]
			if level == 3: return "%s · nível máximo" % name
			return "Melhorar %s · Nv. %d → %d · %d moedas" % [name,level,level+1,UPGRADE_COST[level]]
		"hen": return "Alimentar galinhas com milho" if hand == "Milho" else "Recolher ovos"
		"cow": return "Tirar leite"
		"mix":
			if state.bowl == "": return "Colocar " + hand + " na tigela"
			if hand == "": return "Retirar " + str(state.bowl)
			var key := blend_key(state.bowl, hand)
			if BLENDS.has(key): return "Misturar · " + str(BLENDS[key])
			return "Mistura incompatível (insistir desperdiça)"
		"home": return "Chegar em casa" if state.family == "back" else "Chamar as crianças para a escola"
		"school": return "Buscar as crianças" if state.family == "school" else "Chegar à escola"
		"table": return "Beber " + hand.to_lower() if hand in HEALING_TEAS else "Servir a refeição"
		"bed": return "Dormir até amanhecer (06:30)"
		"orchard": return "Colher manga"
		"tray":
			if hand == "":
				return "Retirar " + str(state.tray.back()) if not state.tray.is_empty() else "Mesa compartilhada vazia"
			return "Mesa compartilhada cheia" if state.tray.size() >= TRAY_CAPACITY else "Colocar " + hand
		"storage": return "Guardar " + hand if hand != "" else "Depósito · %d itens" % state.storage.size()
		"market":
			if hand == "":
				return "Dona Dica · restaurar banco por 15 moedas" if not state.upgrade and state.coins >= 15 else "Conversar com Dona Dica"
			var payout := market_payout(hand)
			if payout == 0: return "A feira compra pratos e farinha"
			var action := "Entregar" if hand == ORDERS[int(state.order)] else "Vender"
			return "Dona Dica · %s %s · %d moedas" % [action, hand, payout]
	return ""

func required_tool(target: String) -> int:
	if target == "well": return 2
	if target == "pier": return 4
	if not target.begins_with("plot"): return -1
	var index := target.trim_prefix("plot").to_int()
	if index < 0 or index >= state.plots.size(): return -1
	return [0,1,2,-1,3][int(state.plots[index].stage)]
