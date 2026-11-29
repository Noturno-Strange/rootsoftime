extends RefCounted

const Weather = preload("res://systems/weather.gd")
const ORDER_BONUS := 3
# Receitas com mais etapas ou misturas rendem mais na feira.
const ARTISAN_PRICES := {"Arroz com pequi":10,"Creme de acerola":8,"Angu":7, "Pamonha":7, "Creme de manga":8, "Broa de milho":10,
	"Baião da vila":12, "Farinha de mandioca":13, "Beiju":13}

func sale_price(item: String) -> int:
	return ARTISAN_PRICES.get(item, 5 if item in MEALS else 0)

func market_payout(item: String, special: bool = false) -> int:
	var price := sale_price(item)
	if price <= 0: return 0
	if item == ORDERS[int(state.order)] and state.delivered + 1 >= state.quota:
		price += ORDER_BONUS
	if special: price += 3
	return price

const FRUIT_SPOTS := {"pequi_drop":"Pequi", "lime_drop":"Limão", "acerola_drop":"Acerola"}
const FALL_INTERVAL := {"pequi_drop":32.0,"lime_drop":24.0,"acerola_drop":20.0}
const HERB_SPOTS := {"herb_cidreira":"Erva-cidreira", "herb_camomila":"Camomila", "herb_alecrim":"Alecrim"}
const HERB_INTERVAL := 22.0
const NEIGHBORS := {
	"gardener":"No pomar a oeste das casas, procure os frutos maduros que caíram.",
	"weaver":"Eu cuido das cestarias. Leve um fruto por vez ou divida o transporte com a turma.",
	"cook":"Aqui fazemos arroz com pequi. Junte arroz cru e pequi na bancada e leve a mistura ao fogão."
}
const HARVEST_LIMIT := 10

func unwell(id: int) -> bool:
	return int(state.effort.get(id,0)) >= HARVEST_LIMIT

func sore(id: int) -> bool:
	return int(state.effort.get(id,0)) == HARVEST_LIMIT + 1

func record_harvest(id: int, from_bed: bool = false) -> void:
	if unwell(id): return
	var count := int(state.effort.get(id,0))+1
	state.effort[id] = count+1 if count == HARVEST_LIMIT and from_bed else count

const CROPS := ["Milho", "Mandioca", "Arroz", "Feijão"]
const GROW := [14, 20, 12, 16]
const MEALS := ["Angu", "Milho cozido", "Mandioca cozida", "Feijão de panela", "Arroz branco", "Doce de manga", "Ovos mexidos", "Leite quente", "Broa de milho", "Pamonha", "Beiju", "Baião da vila", "Creme de manga", "Arroz com pequi", "Sumo de limão", "Suco de acerola", "Geleia de acerola", "Creme de acerola", "Suco de uva", "Suco de jabuticaba", "Compota de uva", "Geleia de uva", "Calda de jabuticaba", "Geleia de jabuticaba", "Café coado", "Arroz de leite", "Creme de café", "Café com leite"]
const ORDERS := ["Angu","Pamonha","Baião da vila","Broa de milho","Doce de manga"]
var participants := 1
const BLENDS := {"Arroz|Leite":"Arroz com leite cru","Café coado|Leite":"Leite com infusão de café","Café coado|Fubá":"Mistura de café e fubá","Arroz|Pequi":"Arroz cru com pequi","Acerola|Leite":"Leite com acerola","Arroz branco|Feijão de panela":"Arroz e feijão", "Fubá|Ovos":"Massa de broa", "Leite|Manga":"Leite com manga"}
const ICON := {
 "Uva": "grapes", "Jabuticaba": "jabuticabas", "Café em coco": "cherries", "Pó de café": "food_07", "Café torrado": "food_03", "Mistura de café e fubá": "food_14", "Arroz com leite cru": "food_02", "Leite com infusão de café": "food_24", "Suco de uva": "terra_dish_0", "Suco de jabuticaba": "terra_dish_1", "Compota de uva": "terra_dish_2", "Geleia de uva": "terra_dish_3", "Calda de jabuticaba": "terra_dish_4", "Geleia de jabuticaba": "terra_dish_5", "Café coado": "terra_dish_6", "Arroz de leite": "terra_dish_9", "Creme de café": "terra_dish_8", "Café com leite": "terra_dish_7",
 "Adubo":"soil",
 "Erva-cidreira":"herb_cidreira_icon", "Camomila":"herb_camomila_icon", "Alecrim":"herb_alecrim_icon",
 "Pequi":"pequi_fruit","Limão":"lime_fruit","Acerola":"acerola_fruit",
 "Arroz cru com pequi":"pequi_rice","Arroz com pequi":"pequi_rice","Sumo de limão":"lime_drink",
 "Suco de acerola":"acerola_fruit","Geleia de acerola":"acerola_jam","Leite com acerola":"food_16","Creme de acerola":"food_29",
 "Milho": "food_00",
 "Mandioca": "food_01",
 "Arroz": "food_02",
 "Feijão": "food_03",
 "Manga": "food_04",
 "Ovos": "food_05",
 "Leite": "food_06",
 "Fubá": "food_07",
 "Mandioca lavada": "food_08",
 "Massa ralada": "food_09",
 "Massa prensada": "food_10",
 "Massa peneirada": "food_11",
 "Farinha de mandioca": "food_12",
 "Massa de milho": "food_13",
 "Massa de broa": "food_14",
 "Arroz e feijão": "food_15",
 "Leite com manga": "food_16",
 "Angu": "food_17",
 "Milho cozido": "food_18",
 "Mandioca cozida": "food_19",
 "Feijão de panela": "food_20",
 "Arroz branco": "food_21",
 "Doce de manga": "food_22",
 "Ovos mexidos": "food_23",
 "Leite quente": "food_24",
 "Broa de milho": "food_25",
 "Pamonha": "food_26",
 "Beiju": "food_27",
 "Baião da vila": "food_28",
 "Creme de manga": "food_29"
}
const TOOL_NAMES := ["Enxada","Sementes","Regador","Cesto"]
const UPGRADE_COST := [0,10,25]

func water_capacity() -> int:
	return 2 * int(state.levels[2])

func tool_reach(tool_idx: int) -> int:
	return [1, 2, 4][clampi(int(state.levels[clampi(tool_idx, 0, 3)]) - 1, 0, 2)]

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
			p.stage = 3
			p.ready = state.time + GROW[int(p.crop)]
		else:
			p.stage = stage + 1
		done += 1
	return done

const PLOTS_TOTAL := 20
const LAND_PRICE := 25
const LAND_PRICES := [25, 40, 60]
const STOCK_PRICE := {"farm_cat":5,"farm_hen":8,"farm_pig":12}
const CULTIVOS := {"vinhedo":"Uva","jabuticabal":"Jabuticaba","cafezal":"Café em coco"}
const SAFRA := {"vinhedo":28.0,"jabuticabal":32.0,"cafezal":38.0}
const STOCK_NAME := {"farm_cat":"gato","farm_hen":"galinha","farm_pig":"porco"}
const STALL_NAMES := {"market":"Dona Dica · cozinha", "fruit_stall":"Bento · frutas","grain_stall":"Luzia · roça","dairy_stall":"Zeca · ovos e leite"}
const GREETINGS := {
	"market":"Dona Dica · Tem prato feito? Traga o pedido da vila que eu pago um extra.",
	"fruit_stall":"Bento · Compro manga, pequi, limão e acerola. No pomar, procure os frutos caídos.",
	"grain_stall":"Luzia · Traga milho, arroz, feijão, mandioca ou fubá. Eu compro a sua colheita.",
	"dairy_stall":"Zeca · Leite fresco ou ovos no cesto? Pode trazer pra mim."
}
const OFFERS := {"fruit_stall":{"Uva":4,"Jabuticaba":4,"Manga":3,"Pequi":4,"Limão":3,"Acerola":3},
	"grain_stall":{"Café em coco":4,"Milho":2,"Arroz":2,"Feijão":3,"Mandioca":3,"Fubá":4},
	"dairy_stall":{"Ovos":4,"Leite":4}}

func plot_unlocked(index: int) -> bool:
	if index < 0 or index >= state.plots.size(): return false
	if index < 8: return true
	if index < 12: return int(state.land_tier) >= 1
	if index < 16: return int(state.land_tier) >= 2
	return int(state.land_tier) >= 3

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
	if not state.land: return ""
	if not state.stock.has(target):
		if state.coins < STOCK_PRICE[target]: return ""
		state.coins -= STOCK_PRICE[target]
		state.stock[target] = 0.0
		return "Chegou à terra: %s!" % STOCK_NAME[target]
	if state.time < state.stock[target]: return ""
	var hand: String = hands.get(id,"")
	match target:
		"farm_cat":
			state.effort.erase(id)
		"farm_hen":
			if hand != "Milho": return ""
			hands[id] = "Ovos"
			state.special_hands.erase(id)
		"farm_pig":
			if hand not in CROPS: return ""
			hands[id] = "Adubo"
			state.special_hands.erase(id)
	state.stock[target] = state.time + 35.0
	return {"farm_cat":"Carinho no gato · disposição recuperada.","farm_hen":"Galinha alimentada · ovos no cesto.","farm_pig":"Chiqueiro cuidado · adubo no cesto."}[target]

func homestead_prompt(id: int, target: String) -> String:
	if target == "homestead":
		var tier := int(state.land_tier)
		if tier >= LAND_PRICES.size(): return "Terra da família · expansão completa"
		var label: String = ["Comprar Terra", "Ampliar Lavoura (+4 canteiros)", "Horta Grande (+4 canteiros)"][tier]
		return "%s · %d/%d moedas" % [label, state.coins, LAND_PRICES[tier]]
	if not state.land: return "Compre a terra na placa"
	if not state.stock.has(target): return "Trazer %s · %d/%d moedas" % [STOCK_NAME[target],state.coins,STOCK_PRICE[target]]
	if state.time < state.stock[target]: return "%s descansando · %d s" % [str(STOCK_NAME[target]).capitalize(),ceili(state.stock[target]-state.time)]
	return {"farm_cat":"Acariciar o gato","farm_hen":"Dar milho à galinha e recolher ovos","farm_pig":"Dar uma colheita ao porco e recolher adubo"}[target]

const TRAY_CAPACITY := 4
var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/recipes.json"))
var state: Dictionary
var hands: Dictionary = {}

func _init() -> void:
	state = {"version":7, "safras":{}, "land":false, "land_tier":0, "stock":{}, "fallen":{"pequi_drop":0.0,"lime_drop":0.0,"acerola_drop":0.0}, "herbs":{"herb_cidreira":0.0,"herb_camomila":0.0,"herb_alecrim":0.0}, "special_hands":{}, "effort":{}, "levels":[1,1,1,1], "water":2, "tray":[], "served_item":"", "time":0.0, "plots":[], "jobs":{}, "storage":[], "coins":0, "sales":0, "served":0, "book":[], "fruit":0.0, "family":"home", "escort":0, "bell":0.0, "trips":0, "upgrade":false, "hen":0.0, "cow":0.0, "bowl":"", "order":0, "delivered":0, "quota":1, "feasts":0}
	for i in range(PLOTS_TOTAL):
		state.plots.append({"stage":0 if i<4 or i>=8 else (4 if i==4 else 3), "crop":i % CROPS.size(), "ready":0.0 if i<5 else float(4*i)})

func tick(delta: float) -> void:
	var rain_at: float = state.time + Weather.seconds_until_rain(state.time)
	state.time += delta
	for p: Dictionary in state.plots:
		if p.stage == 2 and state.time >= rain_at:
			p.stage = 3
			p.ready = rain_at + GROW[int(p.crop)]
		if p.stage == 3 and state.time >= p.ready:
			p.stage = 4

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

func act(id: int, target: String, tool: int = 0, seed_type: int = -1) -> String:
	var hand: String = hands.get(id, "")
	if target == "homestead" or STOCK_PRICE.has(target): return homestead_action(id,target)
	if CULTIVOS.has(target.get_slice("/",0)):
		if unavailable_reason(id,target,tool) != "": return ""
		hands[id] = CULTIVOS[target.get_slice("/",0)]
		state.special_hands.erase(id)
		state.safras[target] = state.time + SAFRA[target.get_slice("/",0)]
		record_harvest(id)
		return "%s no cesto." % hands[id]
	if OFFERS.has(target):
		if hand.is_empty(): return GREETINGS[target]
		if not OFFERS[target].has(hand): return ""
		var price: int = OFFERS[target][hand]
		state.coins += price
		state.sales += 1
		hands[id] = ""
		state.special_hands.erase(id)
		return "%s vendido · +%d moedas" % [hand,price]
	if FRUIT_SPOTS.has(target):
		if hand != "" or state.time < state.fallen[target]: return ""
		hands[id] = FRUIT_SPOTS[target]
		state.special_hands.erase(id)
		state.fallen[target] = state.time + FALL_INTERVAL[target]
		record_harvest(id)
		return "%s recolhido do chão." % hands[id]
	if HERB_SPOTS.has(target):
		if hand != "" or state.time < float(state.herbs.get(target, 0.0)): return ""
		hands[id] = HERB_SPOTS[target]
		state.special_hands.erase(id)
		state.herbs[target] = state.time + HERB_INTERVAL
		return "%s colhida para o pajé." % hands[id]
	if NEIGHBORS.has(target): return NEIGHBORS[target]
	if target == "healer":
		if hand in HERB_SPOTS.values():
			hands[id] = ""
			state.special_hands.erase(id)
			if unwell(id):
				state.effort.erase(id)
				return "Pajé · Com %s preparo um chá forte. Sua disposição foi restaurada!" % hand.to_lower()
			state.coins += 3
			return "Pajé · Obrigado pela %s fresca! Aceite 3 moedas pela ajuda." % hand.to_lower()
		if unwell(id):
			return "Pajé · Traga erva-cidreira, camomila ou alecrim da mata ao redor para eu preparar seu chá de cura."
		return "Pajé · Seja bem-vindo. Se sentir mal-estar na lida, colha uma erva medicinal e traga para mim."
	if target.begins_with("plot"):
		var index := target.trim_prefix("plot").to_int()
		if not plot_unlocked(index): return ""
		var p: Dictionary = state.plots[index]
		if hand == "Adubo" and p.stage == 3:
			p.stage = 4
			hands[id] = ""
			state.special_hands.erase(id)
			return "Terra adubada · colheita pronta."
		match int(p.stage):
			0: tend_row(index,0); return "Terra preparada."
			1:
				tend_row(index,1,seed_type)
				return "Sementes de %s na terra." % CROPS[int(p.crop)].to_lower()
			2:
				if state.water <= 0: return ""
				tend_row(index,2)
				return "Canteiro regado."
			4:
				if hand.is_empty():
					hands[id] = CROPS[int(p.crop)]
					state.special_hands.erase(id)
					p.stage = 0
					for extra in range(1,int(state.levels[3])): state.storage.append(hands[id])
					record_harvest(id,true)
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
			var is_special := bool(job.get("tended", false))
			if is_special: state.special_hands[id] = true
			else: state.special_hands.erase(id)
			if not state.book.has(job.product): state.book.append(job.product)
			state.jobs.erase(target)
			return ("%s especial no cesto! ★" if is_special else "%s no cesto.") % hands[id]
		if not recipes[target].has(hand): return ""
		var recipe: Array = recipes[target][hand]
		state.jobs[target] = {"product":recipe[0], "ready":state.time + float(recipe[1]), "duration":float(recipe[1]), "tended":false}
		hands[id] = ""
		state.special_hands.erase(id)
		return "Preparo iniciado."
	match target:
		"teacher":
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
			if tool < 0 or tool >= TOOL_NAMES.size(): return ""
			var level := int(state.levels[tool])
			if level >= 3 or state.coins < UPGRADE_COST[level]: return ""
			state.coins -= UPGRADE_COST[level]
			state.levels[tool] = level+1
			return "%s · nível %d" % [TOOL_NAMES[tool],level+1]
		"hen", "cow":
			if hand.is_empty() and state.time >= state[target]:
				hands[id] = "Ovos" if target == "hen" else "Leite"
				state[target] = state.time + 28.0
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
			if hand.is_empty(): return GREETINGS.market
		"table":
			if MEALS.has(hand) and state.family == "home":
				hands[id] = ""
				state.special_hands.erase(id)
				state.served_item = hand
				state.served += 1
				state.family = "eating"
				state.bell = state.time + 4
				return "Refeição servida para as crianças."
		"bed":
			var day := int((390.0 + state.time * 2.0) / 1440.0)
			var next_morning := float((day + 1) * 720)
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
	match target:
		"well":
			if state.water >= water_capacity(): return "Regador cheio"
		"warehouse":
			var level: int = state.levels[clampi(tool,0,3)]
			if level >= 3: return "Ferramenta no nível máximo"
			if state.coins < UPGRADE_COST[level]: return "Melhoria · %d de %d moedas" % [state.coins,UPGRADE_COST[level]]
		"storage":
			if hand.is_empty() and state.storage.is_empty(): return "Depósito vazio"
		"tray":
			if hand.is_empty() and state.tray.is_empty(): return "Mesa compartilhada vazia"
			if not hand.is_empty() and state.tray.size() >= TRAY_CAPACITY: return "Mesa compartilhada cheia"
		"mix":
			if state.bowl == "" and hand == "": return "Tigela vazia · traga um ingrediente"
			if state.bowl != "" and hand != "" and not BLENDS.has(blend_key(state.bowl,hand)): return "Essa mistura não combina · tigela com " + str(state.bowl)
		"table":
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
	if STOCK_PRICE.has(target):
		if not state.land: return true
		if not state.stock.has(target): return state.coins < STOCK_PRICE[target]
		return state.time < state.stock[target] or (target == "farm_hen" and hand != "Milho") or (target == "farm_pig" and hand not in CROPS)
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
	if target == "homestead" or STOCK_PRICE.has(target): return homestead_prompt(id,target)
	if OFFERS.has(target):
		if hand.is_empty(): return "Conversar com " + STALL_NAMES[target].get_slice(" · ",0)
		if OFFERS[target].has(hand): return "%s · vender %s por %d" % [STALL_NAMES[target],hand,OFFERS[target][hand]]
		return "%s · compra %s" % [STALL_NAMES[target],", ".join(OFFERS[target].keys())]
	if CULTIVOS.has(target.get_slice("/",0)): return "%s · colher %s" % [target.get_slice("/",0).capitalize(),str(CULTIVOS[target.get_slice("/",0)]).to_lower()]
	if FRUIT_SPOTS.has(target):
		return "Recolher %s do chão" % str(FRUIT_SPOTS[target]).to_lower()
	if HERB_SPOTS.has(target):
		return "Colher %s (erva do pajé)" % str(HERB_SPOTS[target]).to_lower()
	if NEIGHBORS.has(target): return {"gardener":"Conversar com a horticultora","weaver":"Conversar com o artesão","cook":"Conversar com a cozinheira"}[target]
	if target == "healer":
		if hand in HERB_SPOTS.values():
			return "Entregar %s ao pajé (%s)" % [hand.to_lower(), "curar indisposição" if unwell(id) else "+3 moedas"]
		return "Pajé precisa de erva medicinal" if unwell(id) else "Conversar com o pajé"
	if target.begins_with("plot"):
		var index := target.trim_prefix("plot").to_int()
		if not plot_unlocked(index): return "Terreno à venda · consulte a placa"
		var p: Dictionary = state.plots[index]
		if hand == "Adubo" and p.stage == 3: return "Adubar para antecipar a colheita"
		if p.stage == 2 and Weather.seconds_until_rain(state.time) <= 15:
			return "Regar ou aguardar a chuva" if state.water > 0 else "Aguarde a chuva ou busque água"
		if p.stage == 2 and state.water == 0: return "Busque água no poço"
		if p.stage == 4 and hand != "": return "Esvazie o cesto para colher"
		var chosen_crop: String = CROPS[seed_type] if (int(p.stage) == 1 and seed_type >= 0 and seed_type < CROPS.size()) else CROPS[int(p.crop)]
		return ["Preparar a terra", "Plantar " + chosen_crop.to_lower(), "Regar o canteiro", "Cultivo em crescimento", "Colher " + chosen_crop.to_lower()][int(p.stage)]
	if recipes.has(target):
		if state.jobs.has(target):
			var job: Dictionary = state.jobs[target]
			if can_tend(target): return "Mexer / virar %s no ponto! ★" % str(job.product).to_lower()
			if state.time >= job.ready and hand != "": return "Esvazie o cesto para retirar " + str(job.product).to_lower()
			return ("Retirar " if state.time >= job.ready else "Preparando ") + str(job.product).to_lower()
		if recipes[target].has(hand): return "Preparar " + str(recipes[target][hand][0]).to_lower()
		return {"mill":"Moinho · milho", "press":"Prensa · massa ralada, limão ou acerola", "stove":"Fogão a lenha", "wash":"Tanque · traga mandioca", "grater":"Ralar milho ou mandioca lavada", "sieve":"Peneirar massa prensada", "pan":"Chapa · ovos, leite ou massa peneirada", "oven":"Forno · massa de milho ou de broa"}[target]
	match target:
		"teacher": return "Conversar com a professora Célia"
		"well": return "Encher regador no poço · %d/%d" % [state.water,water_capacity()]
		"warehouse":
			var level := int(state.levels[clampi(tool,0,3)])
			var name: String = TOOL_NAMES[clampi(tool,0,3)]
			if level == 3: return "%s · nível máximo" % name
			return "Melhorar %s · Nv. %d → %d · %d moedas" % [name,level,level+1,UPGRADE_COST[level]]
		"hen": return "Recolher ovos"
		"cow": return "Tirar leite"
		"mix":
			if state.bowl == "": return "Colocar " + hand + " na tigela"
			if hand == "": return "Retirar " + str(state.bowl)
			return "Misturar · " + str(BLENDS[blend_key(state.bowl,hand)])
		"home": return "Chegar em casa" if state.family == "back" else "Chamar as crianças para a escola"
		"school": return "Buscar as crianças" if state.family == "school" else "Chegar à escola"
		"table": return "Servir a refeição"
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
	if not target.begins_with("plot"): return -1
	var index := target.trim_prefix("plot").to_int()
	if index < 0 or index >= state.plots.size(): return -1
	return [0,1,2,-1,3][int(state.plots[index].stage)]
