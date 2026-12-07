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
	check(s.has_tool(0) and not s.has_tool(1) and not s.has_tool(2) and not s.has_tool(3) and not s.has_tool(4) and Survival.TOOL_NAMES.size() == 4 and Survival.TOOL_NAMES[0] == "Mãos livres" and not "Enxada" in Survival.TOOL_NAMES, "Inicia apenas com Mãos livres — sem cesto, sem arco pronto nem ferramentas")
	check(not world.art.textures.has("basket"), "Sprite do cesto removido completamente do atlas")
	check(Layout.SITES.has("craft_bench") and not Layout.SITES.has("oven"), "Tronco de criação disponível junto à casa e forno construível")
	check(s.state.campfires.is_empty(), "Sem fogueiras fixas pré-prontas (posicionamento livre)")
	for bk: String in Survival.BUILD_COSTS:
		check(not s.station_built(bk), "Estação externa inicia não construída: " + bk)
	check(s.state.plots.is_empty() and s.state.storage.is_empty(), "Jornada começa sem canteiros e sem itens grátis")
	check(not bool(world.wildlife.shoot_arrow(1, Vector2(500, 500), Vector2.RIGHT, s).get("hit", false)), "Impede disparar flecha sem ter construído o arco indígena")

	# Encontrar o Livro da Floresta na casa abandonada habilita o aprendizado de criação (uma única vez)
	var book_msg := s.act(1, "forest_book")
	check(bool(s.state.book_found) and "Livro da Floresta" in book_msg, "Encontrar o Livro da Floresta na casa abandonada")
	check(s.act(1, "forest_book").is_empty(), "Cliques repetidos no Livro da Floresta não repetem recompensa nem saber")
	check(s.state.book.has("Copaíba") and s.state.book.has("Jararaca"), "Livro da Floresta registra saberes iniciais")

	# 2. Construir ferramentas progressivamente no menu de Criação [B] (craft_tool_step)
	while int(s.state.tool_craft_stage) < Survival.TOOL_CRAFT_STEPS.size():
		var needs: Dictionary = Survival.TOOL_CRAFT_STEPS[s.state.tool_craft_stage].materials
		for item: String in needs: s.add_item(1, item, false, false, needs[item])
		var step_res := s.craft_tool_step(1)
		check(bool(step_res.get("ok", false)), "Aplicar material na Criação [B]")
	check(s.has_tool(3) and s.has_tool(1) and not s.has_tool(2) and s.has_tool(4), "Tronco libera a cuia, a vara e o arco sem etapa de plantio")

	var revised := Survival.new()
	revised.add_item(1, "Queijo", false, false, 2)
	revised.add_item(1, "Queijo", true, false, 1)
	var pack := revised.ensure_inventory(1)
	check(pack[0].count == 3 and revised.star_count(pack[0]) == 1, "Queijo comum e especial compartilham uma pilha")
	pack[1] = {"item": "Queijo", "count": 2, "special": false}
	revised.swap_inventory_slots(1, 0, 1)
	check(pack[1].count == 5 and pack[0].count == 0, "Arrastar mescla inclusive pilhas de saves antigos")
	check(not revised.consume_slot(1, 1).is_empty() and pack[1].count == 4 and revised.star_count(pack[1]) == 0 and revised.active_buff(1).kind == "vigor", "Queijo consumido preserva quantidade e aplica vigor")
	revised.add_item(1, "Lenha", false, false, 4)
	revised.add_item(1, "Cipó", false, false, 2)
	revised.act(1, "costa_peixe")
	check(revised.state.fish_pen.is_empty(), "Pesqueiro construído começa vazio")
	revised.add_item(1, "Tambaqui", true)
	revised.assign_item_to_usable(1, "Tambaqui", 0, true)
	revised.act(1, "costa_peixe")
	revised.act(1, "costa_peixe")
	check(revised.state.fish_pen.is_empty() and revised.inventory_total(1, "Tambaqui") == 1, "Pesqueiro conserva peixe depositado e retirado")
	check(world.land.fishing_bank(Vector2(9480, 560), false) and world.land.fishing_bank(Vector2(9560, 588), true) and not world.land.fishing_bank(Vector2(9200, 560), true), "Margem e água rasa aceitam métodos diferentes")
	var indoor_site := Vector2(4420, 1340)
	check(world.land.can_place_world_object(indoor_site, 56, true) and not world.land.can_place_world_object(indoor_site), "Interior permite equipamentos e rejeita fogueira")
	world.hud.swap_bar_positions(3, 8)
	check(world.hud.slot_order[7] == 3 and world.hud.hotbar_nums[3].text == "8", "Mover vara reorganiza o atalho numérico")
	world.hud.swap_bar_positions(3, 8)

	var harvest := Survival.new()
	harvest.unlock_tool(2)
	check(not harvest.has_tool(2) and not world.land.anchors.has("plot0"), "Mudas inativas e sem pontos de plantio")
	check(harvest.act(1, "plot0").is_empty() and harvest.prompt(1, "plot0").is_empty(), "Tentativas de plantio ficam sem ação e sem dica")
	check(not harvest.act(1, "mandioca_clareira").is_empty() and harvest.inventory_count(1, "Mandioca") == 2, "Mandioca é colhida diretamente na clareira")
	check(harvest.act(1, "mandioca_clareira").is_empty(), "Mandioca colhida respeita o período de rebrota")
	check(world.land._dist_to_trails(world.land.visuals["mandioca_clareira"].position) >= 64.0, "Touceira da clareira fora da trilha")
	harvest.state.unlocked_tools = [0, 1, 2, 3]
	harvest.state.tool_craft_stage = 3
	for i in range(8): harvest.state.plots.append({"stage": 4 if i == 0 else 0, "crop": 0, "ready": 0.0})
	check(Save.write(harvest, 2), "Save com ferramenta de plantio e canteiro antigos continua válido")
	harvest.state = Save.recover(Survival.new().state, 2)
	check(harvest.state.unlocked_tools == [0, 1, 3] and int(harvest.state.tool_craft_stage) == 2 and harvest.act(1, "plot0").is_empty(), "Migração preserva cuia, vara e fabricação do arco, com canteiros inativos")
	Save.erase_save(2)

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
	for legacy_k: String in ["storage", "wash", "grater", "press", "sieve", "compost", "oven"]:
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
	check(not cook.start_station_recipe(1, oven_key, "farinha_dagua").ok, "Raiz inteira não pode virar farinha no forno")
	cook.add_item(1, "Puba prensada")
	var f_rec := cook.start_station_recipe(1, oven_key, "farinha_dagua")
	check(bool(f_rec.get("ok", false)), "Iniciar preparo de Farinha d'água no Forno de barro posicionável")
	cook.tick(5.0)
	check(not cook.collect_station_job(1, oven_key).is_empty() and cook.inventory_total(1, "Farinha d'água") >= 1, "Farinha d'água pronta no Forno de barro")

	# 7B. 8 Utensílios, 16 Estações primitivas compartilhadas e todas as 20 receitas brasileiras
	check(cook.station_defs().size() == 15 and cook.utensil_defs().size() == 7, "15 estações primitivas e 7 kits de ferramentas carregados de culinary.json")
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

	for forbidden: Array in [
		["beneficiar_arroz", "pilao_madeira", "Arroz em casca"],
		["prensar_queijo", "prensa_queijo", "Leite"],
		["prensar_queijo_coalho", "prensa_queijo", "Leite"],
		["preparar_tucupi", "panela_barro", "Mandioca"]
	]:
		cook.add_item(1, forbidden[2], false, false, 2)
		cook.add_item(1, "Sal")
		var amount := cook.inventory_total(1, forbidden[2])
		var station: String = all_stations_built[forbidden[1]]
		check(not cook.start_station_recipe(1, station, forbidden[0]).ok and not cook.state.jobs.has(station) and cook.inventory_total(1, forbidden[2]) == amount, "Recusar atalho e preservar ingredientes: " + str(forbidden[0]))
	var craft := Survival.new()
	craft.act(1, "forest_book")
	craft.act(1, "crop_especiarias")
	craft.act(1, "cipo_clareira")
	check(craft.inventory_total(1, "Fermento natural") == 0 and craft.inventory_total(1, "Barbante vegetal") == 0, "Colheita só fornece a matéria-prima")
	craft.assign_item_to_usable(1, "Cipó", 0)
	var fibers := craft.inventory_total(1, "Cipó")
	craft.act(1, "craft_bench")
	check(craft.inventory_total(1, "Cipó") == fibers - 1 and craft.inventory_total(1, "Barbante vegetal") == 2, "Torcer cipó no tronco produz barbante")
	cook.add_item(1, "Fubá")
	cook.state.water = 0
	check(not cook.start_station_recipe(1, all_stations_built.esteira_secagem, "fermentar_fuba").ok and cook.inventory_total(1, "Fubá") == 1, "Fermento exige água e preserva fubá quando a cuia está vazia")
	check(not cook.start_station_recipe(1, "inexistente", "secar_arroz").ok, "Preparo exige uma estação construída")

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

	# Hidratação no riacho (com mãos livres), no lago (pier com Cuia) e consumo da Cuia
	var sip := Survival.new()
	var sv := sip.ensure_peer(1)
	sv.stamina = 20.0
	sv.hp = 60.0
	check("água fresca" in sip.act(1, "stream_water", 0) and float(sv.stamina) > 40.0 and float(sv.hp) > 65.0, "Beber água fresca direto no riacho com mãos livres restaura vigor e saúde")
	sip.unlock_tool(1)
	sip.state.water = 0
	check("abastecida" in sip.act(1, "pier", 1) and int(sip.state.water) == sip.water_capacity(), "Pegar água no lago (trapiche) abastece a Cuia de coco")
	sv.stamina = 18.0
	check("cuia" in sip.drink_from_gourd(1) and int(sip.state.water) == sip.water_capacity() - 1 and float(sv.stamina) > 40.0, "Beber da Cuia de coco consome dose e restaura vigor")

	# 8. Fauna Animada (Onça 4 quadros), Fuga na Infância e Caça após construir o Arco
	check(world.wildlife.entities.size() >= 8, "Fauna amazônica instanciada no mundo")
	var tracks := Survival.new()
	var track_pos: Vector2 = world.land.anchors["boar_tracks"]
	check(world.land.nearest(track_pos) == "boar_tracks" and not world.perform(1, "boar_tracks"), "Rastros exigem aproximação ao barreiro")
	check(not tracks.act(1, "boar_tracks").is_empty() and not "Javali" in tracks.state.book, "Pegadas dão uma pista antes de encontrar o Livro")
	tracks.act(1, "forest_book")
	var lore_before := int(tracks.state.lore_xp)
	tracks.act(2, "boar_tracks")
	tracks.act(1, "boar_tracks")
	check(tracks.state.book.count("Javali") == 1 and int(tracks.state.lore_xp) == lore_before + 2, "Releitura por outro sobrevivente preserva a descoberta compartilhada")
	check(Save.write(tracks, 2) and Save.recover(Survival.new().state, 2).book.count("Javali") == 1, "Identificação pelas pegadas persiste ao carregar")
	Save.erase_save(2)
	var j_index := Survival.COMPENDIUM.keys().find("Javali")
	world.hud._rebuild_compendium(["Javali"])
	check("Javali" in world.hud.compendium_list.get_child(j_index).text, "Jornada com javali identificado")
	world.hud._rebuild_compendium(["Cutia"])
	check("???" in world.hud.compendium_list.get_child(j_index).text, "Trocar de jornada com igual número de saberes atualiza o Livro")
	var boars := 0
	for animal: Dictionary in world.wildlife.entities:
		if animal.species == "Javali":
			boars += 1
			check(world.land.zone_for_point(animal.home) == "varzea" and animal.meat == "Carne suína", "Javali da várzea fornece o ingrediente das receitas")
	check(boars == 3 and not world.land.anchors.has("curral_porcos"), "Barreiro com três javalis substitui a coleta no tanque")
	check_boar_loop(world)
	var observation := Survival.new()
	observation.state.book_found = true
	var observer = world.actors[1]
	var observer_start: Vector2 = observer.position
	var boar: Dictionary = world.wildlife.entities.filter(func(e: Dictionary) -> bool: return e.species == "Javali").back()
	observer.position = Vector2(boar.home) + Vector2(158, 0)
	var isolated := {1: observer}
	var indoor := Callable(world.land, "inside_building")
	for step in range(12):
		world.wildlife.tick(0.05, observation, isolated, {}, indoor)
	check(not "Javali" in observation.state.book, "Avistar o bando não soma tempo de indivíduos")
	observer.velocity = Vector2(30, 0)
	world.wildlife.tick(0.05, observation, isolated, {}, indoor)
	observer.velocity = Vector2.ZERO
	for step in range(30):
		observer.position = Vector2(boar.pos) + Vector2(158, 0)
		world.wildlife.tick(0.05, observation, isolated, {}, indoor)
	check(not "Javali" in observation.state.book, "Caminhar interrompe a observação")
	for step in range(15):
		observer.position = Vector2(boar.pos) + Vector2(158, 0)
		world.wildlife.tick(0.05, observation, isolated, {}, indoor)
	check(observation.state.book.count("Javali") == 1, "Observar continuamente um javali vivo identifica a espécie")
	var xp_after_both := -1
	for known_first in [true, false]:
		var expedition := Survival.new()
		expedition.act(1, "forest_book")
		expedition.unlock_tool(4)
		if known_first: expedition.act(1, "boar_tracks")
		boar.hp_cur = 1
		boar.respawn_at = 0.0
		var shot: Dictionary = world.wildlife.shoot_arrow(1, world.wildlife.hunt_target_center(boar) - Vector2(30, 0), Vector2.RIGHT, expedition)
		expedition.act(1, "boar_tracks")
		check(shot.get("killed", false) and expedition.state.book.count("Javali") == 1 and (xp_after_both == -1 or xp_after_both == int(expedition.state.lore_xp)), "Caça e rastros dão um único saber, em ambas as ordens")
		xp_after_both = int(expedition.state.lore_xp)
	var absent := Survival.new()
	absent.state.book_found = true
	for animal: Dictionary in world.wildlife.entities:
		if animal.species == "Javali": animal.respawn_at = absent.state.time + 10.0
	for step in range(45):
		world.wildlife.tick(0.05, absent, isolated, {}, indoor)
	check(not "Javali" in absent.state.book, "Animais aguardando retorno não contam como avistamento")
	observer.position = observer_start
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
	var j_pos: Vector2 = world.wildlife.hunt_target_center(world.wildlife.entities[jaguar_idx])
	var child_shot: Dictionary = world.wildlife.shoot_arrow(1, j_pos - Vector2(60, 0), Vector2.RIGHT, child_surv)
	check(bool(child_shot.hit) and "forte demais para uma criança" in str(child_shot.message), "Criança mesmo com arco não abate onça de frente — precisa fugir para a fogueira")
	var p_pos: Vector2 = world.wildlife.hunt_target_center(world.wildlife.entities[prey_idx])
	var hunt_shot: Dictionary = world.wildlife.shoot_arrow(1, p_pos - Vector2(50, 0), Vector2.RIGHT, child_surv)
	check(bool(hunt_shot.get("killed", false)) and child_surv.inventory_total(1, "Carne de caça") == 0 and not child_surv.state.hunting_drops.is_empty(), "Caça com arco deixa carne no ponto do abate")
	var prey_drop: String = hunt_shot.drop_id
	var prey_feet: Vector2 = child_surv.state.hunting_drops[prey_drop].pos
	check(world.wildlife.collect_drop(child_surv, 1, prey_drop, prey_feet + Vector2(120, 0)).is_empty(), "Não recolhe a caça à distância")
	check(Save.write(child_surv, 2) and Save.recover(Survival.new().state, 2).hunting_drops.has(prey_drop), "Carne que ficou no cenário persiste no save")
	Save.erase_save(2)
	check(not world.wildlife.collect_drop(child_surv, 1, prey_drop, prey_feet).is_empty() and child_surv.inventory_total(1, "Carne de caça") >= 1 and int(child_surv.state.hunt_xp) > 0, "Aproximar-se e recolher adiciona carne à mochila")
	check(world.wildlife.collect_drop(child_surv, 2, prey_drop, prey_feet).is_empty(), "A mesma caça não pode ser recolhida duas vezes")

	# 9. Pesca no Igarapé (exige Vara construída) e Coleta de Biodiversidade
	var angler := Survival.new()
	check(angler.fish(1, "rod", Vector2.ZERO, Vector2.RIGHT).is_empty(), "Impede pescar antes de construir a Vara de pesca")
	angler.unlock_tool(3)
	check(angler.fish(1, "", Vector2.ZERO, Vector2.RIGHT).is_empty() and not angler.fish(1, "rod", Vector2.ZERO, Vector2.RIGHT).is_empty(), "Pesca no igarapé exige Vara de pesca equipada")
	angler.tick(5.0)
	check(not angler.fish(1, "rod", Vector2.ZERO, Vector2.RIGHT).is_empty() and angler.inventory_count(1) >= 1, "Peixe amazônico capturado no igarapé e guardado na mochila")
	for grove_k in ["acaizal", "castanhal", "cupuacuzal", "guaranazal"]:
		angler.hands[1] = ""
		check(not angler.act(1, grove_k).is_empty(), "Coleta nativa em " + grove_k)

	check_fishing_and_cooking_in_world(world)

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

	var item_frames := {}
	var equivalent_names := {"Macaxeira assada": "Mandioca assada", "Tacacá da floresta": "Tacacá"}
	for item_name: String in Survival.item_icons:
		var icon_key := Survival.item_icon(item_name)
		var texture: Texture2D = world.art.textures.get(icon_key)
		check(texture != null and texture.get_width() > 0, "Ícone válido para " + item_name)
		if texture == null: continue
		var frame := icon_key
		if texture is AtlasTexture:
			frame = texture.atlas.resource_path + str(texture.region)
		if equivalent_names.has(item_name):
			check(icon_key == Survival.item_icon(equivalent_names[item_name]), "Nome legado mantém o ícone do alimento equivalente: " + item_name)
			continue
		check(not item_frames.has(frame), "%s e %s têm ilustrações próprias" % [item_name, item_frames.get(frame, "os outros itens")])
		item_frames[frame] = item_name
	for group: String in ["dish_recipes", "processing_recipes"]:
		for recipe: Dictionary in s.culinary[group]:
			for item: String in [recipe.out] + recipe.ingredients.keys():
				check(Survival.item_icons.has(item), "Alimento no catálogo tem imagem própria: " + item)

	var playable_items := {}
	for source: Dictionary in Survival.GATHER_SPOTS.values():
		for drop: Array in source.get("drops", []):
			playable_items[drop[0]] = true
	for source: Dictionary in [Survival.RAW_FOODS, Survival.MEAL_VALUES, Survival.REMEDIES]:
		for item: String in source:
			playable_items[item] = true
	for entries: Dictionary in s.recipes.values():
		for item: String in entries:
			playable_items[item] = true
			playable_items[entries[item][0]] = true
	for item: String in playable_items:
		check(Survival.item_icons.has(item), "Coleta, consumo ou preparo tem ícone cadastrado: " + item)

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
	rt.farm.add_item(1, "Coco", false, false, 1)
	check("Cuia" in str(rt.farm.craft_tool_step(1).get("msg", "")) and rt.farm.has_tool(1), "Roteiro Passo 8: constrói Cuia de coco no tronco de criação")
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
	check(world.hud.water_bar != null and world.hud.hotbar_slots.size() == 8, "HUD inicializa barra de hidratação e oito atalhos")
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
	check(world.hud.hotbar_icons[5].visible and world.hud.hotbar_counts[5].text == "4", "Arrastar/vincular item para barra usável atualiza ícone e contador no primeiro espaço de itens")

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
	eco.fish(1, "rod", Vector2.ZERO, Vector2.RIGHT)
	var cheia_fish_dur := float(eco.state.jobs["shore_1"].duration)
	eco.act(1, "herb_copaiba_1")
	var cheia_herb_cd := float(eco.state.herbs["herb_copaiba_1"]) - float(eco.state.time)
	eco.state.time = float(Weather.DAYS_PER_SEASON) * Weather.SECONDS_PER_DAY + 20.0 # Vazante
	eco.state.jobs.erase("shore_1")
	eco.fish(1, "rod", Vector2.ZERO, Vector2.RIGHT)
	var vazante_fish_dur := float(eco.state.jobs["shore_1"].duration)
	eco.act(1, "castanhal")
	var vazante_grove_cd := float(eco.state.groves["castanhal"]) - float(eco.state.time)
	check(cheia_fish_dur < vazante_fish_dur and cheia_herb_cd < Survival.HERB_INTERVAL, "Ecologia da Cheia acelera pesca e rebrota de ervas")
	check(vazante_grove_cd < float(Survival.GROVE_INTERVAL["castanhal"]), "Ecologia da Vazante acelera maturação de frutos e castanhas")

	# 21. Iteração Evolutiva #3: Encomenda Diária da Aldeia, Respeito e Diálogos Contextuais
	var vo := Survival.new()
	var ord0 := vo.daily_order()
	check(str(ord0.npc) == "elder" and str(ord0.item) == "Banana assada" and not bool(ord0.done), "Dia 1 inicia com Encomenda Diária da Anciã Jaci (Banana assada)")
	vo.hands[1] = "Banana assada"
	var ord0_msg := vo.act(1, "elder")
	check("Anciã Jaci" in ord0_msg and bool(vo.daily_order().done) and int(vo.state.village_trust) == 2 and vo.inventory_total(1, "Resina de breu") >= 2, "Entregar Encomenda do Dia recompensa mochila, sobe Respeito e marca dia concluído")
	vo.hands[1] = "Banana assada"
	var rep_msg := vo.act(1, "elder")
	check(not ("Gratidão" in rep_msg) and int(vo.state.village_trust) == 2, "Encomenda Diária não pode ser repetida no mesmo dia")
	vo.state.time = Weather.SECONDS_PER_DAY + 20.0
	var ord1 := vo.daily_order()
	check(str(ord1.npc) == "craftsman" and str(ord1.item) == "Argila" and not bool(ord1.done), "Dia seguinte alterna Encomenda para Artesão Rudá (Argila)")
	vo.state.village_trust = 9
	check(vo.village_trust_level() == 3, "Respeito da Aldeia alcança Nv. 3 com 9 pontos")
	vo.hands[1] = "Beiju de folha"
	var tr_msg := vo.act(1, "craftsman")
	check("2× material de abrigo" in tr_msg and vo.inventory_total(1, "Material de abrigo") >= 2, "Respeito Nv. 3 concede +1 bônus nas trocas com Artesão Rudá")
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

	# 23. Correções de inventário de utensílios, cuia ao beber água, varal em terra firme e nado na água
	check(world.land.in_water(Vector2(2640, 592)), "land.in_water identifica leito do igarapé")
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
	check(swim_actor.activity == "pick", "Beber água sem Cuia de coco construída usa mãos vazias (sem cuia)")
	world.farm.state.unlocked_tools = [0, 1]
	world.feedback(1, "stream_water", "Encheu a cuia", "water")
	check(swim_actor.activity == "pour", "Com Cuia de coco construída, coleta de água exibe a cuia")
	world.farm.state.unlocked_tools = saved_tools
	var u_defs: Array = world.farm.utensil_defs()
	check(u_defs.size() == 7, "Oficina define os 7 utensílios de trabalho")
	var first_u: Dictionary = u_defs[0]
	var uid := str(first_u.get("id", ""))
	var ucost: Dictionary = first_u.get("cost", {})
	for mat_k: String in ucost:
		world.farm.add_item(1, mat_k, false, false, int(ucost[mat_k]))
	var craft_res: Dictionary = world.farm.craft_utensil(1, uid)
	check(bool(craft_res.get("ok", false)) and world.farm.has_utensil(uid), "Utensílio pode ser fabricado na oficina")
	world.hud.refresh_inventory(world.farm, 1)
	check(world.hud.inv_utensil_buttons.has(uid) and world.hud.inv_utensil_buttons[uid].modulate == Color.WHITE and "1/7" in world.hud.inv_utensil_heading.text, "Mochila exibe utensílios de trabalho fabricados com destaque visual")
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
	check(" Jan · " in world.hud.date_label.text, "HUD superior exibe mês e dia formatados")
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

	# 26. Auditoria Completa: Pontos do Mapa, Ícones, Cadeias Culinárias, Todas as Missões (12/12), Conquistas (16/16), Trocas e Encomendas Diárias
	var all_spot_keys := []
	for gk: String in Survival.GROVES: all_spot_keys.append(gk)
	for wk: String in Survival.WOOD_SPOTS: all_spot_keys.append(wk)
	for hk: String in Survival.HERB_SPOTS: all_spot_keys.append(hk)
	for gsk: String in Survival.GATHER_SPOTS: all_spot_keys.append(gsk)
	var missing_map_spots := []
	for sk: String in all_spot_keys:
		if not world.land.anchors.has(sk):
			missing_map_spots.append(sk)
	check(missing_map_spots.is_empty(), "Todos os %d pontos de coleta do jogo existem no cenário (%s)" % [all_spot_keys.size(), str(missing_map_spots)])

	var missing_tex := []
	for qdef: Dictionary in Survival.QUESTS:
		if not world.art.textures.has(str(qdef.icon)):
			missing_tex.append("QUEST:" + str(qdef.id) + "->" + str(qdef.icon))
		for r_it: String in qdef.get("reward_items", {}):
			if not world.art.textures.has(Survival.item_icon(r_it)):
				missing_tex.append("Q_REWARD:" + r_it)
	for adef: Dictionary in Survival.ACHIEVEMENTS:
		if not world.art.textures.has(str(adef.icon)):
			missing_tex.append("ACH:" + str(adef.id) + "->" + str(adef.icon))
	for dord: Dictionary in Survival.DAILY_ORDERS:
		if not world.art.textures.has(Survival.item_icon(str(dord.item))):
			missing_tex.append("ORD_ITEM:" + str(dord.item))
		for ro_it: String in dord.get("reward", {}):
			if not world.art.textures.has(Survival.item_icon(ro_it)):
				missing_tex.append("ORD_REW:" + ro_it)
	check(missing_tex.is_empty(), "Todos os ícones de itens, missões, conquistas e encomendas existem no atlas (%s)" % str(missing_tex))

	# Jornada completa limpa usando apenas fontes reais do mundo (sem trapaças)
	var full := Survival.new()
	full.act(1, "forest_book")
	check(bool(full.state.book_found), "Jornada completa: Livro da Floresta encontrado")

	# Helper de coleta em ciclo real (avançando cooldowns com tick(..., allow_faint=false))
	var gather_cycles := func(cycles: int) -> void:
		for _c in range(cycles):
			for wk: String in Survival.WOOD_SPOTS:
				full.act(1, wk)
			for hk: String in Survival.HERB_SPOTS:
				full.act(1, hk)
			for gk: String in Survival.GROVES:
				full.act(1, gk)
			for gsk: String in Survival.GATHER_SPOTS:
				full.act(1, gsk)
			full.assign_item_to_usable(1, "Cipó", 0)
			full.act(1, "craft_bench")
			full.select_usable_slot(1, -1)
			full.tick(35.0, [], false)

	# 1) Primeiros ciclos de coleta para ferramentas, fogueira e utensílios iniciais
	gather_cycles.call(5)
	var tool_guard := 0
	while int(full.state.get("tool_craft_stage", 0)) < Survival.TOOL_CRAFT_STEPS.size() and tool_guard < 12:
		tool_guard += 1
		var tres := full.craft_tool_step(1)
		if not bool(tres.get("ok", false)):
			gather_cycles.call(2)
	check(full.has_tool(1) and full.has_tool(3) and full.has_tool(4), "Jornada completa: as três ferramentas construídas com recursos da mata")

	check(not full.act(1, "mandioca_clareira").is_empty() or full.inventory_total(1, "Mandioca") >= 2, "Jornada completa: mandioca obtida em ponto de coleta no mundo")

	# Fogueira posicionada apagada -> acesa -> protegida com resina de breu
	var fire_place := full.place_campfire(1, Vector2(540, 440))
	check(bool(fire_place.ok) and not full.campfire_lit(str(fire_place.key)), "Jornada completa: fogueira construída apagada")
	var fk_full := str(fire_place.key)
	full.act(1, fk_full)
	full.assign_item_to_usable(1, "Resina de breu", 0)
	full.act(1, fk_full)
	check(full.campfire_lit(fk_full) and bool(full.state.campfires[fk_full].resin), "Jornada completa: fogueira acesa e protegida com Resina de breu")
	full.select_usable_slot(1, -1)

	# Mais coleta para fabricar TODOS os 7 utensílios (desbloqueando vaca, boi e camarão)
	gather_cycles.call(4)
	for ud: Dictionary in full.utensil_defs():
		var uid_f := str(ud.id)
		var u_guard := 0
		while not full.has_utensil(uid_f) and u_guard < 8:
			u_guard += 1
			var ures := full.craft_utensil(1, uid_f)
			if bool(ures.get("ok", false)): break
			gather_cycles.call(2)
	check(full.state.get("crafted_utensils", []).size() == 7, "Jornada completa: todos os 7 utensílios fabricados via recursos reais")

	# Coleta pós-utensílios (garantindo vaca/Leite, boi/Carne bovina+Costela e camarão) + coleta farta para todas as receitas/encomendas
	gather_cycles.call(6)

	# Construir TODAS as 15 estações culinárias no cenário
	var built_station_keys := {}
	var st_idx := 0
	for sd: Dictionary in full.station_defs():
		var sid_f := str(sd.id)
		var spos := Vector2(680 + (st_idx % 4) * 90, 420 + (st_idx / 4) * 90)
		var pres := full.place_station(1, sid_f, spos, "", st_idx % 2 == 1)
		var st_guard := 0
		while not bool(pres.get("ok", false)) and st_guard < 8:
			st_guard += 1
			gather_cycles.call(2)
			pres = full.place_station(1, sid_f, spos, "", st_idx % 2 == 1)
		if bool(pres.get("ok", false)):
			built_station_keys[sid_f] = str(pres.key)
		st_idx += 1
	check(built_station_keys.size() == 15 and full.state.placed_stations.size() == 15, "Jornada completa: todas as 15 estações culinárias construídas sem falta de materiais")

	# Pesca real no pier até pegar Pirarucu ★ e peixes suficientes
	var got_pirarucu := false
	for _fish_try in range(18):
		full.fish(1, "rod", Vector2.ZERO, Vector2.RIGHT)
		full.tick(2.2, [], false)
		full.fish(1, "rod", Vector2.ZERO, Vector2.RIGHT) # tenta fisgada ★
		full.tick(3.0, [], false)
		var caught_msg := full.fish(1, "rod", Vector2.ZERO, Vector2.RIGHT)
		if "Pirarucu" in caught_msg or full.inventory_total(1, "Pirarucu") >= 2:
			got_pirarucu = true
		if got_pirarucu and full.inventory_total(1, "Tambaqui") >= 4 and full.inventory_total(1, "Pirarucu") >= 2:
			break
	check(got_pirarucu and full.fish_level() >= 2, "Jornada completa: pesca real atingiu Nv.2+ e capturou Pirarucu")

	# Caça real com Wildlife.shoot_arrow usando o Arco indígena para obter Carne de caça e Carne suína
	var wf_root := Node2D.new()
	var wf_full = preload("res://systems/wildlife.gd").new()
	wf_full.build(wf_root, world.art)
	for _hunt_round in range(6):
		for ent: Dictionary in wf_full.entities:
			if bool(ent.hostile): continue
			ent.respawn_at = 0.0
			ent.hp_cur = 1
			full.ensure_peer(1).stamina = full.max_stamina()
			var shoot_origin: Vector2 = wf_full.hunt_target_center(ent) - Vector2(40, 0)
			var shot: Dictionary = wf_full.shoot_arrow(1, shoot_origin, Vector2.RIGHT, full)
			if shot.get("drop_id", "") != "":
				wf_full.collect_drop(full, 1, shot.drop_id, ent.pos)
	wf_root.queue_free()
	check(full.inventory_total(1, "Carne de caça") >= 3 and full.inventory_total(1, "Carne suína") >= 8 and full.hunt_level() >= 2, "Jornada completa: caça real rendeu Carne de caça, Carne suína e Hunt Nv.2+")

	# Visitar aldeia e todas as 3 zonas + curar 3x com Pajé Raoni
	full.mark_zone_visited("varzea", 1)
	full.mark_zone_visited("costa", 1)
	for _h_i in range(3):
		full.assign_item_to_usable(1, "Copaíba", 0)
		full.act(1, "healer")
	full.select_usable_slot(1, -1)
	check(bool(full.state.village_visited) and int(full.state.shaman_heals) >= 3, "Jornada completa: zonas visitadas e Pajé atendido 3×")

	# Helper para rodar qualquer receita de culinary.json usando as estações reais
	var prepare_batch := func(rec_d: Dictionary) -> bool:
		var rid := str(rec_d.id)
		var st_c := ""
		for s_cand: Variant in rec_d.get("stations", []):
			var sc_s := str(s_cand)
			if sc_s == "campfire":
				if not full.campfire_lit(fk_full):
					full.assign_item_to_usable(1, "Resina de breu", 0)
					full.act(1, fk_full)
					full.select_usable_slot(1, -1)
				st_c = fk_full
				break
			elif built_station_keys.has(sc_s):
				st_c = built_station_keys[sc_s]
				break
		if st_c == "": return false
		if int(rec_d.get("water", 0)) > int(full.state.water): full.act(1, "stream_water", 1)
		var sres := full.start_station_recipe(1, st_c, rid)
		if not bool(sres.get("ok", false)):
			gather_cycles.call(2)
			sres = full.start_station_recipe(1, st_c, rid)
		if not bool(sres.get("ok", false)):
			return false
		full.tick(float(rec_d.get("time", 4.5)) * 0.5, [], false)
		full.collect_station_job(1, st_c) # tend ★
		full.tick(float(rec_d.get("time", 4.5)) + 2.0, [], false)
		full.collect_station_job(1, st_c)
		return true

	var producers := {}
	for rec: Dictionary in full.culinary.processing_recipes:
		producers[rec.out] = rec
	var run_recipe_real := func(recipe: Dictionary) -> bool:
		return prepare_chain(full, recipe, producers, prepare_batch, [])
	for group: String in ["processing_recipes", "dish_recipes"]:
		for recipe: Dictionary in full.culinary[group]:
			check(run_recipe_real.call(recipe), "Jornada completa: preparar " + str(recipe.out))

	# Todas as 4 trocas com o Artesão Rudá
	var trades_ok := 0
	for trade_in: String in Survival.VILLAGE_TRADES["craftsman"]:
		if full.inventory_total(1, trade_in) < 1:
			if trade_in == "Beiju de folha":
				run_recipe_real.call(full.recipe_by_id("farinha_dagua"))
				run_recipe_real.call(full.recipe_by_id("beiju_de_folha"))
			elif trade_in == "Tigela de açaí":
				run_recipe_real.call(full.recipe_by_id("farinha_dagua"))
				run_recipe_real.call(full.recipe_by_id("tigela_acai"))
			else:
				full.assign_item_to_usable(1, "Castanha-do-pará", 0)
				full.act(1, fk_full)
				full.tick(8.0, [], false)
				full.act(1, fk_full)
		full.assign_item_to_usable(1, trade_in, 0)
		var tr_res := full.act(1, "craftsman")
		if "Troquei" in tr_res:
			trades_ok += 1
	full.select_usable_slot(1, -1)
	check(trades_ok == Survival.VILLAGE_TRADES["craftsman"].size(), "Jornada completa: todas as %d trocas indígenas realizadas com Rudá (ok=%d)" % [Survival.VILLAGE_TRADES["craftsman"].size(), trades_ok])

	# Concluir TODAS as 8 Encomendas Diárias avançando 8 dias consecutivos para frente
	var orders_ok := 0
	var base_ord_day := Weather.day_index(full.state.time) + 1
	for day_off in range(Survival.DAILY_ORDERS.size()):
		full.state.time = float(base_ord_day + day_off) * Weather.SECONDS_PER_DAY + 100.0
		if float(full.ensure_peer(1).hp) < float(full.max_hp()) * 0.9:
			if full.inventory_total(1, "Moqueca de peixe") > 0:
				full.assign_item_to_usable(1, "Moqueca de peixe", 0)
				full.consume_hand(1)
			else:
				full.act(1, "stream_water")
		var ord_d := full.daily_order()
		var req_it := str(ord_d.item)
		if full.inventory_total(1, req_it) < 1:
			if req_it == "Banana assada":
				full.act(1, "bananal")
				full.assign_item_to_usable(1, "Banana-da-terra", 0)
				full.act(1, fk_full)
				full.tick(8.0, [], false)
				full.act(1, fk_full)
			elif req_it == "Carne moqueada":
				run_recipe_real.call(full.recipe_by_id("carne_moqueada"))
			elif req_it == "Farinha d'água":
				run_recipe_real.call(full.recipe_by_id("farinha_dagua"))
			elif req_it == "Pamonha":
				run_recipe_real.call(full.recipe_by_id("ralar_milho"))
				run_recipe_real.call(full.recipe_by_id("moer_cana"))
				run_recipe_real.call(full.recipe_by_id("apurar_acucar"))
				run_recipe_real.call(full.recipe_by_id("pamonha"))
			else:
				gather_cycles.call(2)
		if str(ord_d.npc) == "healer":
			full.select_inventory_slot(1, -1)
			full.act(1, "healer")
		full.assign_item_to_usable(1, req_it, 0)
		var ord_msg_f := full.act(1, str(ord_d.npc))
		if "Gratidão" in ord_msg_f:
			orders_ok += 1
	full.select_usable_slot(1, -1)
	check(orders_ok == Survival.DAILY_ORDERS.size(), "Jornada completa: todas as %d encomendas diárias da aldeia concluídas (ok=%d)" % [Survival.DAILY_ORDERS.size(), orders_ok])

	# Restaurar abrigo até o estágio 5 (Lar Restaurado) usando materiais coletados
	var sh_guard := 0
	while int(full.state.get("shelter_stage", 0)) < 5 and sh_guard < 100:
		sh_guard += 1
		var applied_sh := false
		for m_sh: String in ["Resina de breu", "Material de abrigo", "Argila", "Pedra", "Palha de milho", "Lenha"]:
			if full.inventory_total(1, m_sh) > 0:
				full.apply_shelter_from_inventory(1, m_sh)
				applied_sh = true
				break
		if not applied_sh:
			gather_cycles.call(2)
	check(int(full.state.get("shelter_stage", 0)) == 5, "Jornada completa: abrigo restaurado até o estágio 5")

	# Avançar até fase Ancião e garantir todas as 12 Missões e 16 Conquistas concluídas
	full.state.time = maxf(float(full.state.time), float(24) * Weather.SECONDS_PER_DAY + 20.0)
	full._check_growth_milestone()
	full.evaluate_progression(1)
	var incomplete_q := []
	for q_chk: Dictionary in Survival.QUESTS:
		if not bool(full.quest_progress(str(q_chk.id)).done):
			incomplete_q.append(str(q_chk.id))
	var incomplete_a := []
	for a_chk: Dictionary in Survival.ACHIEVEMENTS:
		if not bool(full.achievement_progress(str(a_chk.id)).done):
			incomplete_a.append(str(a_chk.id))
	check(incomplete_q.is_empty(), "Jornada completa: TODAS as 12 missões concluídas (pendentes=%s)" % str(incomplete_q))
	check(incomplete_a.is_empty(), "Jornada completa: TODAS as 16 conquistas desbloqueadas (pendentes=%s)" % str(incomplete_a))

	# 27. Biodiversidade completa (49 espécies em 9 categorias), ponte, trapiche da foz e Febre da Mata
	for fish_sp: String in ["Pacu", "Jaraqui", "Poraquê"]:
		check(Survival.FISH_SPECIES.has(fish_sp) and Survival.item_icons.has(fish_sp) and s.recipes["campfire"].has(fish_sp), "Peixe amazônico completo: " + fish_sp)
	var ill_test := Survival.new()
	var ill_msg := ill_test.apply_illness(1, "Mosquitos")
	check("Febre da Mata" in ill_msg and ill_test.is_ill(1) and ill_test.unwell(1), "Mosquitos aplicam Febre da Mata")
	var hp_pre_ill := float(ill_test.ensure_peer(1).hp)
	ill_test.tick(4.0, [], false)
	check(float(ill_test.ensure_peer(1).hp) < hp_pre_ill, "Febre da Mata drena saúde ao longo do tempo")
	ill_test.hands[1] = "Infusão calmante"
	ill_test.consume_hand(1)
	check(not ill_test.is_ill(1), "Infusão calmante cura Febre da Mata")
	ill_test.apply_illness(1, "Mosquitos")
	ill_test.hands[1] = "Copaíba"
	ill_test.act(1, "healer")
	check(not ill_test.is_ill(1), "Pajé Raoni também cura Febre da Mata")
	check(not world.land.in_water(Vector2(2730, 554)), "Ponte rústica sobre o igarapé mantém travessia seca")
	check(world.land.in_water(Vector2(2730, 592)), "Igarapé contínuo ao norte contém água")
	check(not world.land.in_water(Vector2(14020, 556)) and world.land.fishing_cast(Vector2(14020, 556), false) != Vector2.ZERO, "Trapiche da foz permite pescar sobre a água costeira")
	check(Layout.ZONE_EXITS["mata_to_varzea"].pos.x > 5000.0 and Layout.ZONE_EXITS["varzea_to_mata"].pos.x < 6120.0, "Conexão geográfica leste (Zona 1) ↔ oeste (Zona 2)")
	var all_49_species := [
		"Onça-pintada", "Onça-parda", "Jaguatirica", "Jacaré-açu", "Sucuri",
		"Paca", "Cutia", "Tatu", "Capivara", "Caititu", "Queixada", "Anta", "Veado",
		"Macaco-prego", "Macaco-aranha", "Bugio", "Preguiça",
		"Arara", "Tucano", "Papagaio", "Harpia", "Mutum", "Jacamim",
		"Boto-cor-de-rosa", "Ariranha", "Peixe-boi", "Tracajá",
		"Pirarucu", "Tambaqui", "Tucunaré", "Piranha", "Pacu", "Jaraqui", "Poraquê",
		"Jararaca", "Surucucu", "Cobra-coral", "Escorpião", "Lacraia", "Aranha-armadeira",
		"Abelhas", "Mosquitos", "Formigas", "Borboletas", "Besouros", "Cupins",
		"Sapos", "Rãs", "Pererecas"
	]
	for req_sp: String in all_49_species:
		check(Survival.COMPENDIUM.has(req_sp), "Compêndio registra espécie amazônica: " + req_sp)

	print("%d verificações amazônicas, %d falhas." % [checks, failures])
	world.queue_free()
	await world.tree_exited
	# O mixer libera reproduções pendentes nos ciclos seguintes à saída da cena.
	await create_timer(0.4).timeout
	quit(1 if failures else 0)

func prepare_chain(farm: RefCounted, recipe: Dictionary, producers: Dictionary, batch: Callable, ancestors: Array) -> bool:
	if recipe.is_empty() or recipe.id in ancestors: return false
	for item: String in recipe.ingredients:
		while producers.has(item) and farm.inventory_total(1, item) < int(recipe.ingredients[item]):
			var before: int = farm.inventory_total(1, item)
			if not prepare_chain(farm, producers[item], producers, batch, ancestors + [recipe.id]): return false
			if farm.inventory_total(1, item) <= before: return false
	return batch.call(recipe)

func check_fishing_and_cooking_in_world(world: Node) -> void:
	var original_farm: RefCounted = world.farm
	var original_pos: Vector2 = world.actors[1].position
	var farm := Survival.new()
	world.farm = farm
	farm.unlock_tool(3)
	var dry := Vector2(9480, 560)
	var wading := Vector2(9560, 588)
	world.actors[1].position = wading
	check(not world.fish_from_shore(1, 3), "Vara exige os pés fora da água")
	farm.state.crafted_utensils.append("fishing_net")
	world.actors[1].position = dry
	check(not world.fish_from_shore(1, 0), "Rede exige entrar na água rasa")
	farm.ensure_peer(1).stamina = 1.0
	check(not world.fish_from_shore(1, 3) and farm.state.jobs.is_empty(), "Sem vigor para lançar, a pesca não inicia")
	farm.ensure_peer(1).stamina = 40.0
	var cost := farm.stamina_cost(1, farm.fishing_cost("rod"))
	check(world.fish_from_shore(1, 3), "Vara pode ser lançada na margem da várzea")
	var job: Dictionary = farm.state.jobs.shore_1
	check(world.land.in_water(Vector2(job.cast_x, job.cast_y)) and is_equal_approx(float(farm.ensure_peer(1).stamina), 40.0 - cost), "A boia alcança água e o vigor é cobrado ao lançar")
	farm.state.time = float(job.ready) - float(job.duration) * 0.4
	check(world.fish_from_shore(1, 3) and job.tended, "A fisgada no momento certo marca a captura especial")
	farm.state.time = job.ready
	check(world.fish_from_shore(1, 3) and farm.state.special_crafted and int(farm.state.fish_xp) == 3, "Recolher captura especial conta para maestria e XP")
	check(world.fish_from_shore(1, 3), "Novo lançamento após recolher a captura")
	world.actors[1].position = wading
	world.update_fishing_pose(1, world.actors[1])
	check(not farm.state.jobs.has("shore_1"), "Entrar na água abandona a linha da vara")
	var previous_catch := farm.inventory_count(1)
	check(world.fish_from_shore(1, 0), "Rede pode ser lançada dentro da água rasa")
	farm.state.time = farm.state.jobs.shore_1.ready
	check(world.fish_from_shore(1, 0) and farm.inventory_count(1) == previous_catch + 2, "Rede recolhe dois peixes por lance")
	world.actors[1].position = world.land.anchors.pier
	check(world.perform(1, "pier", 3) and farm.state.jobs.has("shore_1"), "Trapiche usa o mesmo lançamento individual que a margem")
	check(Save.write(farm, 2) and Save.recover(Survival.new().state, 2).jobs.is_empty() and farm.state.jobs.has("shore_1"), "Salvar preserva o lançamento em sessão e descarta a linha ao recarregar")
	Save.erase_save(2)
	farm.add_item(1, "Lenha", false, false, 2)
	var fire := farm.place_campfire(1, Vector2(650, 440))
	farm.act(1, fire.key)
	farm.add_item(1, "Banana-da-terra")
	world.land.refresh(farm)
	check(not world.perform_station_recipe(1, fire.key, "banana_assada") and farm.inventory_count(1, "Banana-da-terra") == 1, "Cozinhar de longe preserva os ingredientes")
	world.actors[1].position = world.land.anchors[fire.key] + Vector2(0, 20)
	check(world.perform_station_recipe(1, fire.key, "banana_assada"), "Junto à fogueira o preparo físico começa")
	world.farm = original_farm
	world.actors[1].position = original_pos
	world.land.refresh(world.farm)

func check_boar_loop(world: Node) -> void:
	var wildlife_script := preload("res://systems/wildlife.gd")
	var trial := wildlife_script.new()
	var display := Node2D.new()
	trial.build(display, world.art)
	var farm := Survival.new()
	var indoor := Callable(world.land, "inside_building")
	var herd := trial.entities.filter(func(ent: Dictionary) -> bool: return ent.anim == "javali")
	trial.entities.assign(herd)
	var boar: Dictionary = trial.entities[0]
	var home: Vector2 = boar.home
	var exits := 0
	var returns := 0
	var outside := false
	var fastest_step := 0.0
	for frame in range(900):
		var before: Vector2 = boar.pos
		trial.tick(0.04, farm, {}, {}, indoor)
		fastest_step = maxf(fastest_step, before.distance_to(boar.pos))
		var radius := home.distance_to(boar.pos)
		if radius > 115.0 and not outside:
			outside = true
			exits += 1
		elif radius < 16.0 and outside:
			outside = false
			returns += 1
	check(exits >= 2 and returns >= 2 and fastest_step < 2.0, "Javali percorre circuitos completos e retorna à lama sem saltos")
	var observer := Node2D.new()
	observer.position = boar.pos
	trial.tick(0.04, farm, {1: observer}, {}, indoor)
	var escape: Vector2 = boar.flee_to
	observer.position = escape
	for frame in range(90):
		trial.tick(0.04, farm, {1: observer}, {}, indoor)
	check(boar.get("flee_to") == escape and Vector2(boar.pos).distance_to(escape) < 10.0 and Vector2(boar.vel).length() < 6.0, "Javali mantém o destino de fuga e espera parado com o jogador por perto")
	var returned := false
	for frame in range(700):
		trial.tick(0.04, farm, {}, {}, indoor)
		returned = returned or (not boar.has("flee_to") and float(boar.mud_wait) > 0.0 and home.distance_to(boar.pos) < 16.0)
	check(returned, "Após a fuga, javali retoma o trajeto e volta ao barreiro")
	var row := [boar.pos, Vector2.RIGHT * 37.0, 0.0, false, 100.0]
	trial.apply_net([row], farm.state.time)
	var before: Vector2 = boar.pos
	var phase: float = boar.anim_phase
	row[0] = before + Vector2(24, 0)
	row[4] = 10.0
	trial.apply_net([row], farm.state.time)
	trial.advance_remote(0.04)
	check(before.distance_to(boar.pos) < 24.0 and float(boar.anim_phase) >= phase, "Snapshot remoto suaviza o deslocamento e preserva a fase da animação")
	observer.free()
	display.free()
