extends SceneTree

const Survival = preload("res://systems/survival.gd")
const Save = preload("res://systems/save.gd")
const Weather = preload("res://systems/weather.gd")
const Layout = preload("res://systems/placement.gd")

var failures := 0
var checks := 0

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ", title)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world := preload("res://scenes/village.tscn").instantiate()
	root.add_child(world)
	await physics_frame

	# 1. Prólogo de Sobrevivência Pura: nada pré-construído, sem arco inicial
	var s := Survival.new()
	check(s.life_stage() == 0 and s.life_stage_name() == "Criança" and is_equal_approx(s.life_scale(), 70.0), "Início na fase Criança (70 px)")
	check(not bool(s.state.book_found) and int(s.state.shelter_stage) == 0, "Casa abandonada inicia no estágio 0 sem Livro encontrado")
	check(s.has_tool(0) and not s.has_tool(1) and not s.has_tool(2) and not s.has_tool(3) and not s.has_tool(4) and Survival.TOOL_NAMES.size() == 5 and Survival.TOOL_NAMES[0] == "Mãos livres" and not "Enxada" in Survival.TOOL_NAMES, "Inicia apenas com Mãos livres — sem cesto, sem arco pronto nem ferramentas")
	check(not world.art.textures.has("basket"), "Sprite do cesto removido completamente do atlas")
	check(not Layout.SITES.has("craft_bench") and not Layout.SITES.has("oven"), "Bancada física e forno fixo removidos do cenário inicial")
	check(s.state.campfires.is_empty(), "Sem fogueiras fixas pré-prontas (posicionamento livre)")
	for bk: String in Survival.BUILD_COSTS:
		check(not s.station_built(bk), "Estação externa inicia não construída: " + bk)
	check(not s.plot_unlocked(0) and s.state.storage.is_empty(), "Roçado inicia bloqueado e sem itens grátis")
	check(not bool(world.wildlife.shoot_arrow(1, Vector2(500, 500), Vector2.RIGHT, s).get("hit", false)), "Impede disparar flecha sem ter construído o arco indígena")

	# Encontrar o Livro da Floresta na casa abandonada habilita o aprendizado de criação (uma única vez)
	var book_msg := s.act(1, "forest_book")
	check(bool(s.state.book_found) and "Livro da Floresta" in book_msg, "Encontrar o Livro da Floresta na casa abandonada")
	check(s.act(1, "forest_book").is_empty(), "Cliques repetidos no Livro da Floresta não repetem recompensa nem saber")
	check(s.state.book.has("Copaíba") and s.state.book.has("Jararaca"), "Livro da Floresta registra saberes iniciais")

	# 2. Construir ferramentas progressivamente no menu de Criação [B] (craft_tool_step)
	while int(s.state.tool_craft_stage) < Survival.TOOL_CRAFT_STEPS.size():
		s.add_item(1, "Material de abrigo", false, false, 1)
		var step_res := s.craft_tool_step(1)
		check(bool(step_res.get("ok", false)), "Aplicar material na Criação [B]")
	check(s.has_tool(3) and s.has_tool(1) and s.has_tool(2) and s.has_tool(4), "Todas as 5 ferramentas (incluindo Arco indígena [5]) construídas no menu [B]")
	check(s.plot_unlocked(0), "Roçado desbloqueado após preparar as Mudas nativas (sem enxada)")

	# 3. Clima Amazônico (Dia 1 seco, 1 pancada à tarde com aviso 30s a partir do Dia 2)
	check(Weather.season_name(0.0) == "Cheia", "Estação inicial é a Cheia Amazônica")
	check(not Weather.raining(Weather.time_at(0, 860)), "Dia 1 é seco para aprender a fogueira sem surpresa")
	check(Weather.rain_coming(Weather.time_at(1, 840) - 20.0) and Weather.climate_kind(Weather.time_at(1, 840) - 20.0) == "Chuva chegando...", "Aviso de chuva 30s antes da pancada da tarde")
	var vazante_time := float(Weather.DAYS_PER_SEASON) * Weather.SECONDS_PER_DAY + 10.0
	check(Weather.season_name(vazante_time) == "Vazante", "Transição para a estação da Vazante")

	# 4. Fogueiras livres posicionáveis pelo jogador: construir, chuva da Cheia apagando, resina de breu e assados
	check(not world.land.can_place_world_object(Vector2(2460, 1190)), "Impede posicionar fogueira livre dentro do rio/igarapé")
	check(world.land.can_place_world_object(Vector2(660, 440)), "Permite escolher ponto livre válido na clareira para fogueira")
	s.add_item(1, "Lenha", false, false, 2)
	var placed_fire: Dictionary = s.place_campfire(1, Vector2(1745, 540), true)
	var fk := str(placed_fire.get("key", ""))
	check(bool(placed_fire.get("ok", false)) and s.campfire_built(fk) and not s.campfire_lit(fk), "Jogador posiciona fogueira apagada com 2× Lenha")
	check("Fogueira acesa" in s.act(1, fk) and s.campfire_lit(fk), "Interagir [E] na fogueira montada acende o fogo")
	s.state.time = Weather.time_at(1, 850)
	check(Weather.raining(s.state.time), "Temporal da tarde da Cheia ativo no Dia 2")
	s.tick(1.0)
	check(not s.campfire_lit(fk), "Chuva tropical apaga fogueira exposta sem resina")
	s.hands[1] = "Lenha"
	check("Chuva forte" in s.act(1, fk) and not s.campfire_lit(fk), "Impede acender só com lenha sob temporal")
	s.hands[1] = "Resina de breu"
	check("Resina" in s.act(1, fk) and s.campfire_lit(fk), "Resina de breu-branco acende e impermeabiliza fogueira na chuva")
	s.tick(5.0)
	check(s.campfire_lit(fk), "Fogueira com resina permanece acesa durante o temporal")

	# Assar peixe na fogueira com mecânica 'No ponto ★'
	s.hands[1] = "Tambaqui"
	check("Assando" in s.act(1, fk), "Colocar Tambaqui para assar na fogueira")
	s.tick(1.8)
	check(s.can_tend(fk) and "No ponto" in s.act(1, fk), "Virar peixe na brasa no ponto certo")
	s.tick(3.0)
	check("★" in s.act(1, fk) and s.inventory_total(1, "Peixe moqueado") >= 1 and s.hands.get(1, "") == "", "Retirar Peixe moqueado vai para a mochila sem auto-equipar")
	s.assign_item_to_usable(1, "Peixe moqueado", 0, true)
	check(s.hands.get(1, "") == "Peixe moqueado" and bool(s.state.special_hands.get(1, false)), "Selecionar Peixe moqueado ★ na barra de itens usáveis")

	# 5. Nutrição, Vigor, Veneno de Serpente/Lacraia e Cura com o Pajé na Aldeia Indígena
	var v := s.ensure_peer(1)
	v.hunger = 40.0
	check("comeu Peixe moqueado" in s.consume_hand(1) and float(v.hunger) > 85.0, "Consumir alimento escolhido na barra usável restaura Nutrição e Vigor")
	var bite_msg := s.apply_hazard_hit(1, "Jararaca")
	check("Picada de jararaca" in bite_msg and s.is_poisoned(1), "Picada de Jararaca aplica condição de Veneno")
	var hp_before_poison := float(v.hp)
	s.tick(4.0)
	check(float(v.hp) < hp_before_poison, "Veneno drena saúde ao longo do tempo")
	s.hands[1] = ""
	check(not s.act(1, "herb_copaiba_1").is_empty() and s.inventory_total(1, "Copaíba") >= 1, "Colher Copaíba guarda na mochila")
	s.assign_item_to_usable(1, "Copaíba", 0)
	var paje_msg := s.act(1, "healer")
	check("Pajé Raoni" in paje_msg and not s.is_poisoned(1) and is_equal_approx(float(v.hp), float(s.max_hp())), "Pajé Raoni cura veneno e restaura saúde ao receber erva medicinal")
	s.hands[1] = "Andiroba"
	check("Antídoto" in s.act(1, "healer") and s.inventory_total(1, "Antídoto da floresta") >= 1, "Pajé entrega Antídoto da Floresta na mochila quando o jogador está saudável")
	s.apply_hazard_hit(1, "Lacraia")
	s.assign_item_to_usable(1, "Antídoto da floresta", 0)
	check(s.is_poisoned(1) and not s.consume_hand(1).is_empty() and not s.is_poisoned(1), "Antídoto da Floresta selecionado na barra usável cura veneno de Lacraia em campo")

	# 6. Trocas na aldeia indígena e Restauração do Abrigo (0 -> 3) + Ciclo de Vida (0 -> 3)
	s.hands[1] = "Beiju de folha"
	check("material de abrigo" in s.act(1, "craftsman").to_lower() and s.inventory_total(1, "Material de abrigo") >= 1, "Artesão indígena troca comida tradicional por Material de abrigo na mochila")
	for target_stage in [1, 2, 3, 4, 5]:
		while int(s.state.shelter_stage) < target_stage:
			s.hands[1] = "Material de abrigo"
			check(not s.act(1, "shelter_work").is_empty(), "Aplicar material na reforma lenta rumo ao estágio %d" % target_stage)
	check(int(s.state.shelter_stage) == 5, "Casa evoluiu gradualmente pelos 6 estágios até Lar Restaurado da Floresta (Estágio 5)")

	var growth_test := Survival.new()
	check(growth_test.life_stage() == 0, "Fase 0: Criança")
	growth_test.act(1, "forest_book")
	growth_test.state.shelter_stage = 1
	growth_test.act(1, "bed")
	check(growth_test.life_stage() == 0, "Dormir uma noite não envelhece a criança")
	growth_test.state.time = 3.5 * Weather.SECONDS_PER_DAY
	growth_test._check_growth_milestone()
	check(growth_test.life_stage() == 1 and growth_test.life_stage_name() == "Jovem" and is_equal_approx(growth_test.life_scale(), 82.0), "Fase 1: Jovem (82 px)")
	growth_test.state.time = 7.5 * Weather.SECONDS_PER_DAY
	growth_test.state.shelter_stage = 3
	for lore_i in range(10): growth_test.state.book.append("Saber %d" % lore_i)
	growth_test._check_growth_milestone()
	check(growth_test.life_stage() == 2 and growth_test.life_stage_name() == "Adulto" and is_equal_approx(growth_test.life_scale(), 92.0), "Fase 2: Adulto (92 px)")
	growth_test.state.time = 12.5 * Weather.SECONDS_PER_DAY
	growth_test.state.shelter_stage = 5
	growth_test._check_growth_milestone()
	check(growth_test.life_stage() == 3 and growth_test.life_stage_name() == "Ancião" and is_equal_approx(growth_test.life_scale(), 88.0), "Fase 3: Ancião (88 px)")

	# Identidade visual estável: mesmo sobrevivente em todas as fases, sem enxada
	var ActorScript := preload("res://systems/actor.gd")
	for ap in range(4):
		var probe = ActorScript.new()
		probe.setup(world.art)
		probe.appearance = ap
		for ls in range(4):
			probe.life_stage = ls
			for act_name in ["", "build", "seed", "harvest"]:
				probe.activity = act_name
				probe.action_time = 0.3 if act_name != "" else 0.0
				probe.pose(Vector2.ZERO, 0.016, "")
				var fkey: String = probe.facing_key
				check(fkey.begins_with("surv%d_" % ap) and not "hoe" in fkey and ("kid" in fkey) == (ls <= 1), "Personagem %d fase %d mantém identidade (%s)" % [ap, ls, fkey])
		probe.free()
	check(not world.art.textures.has("hoe"), "Atlas sem sprite de enxada")
	check(world.art.textures.has("campfire_lit") and world.art.textures.has("campfire_unlit") and world.art.textures.has("arrow"), "Fogueiras limpas e flecha presentes no atlas")
	for npc_k: String in ["healer", "elder", "hunter_npc", "craftsman"]:
		check(world.art.textures.has(npc_k + "_portrait"), "Retrato dedicado de NPC presente: " + npc_k)
	world.hud.show_dialogue("healer", "Pajé Raoni · Teste RPG")
	check(world.hud.dialogue.visible and world.hud.portrait.texture == world.hud.art.textures["healer_portrait"] and "Curandeiro" in world.hud.speaker_role.text, "Diálogo estilo RPG exibe retrato e papel do Pajé")
	world.hud.close_dialogue()

	# Verificar corrida completa dos 4 personagens (criança e adulto), arco e pesca contínua
	var run_probe = ActorScript.new()
	run_probe.setup(world.art)
	for ap_run in [0, 1, 2, 3]:
		for ls_run in [0, 2]:
			run_probe.appearance = ap_run
			run_probe.life_stage = ls_run
			var seen_run := false
			var run_scales: Array[float] = []
			for _rs in range(8):
				run_probe.pose(Vector2(240, 0), 0.12, "")
				if "_run" in run_probe.facing_key:
					seen_run = true
					run_scales.append(run_probe.figure.scale.x)
			var scale_stable := not run_scales.is_empty()
			for sc: float in run_scales:
				if absf(sc - run_scales[0]) > 0.01:
					scale_stable = false
			check(seen_run and scale_stable and run_probe.facing_key.begins_with("surv%d_" % ap_run), "Corrida com passada ativa e escala uniforme para sobrevivente %d fase %d (%s)" % [ap_run, ls_run, run_probe.facing_key])
			run_probe.activity = "hunt"
			run_probe.action_duration = 0.5
			run_probe.action_time = 0.35
			run_probe.pose(Vector2.ZERO, 0.016, "")
			check("_bow" in run_probe.facing_key, "Animação de arco e flecha nativa para sobrevivente %d fase %d (%s)" % [ap_run, ls_run, run_probe.facing_key])
			run_probe.action_time = 0.0
			run_probe.activity = ""
			run_probe.fishing_active = true
			run_probe.fishing_biting = false
			run_probe.pose(Vector2.ZERO, 0.016, "")
			check("_fish2" in run_probe.facing_key, "Pesca mantém personagem segurando vara (%s)" % run_probe.facing_key)
			run_probe.fishing_biting = true
			run_probe.pose(Vector2.ZERO, 0.016, "")
			check("_fish3" in run_probe.facing_key, "Fisgada muda vara para posição de puxar (%s)" % run_probe.facing_key)
			run_probe.fishing_active = false
			run_probe.fishing_biting = false
	run_probe.free()

	# Verificar alinhamento da porta da cabana, troca rápida e remoção de fogueira/instrumentos fixos sem sentido
	check(absf((Layout.SITES.home[0].x + float(world.land.doorways.home)) - Layout.HOME_PORCH.x) <= 2.0, "Entrada da cabana alinhada exatamente com os degraus/porta")
	for st_i in range(6):
		check(world.art.textures.has("cabin_stage_%d" % st_i), "Sprite progressivo da casa carregado: cabin_stage_%d" % st_i)
	for nonsense_k: String in ["mix", "pan", "campfire", "camp_east", "camp_south"]:
		check(not Layout.SITES.has(nonsense_k), "Instrumento ou ponto fixo removido do cenário: " + nonsense_k)
	world.hud.toggle_avatar_picker()
	check(world.hud.avatar_picker.visible, "Seletor rápido de personagem abre em jogo sem voltar ao menu")
	world.hud.picker_cards[2].pressed.emit()
	check(not world.hud.avatar_picker.visible and world.actors[1].appearance == 2 and int(world.farm.state.avatar) == 2, "Troca de personagem em jogo atualiza sobrevivente imediatamente")

	# 7. Remoção das estações legadas/fixas, Forno de barro posicionável pelo jogador, Cuia d'água e hidratação
	for legacy_k: String in ["storage", "wash", "grater", "press", "sieve", "compost", "oven", "craft_bench"]:
		check(not Layout.SITES.has(legacy_k) and not Survival.BUILD_COSTS.has(legacy_k), "Estação legada/fixa removida do cenário: " + legacy_k)
	check(Survival.TOOL_ICONS[1] == "water_gourd" and world.art.textures.has("water_gourd"), "Ferramenta de água usa ícone próprio da cuia amazônica (sem regador)")

	var cook := Survival.new()
	cook.act(1, "forest_book")
	cook.state.shelter_stage = 2
	cook.add_item(1, "Argila", false, false, 3)
	cook.add_item(1, "Pedra", false, false, 2)
	var oven_placed := cook.place_station(1, "forno_lenha", Vector2(540, 460))
	var oven_key := str(oven_placed.get("key", ""))
	check(bool(oven_placed.get("ok", false)) and oven_key != "", "Forno de barro construído e posicionado livremente com 3× Argila e 2× Pedra")
	cook.add_item(1, "Mandioca", false, false, 1)
	var f_rec := cook.start_station_recipe(1, oven_key, "farinha_dagua")
	check(bool(f_rec.get("ok", false)), "Iniciar preparo de Farinha d'água no Forno de barro posicionável")
	cook.tick(5.0)
	check(not cook.collect_station_job(1, oven_key).is_empty() and cook.inventory_total(1, "Farinha d'água") >= 1, "Farinha d'água pronta no Forno de barro")

	# 7B. 8 Utensílios, 16 Estações primitivas compartilhadas e todas as 20 receitas brasileiras
	check(cook.station_defs().size() == 16 and cook.utensil_defs().size() == 8, "16 estações primitivas e 8 kits de ferramentas carregados de culinary.json")
	for ud: Dictionary in cook.utensil_defs():
		for m_k: String in ud.get("cost", {}):
			cook.add_item(1, m_k, false, false, int(ud.cost[m_k]))
		var cu := cook.craft_utensil(1, str(ud.id))
		check(bool(cu.get("ok", false)) and cook.has_utensil(str(ud.id)), "Utensílio artesanal criado: " + str(ud.name))

	var all_stations_built := {}
	for s_i in range(cook.station_defs().size()):
		var sd: Dictionary = cook.station_defs()[s_i]
		for m_k: String in sd.get("cost", {}):
			cook.add_item(1, m_k, false, false, int(sd.cost[m_k]))
		var spos := Vector2(680 + (s_i % 4) * 90, 820 + (s_i / 4) * 90)
		var ps := cook.place_station(1, str(sd.id), spos)
		check(bool(ps.get("ok", false)), "Estação primitiva instalável no cenário: " + str(sd.name))
		all_stations_built[str(sd.id)] = str(ps.get("key", ""))

	var brazilian_20 := [
		"pamonha", "curau_de_milho", "canjica", "bolo_de_fuba", "pao_de_queijo",
		"feijao_tropeiro", "feijoada", "arroz_carreteiro", "galinhada", "baiao_de_dois",
		"vaca_atolada", "tutu_de_feijao", "moqueca_de_peixe", "acaraje", "tapioca",
		"cuscuz_nordestino", "escondidinho_de_carne_seca", "doce_de_abobora", "cocada", "pe_de_moleque"
	]
	for rid: String in brazilian_20:
		var rdef: Dictionary = cook.recipe_by_id(rid)
		check(not rdef.is_empty(), "Receita brasileira definida: " + rid)
		var st_id: String = str(rdef.stations[0])
		var st_key: String = str(all_stations_built.get(st_id, "oven"))
		for ing_k: String in rdef.ingredients:
			cook.add_item(1, ing_k, false, false, int(rdef.ingredients[ing_k]))
		cook.add_item(1, "Lenha", false, false, 1)
		var started := cook.start_station_recipe(1, st_key, rid)
		check(bool(started.get("ok", false)), "Iniciar preparo multi-ingrediente de " + str(rdef.out))
		cook.tick(float(rdef.time) + 1.0)
		var col_msg := cook.collect_station_job(1, st_key)
		check(str(rdef.out) in col_msg and cook.inventory_total(1, str(rdef.out)) >= 1, "Produzir e recolher prato brasileiro: " + str(rdef.out))

	# Hidratação no riacho (com mãos livres), no lago (pier com Cabaça) e consumo da Cabaça
	var sip := Survival.new()
	var sv := sip.ensure_peer(1)
	sv.stamina = 20.0
	sv.hp = 60.0
	check("água fresca" in sip.act(1, "stream_water", 0) and float(sv.stamina) > 40.0 and float(sv.hp) > 65.0, "Beber água fresca direto no riacho com mãos livres restaura vigor e saúde")
	sip.unlock_tool(1)
	sip.state.water = 0
	check("abastecida" in sip.act(1, "pier", 1) and int(sip.state.water) == sip.water_capacity(), "Pegar água no lago (trapiche) abastece a Cabaça d'água")
	sv.stamina = 18.0
	check("cabaça" in sip.drink_from_gourd(1) and int(sip.state.water) == sip.water_capacity() - 1 and float(sv.stamina) > 40.0, "Beber da Cabaça d'água consome dose e restaura vigor")

	# 8. Fauna Animada (Onça 4 quadros), Fuga na Infância e Caça após construir o Arco
	check(world.wildlife.entities.size() >= 8, "Fauna amazônica instanciada no mundo")
	var boars := 0
	for animal: Dictionary in world.wildlife.entities:
		if animal.species == "Javali":
			boars += 1
			check(world.land.zone_for_point(animal.home) == "varzea" and animal.meat == "Carne suína", "Javali da várzea fornece o ingrediente das receitas")
	check(boars == 3 and not world.land.anchors.has("curral_porcos"), "Barreiro com três javalis substitui a coleta no tanque")
	var jaguar_idx := -1
	var prey_idx := -1
	for i in range(world.wildlife.entities.size()):
		if world.wildlife.entities[i].species == "Onça-pintada": jaguar_idx = i
		if world.wildlife.entities[i].species == "Cutia": prey_idx = i
	check(jaguar_idx >= 0 and prey_idx >= 0, "Onça-pintada e Cutia presentes na floresta")

	# Verificar transição real de quadros de caminhada da onça-pintada (onca_0..onca_3)
	var seen_jaguar_frames := {}
	world.actors[1].position = Vector2(1320, 1520)
	for step_i in range(18):
		world.farm.tick(0.12)
		world.wildlife.tick(0.12, world.farm, world.actors, world.land.anchors, Callable(world.land, "inside_building"))
		seen_jaguar_frames[world.wildlife.entities[jaguar_idx].frame_key] = true
	check(seen_jaguar_frames.size() >= 3, "Onça-pintada alterna quadros reais de caminhada ao se mover")

	var child_surv := Survival.new()
	child_surv.unlock_tool(4) # Após construir o arco na fase Criança
	var j_pos: Vector2 = world.wildlife.entities[jaguar_idx].pos
	var child_shot: Dictionary = world.wildlife.shoot_arrow(1, j_pos - Vector2(60, 0), Vector2.RIGHT, child_surv)
	check(bool(child_shot.hit) and "forte demais para uma criança" in str(child_shot.message), "Criança mesmo com arco não abate onça de frente — precisa fugir para a fogueira")
	var p_pos: Vector2 = world.wildlife.entities[prey_idx].pos
	var hunt_shot: Dictionary = world.wildlife.shoot_arrow(1, p_pos - Vector2(50, 0), Vector2.RIGHT, child_surv)
	check(bool(hunt_shot.get("killed", false)) and child_surv.inventory_total(1, "Carne de caça") >= 1 and int(child_surv.state.hunt_xp) > 0, "Caça com arco construído obtém Carne de caça na mochila e evolui XP de caça")

	# 9. Pesca no Igarapé (exige Vara construída) e Coleta de Biodiversidade
	var angler := Survival.new()
	check(angler.act(1, "pier", 3).is_empty(), "Impede pescar antes de construir a Vara de pesca")
	angler.unlock_tool(3)
	check(angler.act(1, "pier", 0).is_empty() and not angler.act(1, "pier", 3).is_empty(), "Pesca no igarapé exige Vara de pesca equipada")
	angler.tick(5.0)
	check(not angler.act(1, "pier", 3).is_empty() and angler.inventory_count(1) >= 1, "Peixe amazônico capturado no igarapé e guardado na mochila")
	for grove_k in ["acaizal", "castanhal", "cupuacuzal", "guaranazal"]:
		angler.hands[1] = ""
		check(not angler.act(1, grove_k).is_empty(), "Coleta nativa em " + grove_k)

	# 10. Acessibilidade em todas as 3 zonas (Mata, Várzea, Costa), Transições de Borda, Pontos Fixos, Ícones e Salvamento Atômico v15
	for removed_portal: String in ["portal_to_varzea", "portal_from_varzea", "portal_to_costa", "portal_from_costa"]:
		check(not Layout.SITES.has(removed_portal), "Portal clicável removido do cenário: " + removed_portal)
	check(Layout.ZONE_EXITS.size() == 4, "4 saídas automáticas de borda de trilha configuradas em ZONE_EXITS")
	for ek: String in Layout.ZONE_EXITS:
		var ec: Dictionary = Layout.ZONE_EXITS[ek]
		check(not (ec.rect as Rect2).has_point(ec.arrival), "Chegada de transição fora do gatilho de saída (" + ek + ")")
	check(Survival.new().state.placed_stations.is_empty(), "Zona 2 inicia selvagem sem descampado com estações pré-espalhadas")

	var spot_surv := Survival.new()
	spot_surv.add_item(1, "Argila", false, false, 8)
	spot_surv.add_item(1, "Pedra", false, false, 6)
	spot_surv.add_item(1, "Lenha", false, false, 4)
	var sp_ok := spot_surv.place_station(1, "forno_farinha", Layout.STATION_BUILD_SPOTS["spot_varzea_1"], "spot_varzea_1")
	var sp_dup := spot_surv.place_station(1, "pilao_madeira", Layout.STATION_BUILD_SPOTS["spot_varzea_1"], "spot_varzea_1")
	check(bool(sp_ok.get("ok", false)) and spot_surv.state.placed_stations.has("spot_varzea_1") and not bool(sp_dup.get("ok", false)), "Construção em marco fixo integrado funciona e impede duplicata no mesmo ponto")

	for k: String in world.land.anchors:
		var ap: Vector2 = world.land.anchors[k]
		var origin: Vector2 = Layout.SPAWN
		if k in Layout.HOME_INDOOR: origin = Layout.HOME_ENTRY
		elif ap.x >= 9600.0: origin = Layout.ZONE_EXITS.varzea_to_costa.arrival
		elif ap.x >= 6000.0: origin = Layout.ZONE_EXITS.mata_to_varzea.arrival
		var route: PackedVector2Array = world.paths.route(origin, ap)
		check(not route.is_empty() and route[-1].distance_to(ap) < 68.0, "Rota acessível até " + k)

	for item_name: String in Survival.ICON:
		var icon_k: String = Survival.ICON[item_name]
		check(world.art.textures.has(icon_k) and world.art.textures[icon_k].get_width() > 0, "Ícone válido para " + item_name)
	for c_item: String in s.culinary.get("item_icons", {}):
		var c_ik: String = str(s.culinary.item_icons[c_item])
		check(world.art.textures.has(c_ik) and world.art.textures[c_ik].get_width() > 0, "Ícone culinário válido para " + c_item)

	s.hands[1] = "Tacacá"
	s.state.special_hands[1] = true
	check(Save.write(s), "Gravação atômica de floresta.save (v15)")
	var recovered := Save.recover(Survival.new().state)
	check(int(recovered.shelter_stage) == 5 and recovered.storage.has("Tacacá") and int(recovered.special_storage.get("Tacacá", 0)) == 1 and recovered.campfires.has(fk), "Recuperação v15 preserva casa (estágio 5), fogueira livre e ★")
	check(Save.write(s), "Rotação de backup .bak")
	var corrupt := FileAccess.open(Save.slot_path(), FileAccess.WRITE)
	corrupt.store_var({"version": 0})
	corrupt.close()
	check(int(Save.recover(Survival.new().state).shelter_stage) == 5, "Recuperação automática pelo .bak após corrupção")

	# 11. Fome mais lenta (~0,12/s) e desmaio real ao zerar fome + vida
	var hunger_test := Survival.new()
	hunger_test.tick(10.0)
	var hv := hunger_test.ensure_peer(1)
	check(absf(float(hv.hunger) - 98.8) < 0.05, "Fome da criança cai a ~0,12/s (~14 min de 100 a 0)")
	hv.hunger = 0.0
	hv.hp = 1.5
	hunger_test.hands[1] = "Açaí"
	var f_evs: Array = hunger_test.tick(2.0)
	check(f_evs.size() == 1 and "fome" in str(f_evs[0].message) and hunger_test.hands.get(1, "") == "", "Fome zerada provoca desmaio ao amanhecer e perde item da mão")

	# 12. Roteiro jogado inicial (fogueira livre [B], primeira receita, ferramenta e 1ª etapa da casa)
	var rt := preload("res://scenes/village.tscn").instantiate()
	root.add_child(rt)
	await physics_frame
	rt.update_goal(1)
	check("Livro da Floresta" in rt.hud.destination.text, "Roteiro Passo 1: objetivo inicial aponta para a casa/Livro")
	check(not rt.farm.act(1, "forest_book").is_empty(), "Roteiro Passo 2: pega o Livro da Floresta")
	rt.update_goal(1)
	check("Açaí" in rt.hud.destination.text and "[R]" in rt.hud.destination.text, "Roteiro Passo 3a: orienta colher Açaí, barra usável e [R]")
	check(not rt.farm.act(1, "acaizal").is_empty() and rt.farm.inventory_total(1, "Açaí") >= 1 and rt.farm.hands.get(1, "") == "", "Roteiro Passo 3b: colhe Açaí na mochila sem usar automaticamente")
	rt.farm.assign_item_to_usable(1, "Açaí", 0)
	rt.update_goal(1)
	check("[R]" in rt.hud.destination.text, "Roteiro Passo 3c: destaca [R] para comer após escolher na barra usável")
	check(not rt.farm.consume_hand(1).is_empty(), "Roteiro Passo 3d: come Açaí escolhido com [R]")
	rt.update_goal(1)
	check("fogueira" in rt.hud.destination.text.to_lower(), "Roteiro Passo 4-5: orienta posicionar fogueira livre")
	rt.farm.act(1, "wood_clareira")
	rt.farm.act(1, "wood_norte")
	var rt_fire: Dictionary = rt.farm.place_campfire(1, Vector2(540, 540))
	var rt_fk := str(rt_fire.get("key", ""))
	check(bool(rt_fire.get("ok", false)) and not rt.farm.campfire_lit(rt_fk), "Roteiro Passo 5: fogueira posicionada inicia apagada")
	check("acesa" in rt.farm.act(1, rt_fk).to_lower() and rt.farm.campfire_lit(rt_fk), "Roteiro Passo 6: interagir acende a fogueira")
	rt.farm.act(1, "castanhal")
	rt.farm.assign_item_to_usable(1, "Castanha-do-pará", 0)
	check("Assando" in rt.farm.act(1, rt_fk), "Roteiro Passo 7a: coloca castanha na fogueira livre")
	rt.farm.tick(4.0)
	check("Castanha torrada" in rt.farm.act(1, rt_fk), "Roteiro Passo 7b: retira Castanha torrada")
	rt.farm.assign_item_to_usable(1, "Castanha torrada", 0)
	rt.farm.consume_hand(1)
	rt.farm.add_item(1, "Material de abrigo", false, false, 1)
	check("Cabaça" in str(rt.farm.craft_tool_step(1).get("msg", "")) and rt.farm.has_tool(1), "Roteiro Passo 8: constrói Cabaça d'água na Criação [B]")
	rt.farm.state.time = Weather.time_at(0, 1140)
	rt.farm.state.campfires[rt_fk].fuel = 120.0
	rt.farm.state.campfires[rt_fk].lit = true
	rt.land.refresh(rt.farm)
	rt.actors[1].position = rt.land.anchors[rt_fk] + Vector2(24, 0)
	for ent: Dictionary in rt.wildlife.entities:
		if ent.species == "Onça-pintada":
			ent.pos = rt.land.anchors[rt_fk] + Vector2(110, 0)
	var night_hp := float(rt.farm.ensure_peer(1).hp)
	for _st in range(8):
		rt.wildlife.tick(0.15, rt.farm, rt.actors, rt.land.anchors, Callable(rt.land, "inside_building"))
	check(is_equal_approx(float(rt.farm.ensure_peer(1).hp), night_hp), "Roteiro Passo 10: onça-pintada respeita a fogueira livre acesa e não morde")
	check("Bom dia" in rt.farm.act(1, "bed") and rt.farm.life_stage() == 0, "Roteiro Passo 11: dorme até Dia 2")
	for _m in range(2):
		rt.farm.hands[1] = "Material de abrigo"
		rt.farm.act(1, "shelter_work")
	check(int(rt.farm.state.shelter_stage) == 1, "Roteiro Passo 12: 1º estágio de reforma da casa concluído")
	rt.queue_free()

	# 13. Inventário Ilimitado Inteligente (expansão automática + pilhas sem teto) + Mochila/Carrossel
	var bag := Survival.new()
	check(not bag.act(1, "wood_clareira").is_empty(), "Mochila: coleta 1ª lenha")
	check(not bag.act(1, "wood_norte").is_empty(), "Mochila: coleta 2ª lenha")
	check(not bag.act(1, "acaizal").is_empty(), "Mochila: coleta Açaí")
	check(not bag.act(1, "herb_copaiba_1").is_empty(), "Mochila: coleta Copaíba")
	check(bag.inventory_count(1, "Lenha") == 2 and bag.inventory_count(1, "Açaí") == 1 and bag.inventory_count(1, "Copaíba") == 1, "Mochila empilha 2× Lenha + Açaí + Copaíba")
	for ui in range(35):
		bag.add_item(1, "ItemTeste_%d" % ui, false, false, 1)
	bag.add_item(1, "Milho verde", false, false, 250)
	check(bag.ensure_inventory(1).size() >= 36 and bag.inventory_total(1, "Milho verde") == 250 and bag.has_space_for(1, "Qualquer"), "Inventário ilimitado expande slots (>35 tipos) e empilha 250 unidades no mesmo espaço")
	check(bag.consume_hand(1).is_empty(), "Sem item na barra usável, [R] não consome automaticamente da mochila")
	bag.assign_item_to_usable(1, "Açaí", 0)
	check("comeu açaí" in bag.consume_hand(1).to_lower() and bag.inventory_count(1, "Açaí") == 0, "Após arrastar para barra usável e selecionar, [R] consome alimento escolhido")
	check(Save.write(bag), "Gravação atômica v15 preserva inventário expandido")
	var rec_bag := Survival.new()
	rec_bag.state = Save.recover(rec_bag.state)
	check(rec_bag.inventory_total(1, "Milho verde") == 250 and rec_bag.ensure_inventory(1).size() >= 36, "Recuperação v15 restaura inventário ilimitado completo")

	# 14. Bananeira, Pedra, Forno de barro posicionável e Save Slot 2
	var nat := Survival.new()
	nat.act(1, "forest_book")
	check(not nat.act(1, "bananal").is_empty() and nat.inventory_count(1, "Banana-da-terra") == 1, "Bananeiras da mata permitem colher Banana-da-terra")
	nat.add_item(1, "Lenha", false, false, 2)
	var nat_f: Dictionary = nat.place_campfire(1, Vector2(600, 600))
	var nat_fk := str(nat_f.get("key", ""))
	nat.act(1, nat_fk)
	nat.assign_item_to_usable(1, "Banana-da-terra", 0)
	check("Assando" in nat.act(1, nat_fk), "Assar Banana-da-terra na fogueira livre")
	nat.tick(4.0)
	check("Banana assada" in nat.act(1, nat_fk), "Retirar Banana assada pronta da fogueira livre")
	check(not nat.act(1, "clay_igarape_1").is_empty() and nat.inventory_count(1, "Argila") == 1, "Colher Argila na margem do igarapé")
	check(not nat.act(1, "clay_igarape_2").is_empty() and nat.inventory_count(1, "Argila") == 2, "Empilhar 2× Argila na mochila")
	check(not nat.act(1, "clay_igarape_3").is_empty() and nat.inventory_count(1, "Argila") == 3, "Empilhar 3× Argila na mochila")
	check(not nat.act(1, "pedra_clareira").is_empty() and nat.inventory_count(1, "Pedra") >= 2, "Colher Pedra nos afloramentos da clareira")
	var nat_oven := nat.place_station(1, "forno_lenha", Vector2(560, 480))
	check(bool(nat_oven.get("ok", false)) and nat.state.placed_stations.has(str(nat_oven.get("key", ""))), "Construir e posicionar Forno de barro com 3× Argila e 2× Pedra")
	nat.state.avatar = 1
	nat.state.playtime = 325.0
	check(Save.write(nat, 1), "Gravar jornada no Slot 2 do Cartão de Memória")
	var sum2 := Save.slot_summary(1, Survival.new().state)
	check(bool(sum2.exists) and int(sum2.avatar) == 1 and int(sum2.playtime) >= 325, "Resumo do Slot 2 exibe personagem (Tainá) e tempo de jogo")
	Save.erase_save(1)
	check(not Save.has_save(1), "Apagar Slot 2 limpa o registro do Cartão de Memória")

	# 15. Interação real com o Pajé Raoni (abre diálogo RPG ao curar/entregar erva, oculta dica inferior e vira NPC)
	world.actors[1].position = world.land.anchors["healer"] + Vector2(-46, 12)
	world.farm.apply_hazard_hit(1, "Jararaca")
	world.farm.hands[1] = "Copaíba"
	world.hud.close_dialogue()
	check(world.perform(1, "healer", 0) and not world.farm.is_poisoned(1), "Executar interação real com o Pajé Raoni cura veneno")
	world.hud.refresh(world.farm, 1, "healer", "E")
	check(world.hud.dialogue.visible and world.hud.portrait.texture == world.hud.art.textures["healer_portrait"] and not world.hud.hint.visible, "Cura do Pajé abre diálogo RPG com retrato e oculta dica inferior")
	check(world.land.residents["healer"].flip_h, "Pajé Raoni vira o rosto em direção ao jogador à esquerda")
	world.hud.close_dialogue()
	check(world.land.nearest(world.land.anchors["healer"] - Vector2(0, 42), true) == "healer", "Clique sobre o corpo/rosto do Pajé seleciona o NPC")

	# 16. Nova HUD de 4 barras vitais (Saúde, Vigor, Hidratação, Nutrição) e barra de 9 espaços (5 ferramentas + 4 itens usáveis)
	check(world.hud.water_bar != null and world.hud.hotbar_slots.size() == 9, "HUD inicializa barra de hidratação e barra inferior de 9 espaços")
	world.farm.state.inventories[1] = world.farm._empty_inventory()
	world.farm.state.usable_bar[1] = world.farm._empty_usable_bar()
	world.farm.state.active_usable[1] = -1
	world.farm.hands[1] = ""
	world.farm.state.selected_slot[1] = -1
	for _add_i in range(4):
		world.farm.add_item(1, "Lenha", false, false)
	world.hud.refresh(world.farm, 1, "", "E")
	check(not world.hud.hotbar_icons[5].visible and world.farm.hands.get(1, "") == "", "Coletar itens não preenche nem equipa automaticamente a barra usável")
	world.farm.assign_usable_slot(1, 0, 0)
	world.hud.refresh(world.farm, 1, "", "E")
	check(world.hud.hotbar_icons[5].visible and world.hud.hotbar_counts[5].text == "4", "Arrastar/vincular item para barra usável atualiza ícone e contador no espaço [6]")

	for bk: String in ["bananal", "bananal/1", "bananal/2", "bananal/3"]:
		check(world.land._dist_to_trails(world.land.anchors[bk]) >= 60.0, "Bananal fora da estrada de terra (" + bk + ")")
	var has_varzea_fauna := false
	var has_costa_fauna := false
	for ent: Dictionary in world.wildlife.entities:
		var eh: Vector2 = ent.home
		if eh.x >= 6000.0 and eh.x < 9600.0: has_varzea_fauna = true
		elif eh.x >= 9600.0: has_costa_fauna = true
	check(has_varzea_fauna and has_costa_fauna, "Fauna nativa pintada à mão presente em todas as 3 zonas")

	# 17. Histerese da corrida sem tremor ao esgotar vigor segurando Shift
	world.farm.ensure_peer(1).stamina = 3.0
	world.directions[1] = Vector2.RIGHT * 1.55
	world.sprint_exhausted.erase(1)
	var sprint_toggles := 0
	var prev_sprint := false
	for fi in range(30):
		var v_chk: Dictionary = world.farm.ensure_peer(1)
		if float(v_chk.stamina) <= 2.0: world.sprint_exhausted[1] = true
		elif bool(world.sprint_exhausted.get(1, false)) and float(v_chk.stamina) >= 18.0: world.sprint_exhausted[1] = false
		var active_now := not bool(world.sprint_exhausted.get(1, false)) and float(v_chk.stamina) > 2.0
		if fi > 0 and active_now != prev_sprint: sprint_toggles += 1
		prev_sprint = active_now
		if active_now:
			v_chk.stamina = maxf(0.0, float(v_chk.stamina) - 0.1 * 7.5)
			world.farm.tick(0.1, [], true, [1])
		else:
			world.farm.tick(0.1, [], true, [])
	check(sprint_toggles <= 1 and bool(world.sprint_exhausted.get(1, false)), "Histerese trava corrida na fadiga sem oscilar andar/correr (%d trocas)" % sprint_toggles)

	# 18. Habilidade Culinária, Buffs Temporários, Missões, Conquistas e Migração Save v15 -> v16
	var mq := Survival.new()
	check(mq.cook_level() == 1 and str(mq.current_active_quest().get("id", "")) == "q_book", "Jornada inicia com Culinária Nv.1 e missão ativa O Livro Esquecido")
	mq.act(1, "forest_book")
	check("q_book" in mq.state.quests_completed and "ach_book" in mq.state.achievements, "Livro da Floresta conclui q_book e desbloqueia ach_book")
	check(str(mq.state.active_quest) == "q_first_fire" and int(mq.state.get("lore_xp", 0)) >= 12, "q_book concede bônus de Saberes e avança missão ativa para q_first_fire")
	check(not mq.pending_toasts.is_empty(), "Progresso gera fila de notificações toast para HUD")

	# Buffs de refeições + redução de vigor + velocidade + nutrição
	mq.add_item(1, "Pamonha", true, false, 1)
	mq.assign_item_to_usable(1, "Pamonha", 0, true)
	var stam_before := float(mq.ensure_peer(1).stamina)
	mq.consume_hand(1)
	check(str(mq.active_buff(1).get("kind", "")) == "vigor", "Pamonha concede efeito temporário Vigor da Mata")
	mq.ensure_peer(1).stamina = stam_before
	mq.spend_stamina(1, 10.0)
	check(is_equal_approx(float(mq.ensure_peer(1).stamina), stam_before - 7.0), "Vigor da Mata reduz gasto de vigor em 30%")

	mq.add_item(1, "Tacacá", false, false, 1)
	mq.assign_item_to_usable(1, "Tacacá", 0)
	mq.consume_hand(1)
	check(str(mq.active_buff(1).get("kind", "")) == "agility" and is_equal_approx(mq.move_speed_mult(1), 1.14), "Tacacá concede Agilidade Ribeirinha (+14% velocidade)")

	mq.add_item(1, "Feijoada", false, false, 1)
	mq.assign_item_to_usable(1, "Feijoada", 0)
	mq.ensure_peer(1).hp = 50.0
	var hp_pre_fort := 50.0
	mq.consume_hand(1)
	mq.tick(5.0)
	check(str(mq.active_buff(1).get("kind", "")) == "fortitude" and float(mq.ensure_peer(1).hp) > hp_pre_fort, "Feijoada concede Corpo Forte e regenera saúde")

	# Exploração de zonas, conquista e persistência v16 + migração v15
	mq.mark_zone_visited("varzea", 1)
	mq.mark_zone_visited("costa", 1)
	check("q_varzea_expedition" in mq.state.quests_completed and "q_costa_expedition" in mq.state.quests_completed and "ach_zones_all" in mq.state.achievements, "Visitar Várzea e Costa conclui missões de expedição e ach_zones_all")
	mq.state.cook_xp = 15
	check(mq.cook_level() == 4 and mq.cook_speed_mult() < 0.80, "XP de culinária eleva cook_level e acelera preparo nas estações")
	check(Save.write(mq, 2), "Save v16 gravado corretamente no slot de teste")
	var rec_v16 := Save.recover(Survival.new().state, 2)
	check(int(rec_v16.get("version", 0)) == 16 and "q_book" in rec_v16.get("quests_completed", []) and "ach_zones_all" in rec_v16.get("achievements", []), "Load v16 preserva missões, conquistas e zonas visitadas")
	# Simular save legado v15 sem chaves novas
	var leg_v15 := Survival.new().state.duplicate(true)
	leg_v15["version"] = 15
	for nk: String in Save.V16_NEW_KEYS:
		leg_v15.erase(nk)
	check(Save.valid(leg_v15, Survival.new().state), "Save.valid aceita save legado v15 para retrocompatibilidade")
	var f_v15 := FileAccess.open(Save.slot_path(2), FileAccess.WRITE)
	if f_v15:
		f_v15.store_var(leg_v15)
		f_v15.close()
	var mig := Save.recover(Survival.new().state, 2)
	check(int(mig.get("version", 0)) == 16 and mig.has("quests_completed") and mig.has("achievements") and str(mig.active_quest) == "q_book", "Save.recover migra save v15 para v16 hidratando campos de missões e conquistas")
	Save.erase_save(2)

	# Aba Missões no Livro da Floresta
	world.hud.enter_village(2)
	world.hud.refresh(world.farm, 1, "", "E")
	check(world.hud.tabs.get_tab_count() == 6 and world.hud.mission_rows.get_child_count() == Survival.QUESTS.size(), "Livro da Floresta exibe nova aba Missões com 12 missões listadas")
	world.hud.achievements_btn.pressed.emit()
	check(world.hud.mission_rows.get_child_count() == Survival.ACHIEVEMENTS.size(), "Alternar para sub-aba Conquistas exibe 16 conquistas")
	world.hud.toggle()

	# 19. Iteração Evolutiva #1: Telegrafo de combate, Esquiva, Buff Descansado e Camera Trauma
	var evo_w := preload("res://systems/wildlife.gd").new()
	var evo_disp := Node2D.new()
	evo_w.build(evo_disp, world.art)
	var snake := {}
	for e: Dictionary in evo_w.entities:
		if e.id == "snake_1":
			snake = e
			break
	var evo_s := Survival.new()
	var dummy_actor := Node2D.new()
	dummy_actor.position = Vector2(snake.pos) + Vector2(18, 0)
	var evo_actors := {1: dummy_actor}
	var no_indoor := func(_b: String, _p: Vector2) -> bool: return false
	var evs1: Array[Dictionary] = evo_w.tick(0.05, evo_s, evo_actors, {}, no_indoor)
	check(float(snake.windup) > 0.0 and not evo_s.is_poisoned(1) and evs1.any(func(ev): return ev.kind == "telegraph"), "Fauna hostil realiza telegrafo (windup) antes de aplicar picada")
	dummy_actor.position = Vector2(snake.pos) + Vector2(95, 0)
	var evs_dodge: Array[Dictionary] = evo_w.tick(0.60, evo_s, evo_actors, {}, no_indoor)
	check(not evo_s.is_poisoned(1) and evs_dodge.any(func(ev): return ev.kind == "dodge"), "Jogador que sai do alcance durante windup esquiva com sucesso")
	snake.cooldown = 0.0
	snake.windup = 0.0
	dummy_actor.position = Vector2(snake.pos) + Vector2(14, 0)
	evo_w.tick(0.05, evo_s, evo_actors, {}, no_indoor)
	var evs_hit: Array[Dictionary] = evo_w.tick(0.60, evo_s, evo_actors, {}, no_indoor)
	check(evo_s.is_poisoned(1) and evs_hit.any(func(ev): return ev.kind == "bite"), "Permanecer ao alcance após telegrafo aplica o bote")
	dummy_actor.free()
	evo_disp.free()

	# Buff Descansado do abrigo + Trauma Camera Shake
	var rest_s := Survival.new()
	rest_s.act(1, "bed")
	check(not rest_s.is_rested(), "Rede em casa em ruínas (Estágio 0) não concede bônus Descansado")
	rest_s.state.shelter_stage = 2
	var rest_msg := rest_s.act(1, "bed")
	check(rest_s.is_rested() and "Descansado" in rest_msg, "Dormir em abrigo restaurado (Estágio >= 1) concede bônus Descansado")
	world.hud.steady.button_pressed = false
	world.cam_trauma = 0.0
	world.add_trauma(0.35)
	check(is_equal_approx(world.cam_trauma, 0.35), "Trauma da câmera registra impactos quando Câmera estável está desativada")
	world.hud.steady.button_pressed = true
	world.add_trauma(0.50)
	check(is_equal_approx(world.cam_trauma, 0.0), "Opção Câmera estável bloqueia tremor de trauma completamente")
	world.hud.steady.button_pressed = false

	# 20. Iteração Evolutiva #2: Mesa Comunitária (3 porções +25% buff) e Ecologia Sazonal Cheia vs. Vazante
	var tf := Survival.new()
	tf.add_item(1, "Feijoada", true, false, 1)
	tf.assign_item_to_usable(1, "Feijoada", 0, true)
	var serve_msg := tf.act(1, "table")
	check("3 porções" in serve_msg and int(tf.state.table_feast.get("servings", 0)) == 3, "Servir prato na mesa da cabana cria banquete comunitário de 3 porções")
	tf.ensure_peer(1).hunger = 30.0
	var eat1_msg := tf.act(1, "table")
	var bf1 := tf.active_buff(1)
	check("2 porções restantes" in eat1_msg and str(bf1.get("kind", "")) == "fortitude" and (float(bf1.until) - tf.state.time) > 200.0, "Comer porção da mesa reduz para 2 e aplica buff Corpo Forte estendido (+25%)")
	check(Save.write(tf, 2), "Save v16 grava mesa comunitária table_feast")
	var rec_tf := Save.recover(Survival.new().state, 2)
	check(int(rec_tf.get("table_feast", {}).get("servings", 0)) == 2, "Save.recover preserva porções servidas na mesa")
	Save.erase_save(2)
	tf.act(1, "table")
	var eat3_msg := tf.act(1, "table")
	check("última porção" in eat3_msg and tf.state.table_feast.is_empty(), "Consumir a 3ª porção esvazia a mesa da cabana")

	var eco := Survival.new()
	eco.unlock_tool(3)
	eco.state.time = 10.0 # Cheia
	eco.act(1, "pier", 3)
	var cheia_fish_dur := float(eco.state.jobs["pier"].duration)
	eco.act(1, "herb_copaiba_1")
	var cheia_herb_cd := float(eco.state.herbs["herb_copaiba_1"]) - float(eco.state.time)
	eco.state.time = float(Weather.DAYS_PER_SEASON) * Weather.SECONDS_PER_DAY + 20.0 # Vazante
	eco.state.jobs.erase("pier")
	eco.act(1, "pier", 3)
	var vazante_fish_dur := float(eco.state.jobs["pier"].duration)
	eco.act(1, "castanhal")
	var vazante_grove_cd := float(eco.state.groves["castanhal"]) - float(eco.state.time)
	check(cheia_fish_dur < vazante_fish_dur and cheia_herb_cd < Survival.HERB_INTERVAL, "Ecologia da Cheia acelera pesca e rebrota de ervas")
	check(vazante_grove_cd < float(Survival.GROVE_INTERVAL["castanhal"]), "Ecologia da Vazante acelera maturação de frutos e castanhas")

	# 21. Iteração Evolutiva #3: Encomenda Diária da Aldeia, Respeito e Diálogos Contextuais
	var vo := Survival.new()
	var ord0 := vo.daily_order()
	check(str(ord0.npc) == "elder" and str(ord0.item) == "Banana assada" and not bool(ord0.done), "Dia 1 inicia com Encomenda Diária da Anciã Yara (Banana assada)")
	vo.hands[1] = "Banana assada"
	var ord0_msg := vo.act(1, "elder")
	check("Anciã Yara" in ord0_msg and bool(vo.daily_order().done) and int(vo.state.village_trust) == 2 and vo.inventory_total(1, "Resina de breu") >= 2, "Entregar Encomenda do Dia recompensa mochila, sobe Respeito e marca dia concluído")
	vo.hands[1] = "Banana assada"
	var rep_msg := vo.act(1, "elder")
	check(not ("Gratidão" in rep_msg) and int(vo.state.village_trust) == 2, "Encomenda Diária não pode ser repetida no mesmo dia")
	vo.state.time = Weather.SECONDS_PER_DAY + 20.0
	var ord1 := vo.daily_order()
	check(str(ord1.npc) == "craftsman" and str(ord1.item) == "Argila" and not bool(ord1.done), "Dia seguinte alterna Encomenda para Artesão Iuri (Argila)")
	vo.state.village_trust = 9
	check(vo.village_trust_level() == 3, "Respeito da Aldeia alcança Nv. 3 com 9 pontos")
	vo.hands[1] = "Beiju de folha"
	var tr_msg := vo.act(1, "craftsman")
	check("2× material de abrigo" in tr_msg and vo.inventory_total(1, "Material de abrigo") >= 2, "Respeito Nv. 3 concede +1 bônus nas trocas com Artesão Iuri")
	check(Save.write(vo, 2), "Save v16 grava vínculo e encomenda da aldeia")
	var rec_vo := Save.recover(Survival.new().state, 2)
	check(int(rec_vo.get("village_trust", 0)) >= 9 and int(rec_vo.get("daily_order_done_day", -1)) == 0, "Save.recover preserva village_trust e daily_order_done_day")
	Save.erase_save(2)

	# 22. Iteração Evolutiva #4: Eventos Diários, Guia de Marcos de Vida e Vaga-lumes Noturnos
	var evs := Survival.new()
	var seen_ev_ids := []
	for d_i in range(5):
		evs.state.time = float(d_i) * Weather.SECONDS_PER_DAY + 20.0
		seen_ev_ids.append(evs.daily_event_id())
	check(seen_ev_ids == ["fish_school", "herbs_bounty", "grove_bounty", "serene_breeze", "steady_embers"], "Eventos Diários alternam pelos 5 fenômenos amazônicos")
	evs.state.time = 1.0 * Weather.SECONDS_PER_DAY + 20.0 # herbs_bounty
	evs.act(1, "herb_copaiba_1")
	check(evs.inventory_total(1, "Copaíba") == 2, "Evento Florada das Ervas rende 2× erva na coleta")
	evs.state.time = 3.0 * Weather.SECONDS_PER_DAY + 20.0 # serene_breeze
	var st_pre := float(evs.ensure_peer(1).stamina)
	evs.spend_stamina(1, 10.0)
	check(is_equal_approx(float(evs.ensure_peer(1).stamina), st_pre - 8.0), "Evento Brisa Serena reduz gasto de vigor em 20%")
	evs.state.time = 4.0 * Weather.SECONDS_PER_DAY + 20.0 # steady_embers
	evs.state.campfires["ev_fire"] = {"pos": [500.0, 500.0], "built": true, "lit": true, "fuel": 100.0, "resin": false}
	evs.tick(10.0)
	check(is_equal_approx(float(evs.state.campfires["ev_fire"].fuel), 93.5), "Evento Brasa Duradoura reduz consumo de lenha da fogueira em 35%")
	check("Jovem" in evs.next_life_milestone_note(), "Guia de progressão informa critérios para próxima fase de vida")
	world.wildlife.tick_ambient(0.1, Weather.time_at(0, 1200))
	check(world.wildlife.ambient_motes.size() == 6 and world.wildlife.ambient_motes[0].scale_amount_min >= 2.0, "Partículas ambientais alternam para vaga-lumes bioluminescentes à noite")

	# 23. Correções de inventário de utensílios, cabaça ao beber água, varal em terra firme e nado na água
	check(world.land.in_water(Vector2(2320, 1255)), "land.in_water identifica leito do igarapé")
	check(not world.land.in_water(Vector2(2150, 1270)), "Deque do trapiche permanece seco acima da água")
	check(not world.land.in_water(world.land.anchors["stream_water"]), "Ponto de beber água do igarapé fica na margem seca")
	check(not world.land.in_water(Vector2(2018, 1105)), "Varal de peixes do acampamento está posicionado em terra firme")
	check(not world.land.can_place_world_object(Vector2(2320, 1255)), "Construções continuam bloqueadas dentro da água")
	var swim_actor = world.actors[1]
	swim_actor.swimming = true
	swim_actor.pose(Vector2(65, 0), 0.08, "")
	check(swim_actor.figure.material != null and swim_actor.swim_ripple.visible and not swim_actor.shadow_sprite.visible, "Actor.pose aplica shader de nado, ondulação e oculta sombra na água")
	swim_actor.swimming = false
	swim_actor.pose(Vector2.ZERO, 0.05, "")
	check(swim_actor.figure.material == null and not swim_actor.swim_ripple.visible, "Ao sair da água, shader e ondulação de nado são removidos")
	var saved_tools: Array = world.farm.state.unlocked_tools.duplicate()
	world.farm.state.unlocked_tools = [0]
	world.feedback(1, "stream_water", "Água fresca", "water")
	check(swim_actor.activity == "pick", "Beber água sem Cabaça d'água construída usa mãos vazias (sem cabaça)")
	world.farm.state.unlocked_tools = [0, 1]
	world.feedback(1, "stream_water", "Encheu a cabaça", "water")
	check(swim_actor.activity == "pour", "Com Cabaça d'água construída, coleta de água exibe a cabaça")
	world.farm.state.unlocked_tools = saved_tools
	var u_defs: Array = world.farm.utensil_defs()
	check(u_defs.size() == 8, "Oficina define os 8 utensílios de trabalho")
	var first_u: Dictionary = u_defs[0]
	var uid := str(first_u.get("id", ""))
	var ucost: Dictionary = first_u.get("cost", {})
	for mat_k: String in ucost:
		world.farm.add_item(1, mat_k, false, false, int(ucost[mat_k]))
	var craft_res: Dictionary = world.farm.craft_utensil(1, uid)
	check(bool(craft_res.get("ok", false)) and world.farm.has_utensil(uid), "Utensílio pode ser fabricado na oficina")
	world.hud.refresh_inventory(world.farm, 1)
	check(world.hud.inv_utensil_buttons.has(uid) and world.hud.inv_utensil_buttons[uid].modulate == Color.WHITE and "1/8" in world.hud.inv_utensil_heading.text, "Mochila exibe utensílios de trabalho fabricados com destaque visual")
	world.farm.state.book_found = true
	world.actors[1].position = world.land.anchors["forest_book"] + Vector2(0, 14)
	check(not world.perform(1, "forest_book", 0), "world.perform impede repetir efeito de descoberta no Livro da Floresta")

	# 24. Posicionamento livre de equipamentos no cenário + rotação (flip_h) + fogueira com giro
	world.farm.add_item(1, "Lenha", false, false, 6)
	world.farm.add_item(1, "Cipó", false, false, 4)
	world.enter_placement_mode("campfire")
	check(world.placement_active and not world.placement_flip, "Modo posicionamento de fogueira permite giro interativo")
	world.toggle_placement_flip()
	check(world.placement_flip, "toggle_placement_flip gira fogueira antes de fixar")
	world.cancel_placement_mode()
	world.enter_placement_mode("moenda_cana")
	check(world.placement_active and not world.placement_flip, "Modo posicionamento de equipamento inicia com flip_h = false")
	world.toggle_placement_flip()
	check(world.placement_flip, "toggle_placement_flip gira equipamento para esquerda")
	world.toggle_placement_flip()
	check(not world.placement_flip, "toggle_placement_flip retorna equipamento para direita")
	world.cancel_placement_mode()

	# 24B. Vaca sem Balde de Ordenha não gera cestos nem animação; botão do forno diz 'Colocar Ingredientes'; [E] no vazio não consome itens
	world.actors[1].position = world.land.anchors["curral_vaca"] + Vector2(20, 0)
	world.actors[1].activity = ""
	for _cow_click in range(5):
		check(not world.perform(1, "curral_vaca", 0), "Cliques repetidos na vaca sem Balde de Ordenha são bloqueados")
	check(world.actors[1].activity != "harvest" and world.farm.inventory_count(1) >= 0, "Cliques na vaca não geram cesto nem animação de colheita")
	world.farm.add_item(1, "Açaí", false, false, 2)
	world.target = ""
	world.use_target()
	check(world.farm.inventory_total(1, "Açaí") == 2, "Pressionar [E] no vazio não usa nem consome itens da mochila automaticamente")
	world.hud.open_station_panel(world.farm, 1, "demo_forno", "forno_lenha")
	var found_colocar := false
	for b_node in world.hud.station_page.find_children("*", "Button", true, false):
		if (b_node as Button).text == "Colocar Ingredientes":
			found_colocar = true
			break
	check(found_colocar, "Botão do painel de forno/estação exibe exatamente 'Colocar Ingredientes'")
	world.hud.close_station_panel()
	world.hud.open_workshop(world.farm, 1, "stations")
	check(world.hud.workshop_page.visible, "Menu de Criação [B] abre com aba de Construções e Fogueira")
	world.hud.close_workshop()
	var free_st_pos := Vector2(740, 360)
	check(world.perform_place_station(1, "moenda_cana", free_st_pos, true), "Equipamento pode ser posicionado livremente em qualquer ponto seco com giro")
	var free_st_key := ""
	for sk_f: String in world.farm.state.get("placed_stations", {}):
		if str(world.farm.state.placed_stations[sk_f].get("type", "")) == "moenda_cana":
			free_st_key = sk_f
			break
	check(free_st_key != "" and bool(world.farm.state.placed_stations[free_st_key].get("flip_h", false)), "Orientação flip_h gravada no estado da estação")
	check(world.land.dyn_station_nodes.has(free_st_key) and world.land.dyn_station_nodes[free_st_key].get_node("Illustration").flip_h, "Sprite da estação no cenário reflete flip_h aplicado")
	world.farm.add_item(1, "Lenha", false, false, 6)
	world.farm.add_item(1, "Cipó", false, false, 4)
	check(not world.perform_place_station(1, "moenda_cana", Vector2(2320, 1255), false), "Equipamento continua bloqueado sobre a água do igarapé")
	check(Save.write(world.farm, 2), "Save grava estação posicionada livremente com flip_h")
	var rec_st := Save.recover(Survival.new().state, 2)
	check(bool(rec_st.get("placed_stations", {}).get(free_st_key, {}).get("flip_h", false)), "Save.recover preserva orientação flip_h da estação")
	Save.erase_save(2)

	# 25. Calendário com Mês e Dia (1..30) e Envelhecimento Natural + Aviso ao Acordar
	check(Weather.DAYS_PER_MONTH == 30 and Weather.DAYS_PER_SEASON == 30, "Meses e estações têm 30 dias")
	check(Weather.month_name(0.0) == "Jan" and Weather.day_of_month(0.0) == 1, "Início em Jan · Dia 01")
	var t_day30 := Weather.time_at(29, 360)
	var t_day31 := Weather.time_at(30, 360)
	check(Weather.month_name(t_day30) == "Jan" and Weather.day_of_month(t_day30) == 30 and Weather.season_name(t_day30) == "Cheia", "Dia 30 permanece em Cheia · Jan · Dia 30")
	check(Weather.month_name(t_day31) == "Fev" and Weather.day_of_month(t_day31) == 1 and Weather.season_name(t_day31) == "Vazante", "Dia 31 vira para Vazante · Fev · Dia 01")
	check(Weather.year_number(Weather.time_at(360, 360)) == 2 and Weather.month_name(Weather.time_at(360, 360)) == "Jan", "Após 12 meses inicia Ano 2 · Jan")
	world.hud.refresh(world.farm, 1, "", "E")
	check("Jan · Dia" in world.hud.date_label.text, "HUD superior exibe mês e dia formatados")
	var nat_age := Survival.new()
	nat_age.state.time = Weather.time_at(1, 360)
	nat_age._check_growth_milestone()
	check(nat_age.life_stage() == 0, "Envelhecimento natural não ocorre cedo demais (Dia 02 ainda Criança)")
	nat_age.pending_toasts.clear()
	nat_age.state.time = Weather.time_at(5, 360)
	nat_age._check_growth_milestone()
	check(nat_age.life_stage() == 1 and not nat_age.pending_toasts.is_empty(), "Envelhecimento natural alcança Jovem no Dia 06 e emite toast")
	nat_age.state.time = Weather.time_at(13, 360)
	nat_age._check_growth_milestone()
	check(nat_age.life_stage() == 2, "Envelhecimento natural alcança Adulto no Dia 14 mesmo sem reformar toda a casa")
	nat_age.state.time = Weather.time_at(23, 360)
	nat_age._check_growth_milestone()
	check(nat_age.life_stage() == 3, "Envelhecimento natural alcança Ancião no Dia 24")
	var sleep_age := Survival.new()
	sleep_age.state.time = Weather.time_at(4, 1200)
	var wake_msg := sleep_age.act(1, "bed")
	check(sleep_age.life_stage() == 1 and "amadureceu para a fase Jovem" in wake_msg, "Dormir na rede na virada de fase anuncia o amadurecimento ao acordar")

	print("%d verificações amazônicas, %d falhas." % [checks, failures])
	await create_timer(0.25).timeout
	world.queue_free()
	await process_frame
	quit(1 if failures else 0)
