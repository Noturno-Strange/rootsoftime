extends RefCounted

const Weather = preload("res://systems/weather.gd")

const LIFE_STAGES := ["Criança", "Jovem", "Adulto", "Ancião"]
const LIFE_SCALES := [70.0, 82.0, 92.0, 88.0]
const LIFE_MAX_HP := [80, 95, 115, 100]
const LIFE_MAX_STAMINA := [80, 100, 120, 95]

const INV_SLOTS := 12
const USABLE_SLOTS := 4
const MAX_STACK := 999999
const TOOL_NAMES := ["Mãos livres", "Cuia de coco", "Mudas nativas", "Vara de pesca", "Arco indígena"]
const TOOL_ICONS := ["hud_leaf", "water_gourd", "seedling", "fishing_rod", "hunting_bow"]
const ACTION_DURATION := {
	"build": 0.75, "seed": 0.58, "pour": 0.60, "fertilize": 0.58,
	"harvest": 0.65, "fish": 0.85, "cook": 0.65, "pick": 0.52, "hunt": 0.55
}

# Ferramentas construídas progressivamente na Criação [B]
const TOOL_CRAFT_STEPS := [
	{"name": "Cuia de coco", "unlocks": [1], "materials": {"Coco": 1}},
	{"name": "Mudas nativas", "unlocks": [2], "materials": {"Jambu": 1}},
	{"name": "Vara de pesca", "unlocks": [3], "materials": {"Lenha": 1, "Barbante vegetal": 1, "Pedra": 1}},
	{"name": "Arco indígena", "unlocks": [4], "materials": {"Lenha": 2, "Cipó": 1, "Pedra": 1}}
]

const BUILD_COSTS := {}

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
	"Tomate": [12, 5],
	"Couve": [10, 5],
	"Amendoim torrado": [22, 14],
	"Leite de coco": [16, 10],
	"Caldo de cana": [12, 20],
	"Coco": [18, 10],
	"Coco ralado": [14, 8],
	"Rapadura": [14, 22],
	"Leite": [16, 10],
	"Açaí": [16, 8],
	"Cupuaçu": [18, 10],
	"Castanha-do-pará": [20, 10],
	"Guaraná": [8, 26],
	"Cará": [14, 6],
	"Banana-da-terra": [18, 12],
	"Mel": [14, 24]
}
const MEAL_VALUES := {
	"Queijo": [24, 16, 4],
	"Queijo coalho": [28, 18, 4],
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
	"Açaí|Farinha d'água": "Tigela de açaí",
	"Jambu|Tucupi fervido": "Base de tacacá",
	"Pimenta-de-cheiro|Tambaqui": "Peixe temperado",
	"Andiroba|Copaíba": "Ervas de cura"
}

const SHELTER_STAGES := [
	"Casa em ruínas",
	"Estrutura escorada",
	"Telhado remendado",
	"Paredes rebocadas",
	"Casa caiada",
	"Lar restaurado da floresta"
]
const SHELTER_COSTS := [4, 10, 16, 24, 34]
const SHELTER_MAT_GAINS := {
	"Lenha": 1,
	"Argila": 2,
	"Material de abrigo": 2,
	"Barbante vegetal": 2,
	"Pedra": 2,
	"Palha de milho": 2,
	"Resina de breu": 3
}

const INGREDIENT_ALIASES := {
	"Peixe fresco": ["Peixe fresco", "Piranha", "Tucunaré", "Tambaqui", "Pirarucu"],
	"Farinha de mandioca": ["Farinha de mandioca", "Farinha d'água"],
	"Carne de caça": ["Carne de caça", "Carne suína", "Carne bovina"]
}

const GATHER_SPOTS := {
	"crop_milho_verde_1": {"drops": [["Milho verde", 2], ["Palha de milho", 1]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Milharal verde"},
	"crop_milho_verde_2": {"drops": [["Milho verde", 2], ["Palha de milho", 1]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Milharal verde"},
	"crop_milho_branco": {"drops": [["Milho branco", 2]], "bonus_utensil": "utensil_knife", "cd": 24.0, "label": "Milho branco"},
	"crop_cana_1": {"drops": [["Cana-de-açúcar", 2]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Canavial"},
	"crop_cana_2": {"drops": [["Cana-de-açúcar", 2]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Canavial"},
	"crop_arroz_1": {"drops": [["Arroz em casca", 2]], "bonus_utensil": "utensil_mattock", "cd": 24.0, "label": "Arrozal alagado"},
	"crop_arroz_2": {"drops": [["Arroz em casca", 2]], "bonus_utensil": "utensil_mattock", "cd": 24.0, "label": "Arrozal alagado"},
	"crop_feijao": {"drops": [["Feijão", 2], ["Feijão-preto", 1]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Feijoal da várzea"},
	"crop_feijao_variedades": {"drops": [["Feijão-verde", 2], ["Feijão-fradinho", 2], ["Feijão-preto", 1]], "bonus_utensil": "utensil_mattock", "cd": 24.0, "label": "Canteiro de feijões"},
	"crop_abobora": {"drops": [["Abóbora", 2]], "bonus_utensil": "utensil_knife", "cd": 24.0, "label": "Aboboral"},
	"crop_amendoim": {"drops": [["Amendoim", 2]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Canteiro de amendoim"},
	"crop_horta": {"drops": [["Couve", 2], ["Tomate", 2]], "bonus_utensil": "utensil_knife", "cd": 20.0, "label": "Horta de couve e tomate"},
	"crop_temperos_1": {"drops": [["Alho", 2], ["Cebola", 2], ["Coentro", 1]], "bonus_utensil": "utensil_knife", "cd": 20.0, "label": "Canteiro de temperos"},
	"crop_temperos_2": {"drops": [["Açafrão-da-terra", 2], ["Alho", 1], ["Cebola", 1]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Açafrão e raízes"},
	"crop_especiarias": {"drops": [["Canela", 2], ["Cravo", 2]], "bonus_utensil": "", "cd": 22.0, "label": "Canela e cravo"},
	"crop_mandioca": {"drops": [["Mandioca", 2]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Roçado de mandioca"},
	"crop_pimenta": {"drops": [["Pimenta-de-cheiro", 2]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Pimenteira-de-cheiro"},
	"pedra_clareira": {"drops": [["Pedra", 3]], "bonus_utensil": "utensil_mattock", "cd": 20.0, "label": "Afloramento de pedra"},
	"pedra_abrigo": {"drops": [["Pedra", 3]], "bonus_utensil": "utensil_mattock", "cd": 20.0, "label": "Pedras junto ao abrigo"},
	"pedra_trilha": {"drops": [["Pedra", 3]], "bonus_utensil": "utensil_mattock", "cd": 20.0, "label": "Rocha da trilha"},
	"pedra_igarape_1": {"drops": [["Pedra", 3]], "bonus_utensil": "utensil_mattock", "cd": 20.0, "label": "Pedras da margem"},
	"pedra_igarape_2": {"drops": [["Pedra", 3]], "bonus_utensil": "utensil_mattock", "cd": 20.0, "label": "Pedras do igarapé"},
	"varzea_pedra": {"drops": [["Pedra", 2], ["Lenha", 1]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Pedras e lenha da várzea"},
	"varzea_pedra_oeste": {"drops": [["Pedra", 3]], "bonus_utensil": "utensil_mattock", "cd": 20.0, "label": "Pedras da várzea"},
	"cipo_clareira": {"drops": [["Cipó", 3]], "bonus_utensil": "utensil_knife", "cd": 20.0, "label": "Cipó-titica da mata"},
	"cipo_igarape": {"drops": [["Cipó", 3]], "bonus_utensil": "utensil_knife", "cd": 20.0, "label": "Cipós ribeirinhos"},
	"curral_vaca": {"drops": [["Leite", 2]], "req_utensil": "milk_bucket", "req_msg": "Produza o Balde de Ordenha na Criação [B] para ordenhar a vaca.", "cd": 20.0, "label": "Vaca leiteira"},
	"curral_galinheiro": {"drops": [["Ovos", 2], ["Carne de galinha", 1]], "bonus_utensil": "", "cd": 20.0, "label": "Galinheiro rústico"},
	"curral_boi": {"drops": [["Carne bovina", 2], ["Costela bovina", 2], ["Coalho animal", 1]], "req_utensil": "utensil_knife", "req_msg": "Produza Faca, Facão e Cutelo na Criação [B] para preparar cortes bovinos.", "cd": 26.0, "label": "Corte bovino do curral"},
	"costa_coco_1": {"drops": [["Coco", 2]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Coqueiro da foz"},
	"costa_coco_2": {"drops": [["Coco", 2]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Coqueiro da foz"},
	"costa_dende_1": {"drops": [["Dendê", 2]], "bonus_utensil": "utensil_knife", "cd": 24.0, "label": "Dendezeiro"},
	"costa_dende_2": {"drops": [["Dendê", 2]], "bonus_utensil": "utensil_knife", "cd": 24.0, "label": "Dendezeiro"},
	"costa_sal": {"drops": [["Sal", 3], ["Pedra", 1]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Salina costeira"},
	"costa_camarao": {"drops": [["Camarão fresco", 2]], "req_utensil": "fishing_net", "req_msg": "Produza a Rede de Pesca na Criação [B] para recolher camarão no covo.", "cd": 20.0, "label": "Covo de camarão"},
	"costa_peixe": {"label": "Pesqueiro da foz"}
}

const VILLAGE_TRADES := {
	"craftsman": {
		"Peixe moqueado": "Material de abrigo",
		"Beiju de folha": "Material de abrigo",
		"Tigela de açaí": "Resina de breu",
		"Castanha torrada": "Resina de breu"
	}
}

const TRUST_LEVELS := [0, 2, 5, 9, 14, 20]

const DAILY_EVENTS := [
	{"id": "fish_school", "name": "Cardume no Igarapé", "desc": "Pesca 25% mais rápida e cardumes nobres ativos."},
	{"id": "herbs_bounty", "name": "Florada das Ervas", "desc": "Ervas medicinais rendem +1 folha extra na coleta."},
	{"id": "grove_bounty", "name": "Queda de Frutos", "desc": "Árvores frutíferas e castanheiras rendem +1 fruto extra."},
	{"id": "serene_breeze", "name": "Brisa Serena", "desc": "Gasto de vigor em ações reduzido em 20%."},
	{"id": "steady_embers", "name": "Brasa Duradoura", "desc": "Fogueiras consomem lenha 35% mais devagar."}
]

const DAILY_ORDERS := [
	{"npc": "elder", "item": "Banana assada", "reward": {"Resina de breu": 2, "Mel": 1}, "xp": {"cook_xp": 3}, "label": "+2× Resina, +1× Mel"},
	{"npc": "craftsman", "item": "Argila", "reward": {"Material de abrigo": 2, "Lenha": 2}, "xp": {"lore_xp": 2}, "label": "+2× Material, +2× Lenha"},
	{"npc": "hunter_npc", "item": "Tambaqui", "reward": {"Carne de caça": 2, "Resina de breu": 1}, "xp": {"hunt_xp": 3}, "label": "+2× Carne de caça, +1× Resina"},
	{"npc": "healer", "item": "Jambu", "reward": {"Antídoto da floresta": 1, "Copaíba": 2}, "xp": {"lore_xp": 3}, "label": "+1× Antídoto, +2× Copaíba"},
	{"npc": "elder", "item": "Pamonha", "reward": {"Açúcar mascavo": 3, "Canela": 2}, "xp": {"cook_xp": 4}, "label": "+3× Açúcar mascavo, +2× Canela"},
	{"npc": "craftsman", "item": "Farinha d'água", "reward": {"Material de abrigo": 3}, "xp": {"lore_xp": 3}, "label": "+3× Material de abrigo"},
	{"npc": "hunter_npc", "item": "Carne moqueada", "reward": {"Tambaqui": 2, "Mel": 1}, "xp": {"hunt_xp": 3}, "label": "+2× Tambaqui, +1× Mel"},
	{"npc": "healer", "item": "Capim-santo", "reward": {"Antídoto da floresta": 1, "Ervas de cura": 2}, "xp": {"lore_xp": 3}, "label": "+1× Antídoto, +2× Ervas"}
]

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
	"Jambu": "jambu_icon",
	"Pimenta-de-cheiro": "pimenta_cheiro_icon",
	"Cará": "roots",
	"Copaíba": "copaiba_icon",
	"Andiroba": "andiroba_icon",
	"Capim-santo": "capim_santo_icon",
	"Pariri": "pariri_icon",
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
	"Carne moqueada": "moquem_fish",
	"Mandioca assada": "food_19",
	"Mel": "food_16",
	"Lenha": "firewood",
	"Resina de breu": "breu_resin",
	"Argila": "clay_lump",
	"Pedra": "mossy_boulder_1",
	"Cipó": "vine_icon",
	"Palha de milho": "corn_husk_icon",
	"Barbante vegetal": "vine_icon",
	"Leite": "milk",
	"Ovos": "eggs",
	"Sal": "salt_rock",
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
	"Cupuaçu": ["Fruto aromático de terra firme", "Sua polpa cremosa rende doces e cremes nutritivos na panela de barro."],
	"Castanha-do-pará": ["Semente da grande castanheira", "Pode ser comida crua ou torrada na fogueira/chapa."],
	"Guaraná": ["Fruto energético amazônico", "Rale as sementes e ferva para preparar o Elixir de Guaraná."],
	"Banana-da-terra": ["Fruto das bananeiras da mata", "Nutritiva crua com [R] ou assada diretamente na brasa da fogueira."],
	"Banana assada": ["Banana-da-terra assada na brasa", "Refeição simples de sobrevivência que aquece e recupera vigor."],
	"Mel": ["Mel de abelhas nativas sem ferrão", "Doce nutritivo da mata; arraste para a Barra Usável [6–9] e consuma com [R] para recuperar vigor."],
	"Argila": ["Barro úmido do igarapé", "Colhida nas margens do igarapé · essencial para moldar o Forno de barro na Criação [B]."],
	"Pedra": ["Rocha firme da clareira e do igarapé", "Essencial para construir fornos, fogões, moinhos e ferramentas de pedra."],
	"Cipó": ["Fibra resistente de árvores amazônicas", "Usado para amarrar ferramentas, baldes, tipitis e esteiras."],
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
	"Javali": ["Espécie introduzida", "Na várzea, o grupo revolve a terra junto às palmeiras. Procure pegadas no barro perto da pastagem."],
	"Cutia": ["Roedor ágil da terra firme", "Espalha castanhas pela mata; presa arisca para quem já construiu o arco."],
	"Mutum": ["Ave de grande porte da floresta", "Caminha pelo sub-bosque; foge rápido ao menor barulho."],
	"Jararaca": ["Serpente peçonhenta camuflada", "Evite pisar perto! Seu bote injeta veneno que exige chá ou o Pajé."],
	"Lacraia": ["Artrópode peçonhento de troncos úmidos", "Rápida na estação da Cheia; afaste-se ou mantenha fogueiras acesas."],
	"Onça-pintada": ["Predador topo da floresta", "Foge do clarão das fogueiras. Crianças devem correr para o abrigo!"]
}

const COOK_XP_LEVELS := [0, 3, 8, 15, 25]

const MEAL_BUFF_SPECS := {
	"vigor": {
		"name": "Vigor da Mata",
		"duration": 120.0,
		"special_duration": 150.0,
		"desc": "-30% gasto de vigor · +35% recuperação",
		"items": ["Queijo", "Queijo coalho", "Pamonha", "Curau de milho", "Canjica", "Bolo de fubá", "Elixir de guaraná", "Tigela de açaí", "Pé de moleque", "Doce de abóbora", "Creme de cupuaçu"]
	},
	"fortitude": {
		"name": "Corpo Forte",
		"duration": 140.0,
		"special_duration": 180.0,
		"desc": "-40% queda de nutrição · regenera saúde",
		"items": ["Feijoada", "Feijão tropeiro", "Arroz carreteiro", "Galinhada", "Baião de dois", "Vaca atolada", "Tutu de feijão", "Escondidinho de carne-seca", "Pirarucu na brasa", "Peixe moqueado", "Carne moqueada", "Caça moqueada"]
	},
	"agility": {
		"name": "Agilidade Ribeirinha",
		"duration": 120.0,
		"special_duration": 150.0,
		"desc": "+14% velocidade · -35% sede",
		"items": ["Moqueca de peixe", "Tacacá", "Caldeirada de tambaqui", "Acarajé", "Tapioca", "Cuscuz nordestino", "Pão de queijo", "Cocada", "Beiju de folha"]
	}
}

const QUESTS := [
	{
		"id": "q_book", "track": "main", "npc": "",
		"title": "O Livro Esquecido",
		"desc": "Entre na antiga casa em ruínas e recupere o Livro da Floresta sobre a mesa.",
		"icon": "home_diary", "goal_target": "forest_book",
		"reward_items": {},
		"reward_xp": {"lore_xp": 4},
		"reward_label": "+4 Saberes iniciais no Livro"
	},
	{
		"id": "q_first_fire", "track": "main", "npc": "",
		"title": "Fogueira na Clareira",
		"desc": "Abra a Criação [B], posicione uma fogueira (2× Lenha) e interaja [E] para acendê-la.",
		"icon": "campfire_lit", "goal_target": "wood_clareira",
		"reward_items": {"Resina de breu": 2},
		"reward_xp": {"lore_xp": 2},
		"reward_label": "+2× Resina de breu, +2 Saberes"
	},
	{
		"id": "q_first_meal", "track": "main", "npc": "",
		"title": "Sabor da Brasa",
		"desc": "Asse Castanha, Macaxeira ou Peixe na fogueira — ou prepare uma receita tradicional.",
		"icon": "tacaca_bowl", "goal_target": "castanhal",
		"reward_items": {"Açaí": 2, "Mel": 1},
		"reward_xp": {"cook_xp": 2},
		"reward_label": "+2× Açaí, +1× Mel, +2 XP Culinária"
	},
	{
		"id": "q_first_tool", "track": "main", "npc": "",
		"title": "Mãos de Sobrevivente",
		"desc": "Reúna materiais na mata e construa sua primeira ferramenta no tronco de criação ao lado da casa.",
		"icon": "water_gourd", "goal_target": "wood_clareira",
		"reward_items": {"Material de abrigo": 2},
		"reward_xp": {"lore_xp": 2},
		"reward_label": "+2× Material de abrigo, +2 Saberes"
	},
	{
		"id": "q_village_visit", "track": "main", "npc": "",
		"title": "A Aldeia na Mata",
		"desc": "Siga a trilha leste até a aldeia indígena e converse com Pajé Raoni ou os moradores.",
		"icon": "village_hut", "goal_target": "healer",
		"reward_items": {"Ervas de cura": 2, "Argila": 2},
		"reward_xp": {"lore_xp": 3},
		"reward_label": "+2× Ervas de cura, +2× Argila, +3 Saberes"
	},
	{
		"id": "q_varzea_expedition", "track": "main", "npc": "",
		"title": "Rumo à Várzea",
		"desc": "Cruze a trilha leste até a borda do mapa para alcançar a Várzea dos Cultivos & Engenho.",
		"icon": "corn", "goal_target": "mata_to_varzea",
		"reward_items": {"Milho verde": 2, "Mandioca": 2},
		"reward_xp": {"cook_xp": 2, "lore_xp": 2},
		"reward_label": "+2× Milho verde, +2× Mandioca, +2 XP Culinária"
	},
	{
		"id": "q_costa_expedition", "track": "main", "npc": "",
		"title": "Brisa dos Coqueirais",
		"desc": "Atravesse a Várzea até a trilha sul para descobrir a Foz dos Coqueirais & Dendê.",
		"icon": "coconut_palm", "goal_target": "varzea_to_costa",
		"reward_items": {"Coco": 2, "Sal": 2},
		"reward_xp": {"cook_xp": 3, "lore_xp": 3},
		"reward_label": "+2× Coco, +2× Sal, +3 XP Culinária"
	},
	{
		"id": "q_restored_home", "track": "main", "npc": "",
		"title": "Lar Restaurado da Floresta",
		"desc": "Reforme lentamente a antiga casa na bancada externa até o estágio 5 (Lar Restaurado).",
		"icon": "cabin_restored", "goal_target": "shelter_work",
		"reward_items": {"Antídoto da floresta": 2, "Elixir de guaraná": 2},
		"reward_xp": {"lore_xp": 5, "cook_xp": 4},
		"reward_label": "+2× Antídoto, +2× Elixir de guaraná, +5 Saberes"
	},
	{
		"id": "q_raoni_herbs", "track": "village", "npc": "Pajé Raoni",
		"title": "Raoni · Ervas da Cura",
		"desc": "Entregue 2 ervas medicinais (Copaíba, Andiroba, Jambu ou Pariri) ao Pajé Raoni na aldeia.",
		"icon": "healer", "goal_target": "healer",
		"reward_items": {"Antídoto da floresta": 1, "Copaíba": 2},
		"reward_xp": {"lore_xp": 4},
		"reward_label": "+1× Antídoto da floresta, +2× Copaíba, +4 Saberes"
	},
	{
		"id": "q_yara_culinary", "track": "village", "npc": "Anciã Yara",
		"title": "Yara · Memória do Sabor",
		"desc": "Prepare ao menos 3 pratos ou receitas diferentes na fogueira ou estações culinárias.",
		"icon": "feijoada_bowl", "goal_target": "elder",
		"reward_items": {"Açúcar mascavo": 3, "Canela": 2},
		"reward_xp": {"cook_xp": 4},
		"reward_label": "+3× Açúcar mascavo, +2× Canela, +4 XP Culinária"
	},
	{
		"id": "q_caua_hunt", "track": "village", "npc": "Caçador Cauã",
		"title": "Cauã · Trilha do Caçador",
		"desc": "Construa seu Arco indígena e atinja Nível 2 em Caça ou em Pesca.",
		"icon": "hunting_bow", "goal_target": "hunter_npc",
		"reward_items": {"Carne de caça": 2, "Tambaqui": 2},
		"reward_xp": {"hunt_xp": 3},
		"reward_label": "+2× Carne de caça, +2× Tambaqui, +3 XP Caça"
	},
	{
		"id": "q_iuri_craft", "track": "village", "npc": "Artesão Iuri",
		"title": "Iuri · Oficina da Floresta",
		"desc": "Produza 3 utensílios artesanais na Criação [B] e construa 2 estações culinárias.",
		"icon": "clay_oven", "goal_target": "craftsman",
		"reward_items": {"Material de abrigo": 4, "Lenha": 4},
		"reward_xp": {"cook_xp": 3, "lore_xp": 2},
		"reward_label": "+4× Material de abrigo, +4× Lenha, +3 XP Culinária"
	}
]

const ACHIEVEMENTS := [
	{"id": "ach_book", "title": "Guardião das Folhas", "desc": "Encontrou o antigo Livro da Floresta na casa abandonada.", "category": "Jornada", "icon": "home_diary"},
	{"id": "ach_fire_rain", "title": "Fogo à Prova de Chuva", "desc": "Protegeu uma fogueira com Resina de breu-branco.", "category": "Sobrevivência", "icon": "breu_resin"},
	{"id": "ach_first_dish", "title": "Primeira Brasa", "desc": "Preparou seu primeiro alimento ou prato típico.", "category": "Culinária", "icon": "tacaca_bowl"},
	{"id": "ach_chef_5", "title": "Cozinheiro da Mata", "desc": "Preparou 5 receitas diferentes da cozinha amazônica e brasileira.", "category": "Culinária", "icon": "moquem_fish"},
	{"id": "ach_chef_12", "title": "Mestre dos Sabores", "desc": "Preparou 12 receitas diferentes ao longo da jornada.", "category": "Culinária", "icon": "feijoada_bowl"},
	{"id": "ach_builder_3", "title": "Mestre do Engenho", "desc": "Instalou 3 estações culinárias nos marcos integrados.", "category": "Construção", "icon": "panela_barro_prop"},
	{"id": "ach_utensils_5", "title": "Artesão Completo", "desc": "Produziu 5 utensílios tradicionais na Criação [B].", "category": "Construção", "icon": "batedor_manteiga"},
	{"id": "ach_shelter_3", "title": "Teto Firme", "desc": "Restaurou a casa abandonada até o estágio Paredes Rebocadas.", "category": "Abrigo", "icon": "cabin_stage_3"},
	{"id": "ach_shelter_5", "title": "Lar da Floresta", "desc": "Concluiu todos os 5 estágios da reforma da casa.", "category": "Abrigo", "icon": "cabin_restored"},
	{"id": "ach_zones_all", "title": "Caminhante das 3 Zonas", "desc": "Explorou a Clareira, a Várzea e a Foz dos Coqueirais.", "category": "Exploração", "icon": "coconut_palm"},
	{"id": "ach_pirarucu", "title": "Gigante do Igarapé", "desc": "Catalogou e pescou ou cozinhou o lendário Pirarucu.", "category": "Exploração", "icon": "fishing_rod"},
	{"id": "ach_special_dish", "title": "Toque de Ouro ★", "desc": "Finalizou uma receita ou pesca no ponto Especial ★.", "category": "Maestria", "icon": "caldeirada_bowl"},
	{"id": "ach_healer_friend", "title": "Amigo do Pajé", "desc": "Ajudou e foi tratado pelo Pajé Raoni ao menos 3 vezes.", "category": "Aldeia", "icon": "healer_portrait"},
	{"id": "ach_compendium_15", "title": "Etnobotânico", "desc": "Registrou 15 saberes naturais no Livro da Floresta.", "category": "Saberes", "icon": "acai_bunch"},
	{"id": "ach_elder", "title": "Ancião da Amazônia", "desc": "Alcançou a fase final do ciclo de vida como Ancião.", "category": "Ciclo de Vida", "icon": "elder_portrait"},
	{"id": "ach_all_tools", "title": "Sobrevivente Equipado", "desc": "Construiu todas as ferramentas de sobrevivência no tronco de criação.", "category": "Sobrevivência", "icon": "hunting_bow"}
]

const COMPOST_TIME := 8.0
var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/recipes.json"))
var culinary: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/culinary.json"))
var state: Dictionary
var hands: Dictionary = {}
var participants := 1
var pending_toasts: Array = []
var _evaluating_progression := false

func _default_placed_stations() -> Dictionary:
	return {}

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
	return {"hp": 80.0, "hunger": 100.0, "thirst": 85.0, "stamina": 80.0, "poison": 0.0, "wound": 0.0}

func _empty_inventory() -> Array:
	var slots: Array = []
	for _i in range(INV_SLOTS):
		slots.append({"item": "", "count": 0, "special": false})
	return slots

func _empty_usable_bar() -> Array:
	var slots: Array = []
	for _i in range(USABLE_SLOTS):
		slots.append({"item": "", "special": false})
	return slots

func _init() -> void:
	state = {
		"version": 16,
		"avatar": 0,
		"playtime": 0.0,
		"inventories": {1: _empty_inventory()},
		"selected_slot": {1: -1},
		"usable_bar": {1: _empty_usable_bar()},
		"active_usable": {1: -1},
		"time": 0.0,
		"last_day": 0,
		"book_found": false,
		"book": [],
		"unlocked_tools": [0],
		"crafted_utensils": [],
		"tool_craft_stage": 0,
		"tool_craft_progress": 0,
		"built_stations": {},
		"placed_stations": _default_placed_stations(),
		"shelter_stage": 0,
		"shelter_progress": 0,
		"campfires": {},
		"next_dyn_id": 1,
		"vitals": {1: _default_vitals()},
		"age_stage": 0,
		"hunt_xp": 0,
		"fish_xp": 0,
		"cook_xp": 0,
		"lore_xp": 0,
		"shaman_heals": 0,
		"cooked_meals": 0,
		"cooked_dishes": [],
		"visited_zones": ["mata"],
		"village_visited": false,
		"breu_protected_fire": false,
		"special_crafted": false,
		"buffs": {},
		"quests_completed": [],
		"active_quest": "q_book",
		"achievements": [],
		"rested_until": 0.0,
		"table_feast": {},
		"village_trust": 0,
		"daily_order_done_day": -1,
		"water": 0,
		"plots": [],
		"groves": {},
		"herbs": _default_herbs(),
		"woods": _default_woods(),
		"gather_cd": {},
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
	elif not vitals_map[id].has("thirst"):
		vitals_map[id]["thirst"] = 85.0
	return vitals_map[id]

func item_icon(item_name: String) -> String:
	var cicons: Dictionary = culinary.get("item_icons", {})
	if cicons.has(item_name):
		return str(cicons[item_name])
	return str(ICON.get(item_name, "roots"))

func ensure_inventory(id: int) -> Array:
	var invs: Dictionary = state.get("inventories", {})
	if not invs.has(id) or not invs[id] is Array or invs[id].size() < INV_SLOTS:
		invs[id] = _empty_inventory()
		state.inventories = invs
	return invs[id]

func ensure_usable_bar(id: int) -> Array:
	var umap: Dictionary = state.get("usable_bar", {})
	if not umap.has(id) or not umap[id] is Array:
		umap[id] = _empty_usable_bar()
		state["usable_bar"] = umap
	var arr: Array = umap[id]
	while arr.size() < USABLE_SLOTS:
		arr.append({"item": "", "special": false})
	return arr

func active_usable_of(id: int) -> int:
	var amap: Dictionary = state.get("active_usable", {})
	return int(amap.get(id, -1))

func _find_inv_slot_for(inv: Array, item_name: String, prefer_special: bool) -> int:
	if item_name.is_empty():
		return -1
	var fallback := -1
	for i in range(inv.size()):
		var sl: Dictionary = inv[i]
		if int(sl.get("count", 0)) > 0 and str(sl.get("item", "")) == item_name:
			if bool(sl.get("special", false)) == prefer_special:
				return i
			if fallback < 0:
				fallback = i
	return fallback

func selected_slot_of(id: int) -> int:
	var smap: Dictionary = state.get("selected_slot", {})
	return int(smap.get(id, -1))

func sync_hand_from_slot(id: int) -> void:
	var inv := ensure_inventory(id)
	var ubar := ensure_usable_bar(id)
	for ui in range(ubar.size()):
		var uentry: Dictionary = ubar[ui]
		var unm := str(uentry.get("item", ""))
		if unm != "" and _find_inv_slot_for(inv, unm, bool(uentry.get("special", false))) < 0:
			ubar[ui] = {"item": "", "special": false}
	var smap: Dictionary = state.get("selected_slot", {})
	var amap: Dictionary = state.get("active_usable", {})
	var au := int(amap.get(id, -1))
	if au >= 0 and au < ubar.size():
		var uentry: Dictionary = ubar[au]
		var unm := str(uentry.get("item", ""))
		if unm != "":
			var match_idx := _find_inv_slot_for(inv, unm, bool(uentry.get("special", false)))
			if match_idx >= 0:
				smap[id] = match_idx
				state.selected_slot = smap
				hands[id] = unm
				if bool(inv[match_idx].get("special", false)):
					state.special_hands[id] = true
				else:
					state.special_hands.erase(id)
				return
		amap[id] = -1
		state["active_usable"] = amap
	else:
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
	smap[id] = -1
	state.selected_slot = smap
	hands[id] = ""
	state.special_hands.erase(id)

func select_inventory_slot(id: int, slot_idx: int) -> void:
	var smap: Dictionary = state.get("selected_slot", {})
	var amap: Dictionary = state.get("active_usable", {})
	amap[id] = -1
	state["active_usable"] = amap
	var inv := ensure_inventory(id)
	if slot_idx < 0 or slot_idx >= inv.size() or int(inv[slot_idx].get("count", 0)) <= 0:
		smap[id] = -1
		state.selected_slot = smap
		hands[id] = ""
		state.special_hands.erase(id)
		return
	smap[id] = slot_idx
	state.selected_slot = smap
	sync_hand_from_slot(id)

func select_usable_slot(id: int, usable_idx: int) -> void:
	var ubar := ensure_usable_bar(id)
	var amap: Dictionary = state.get("active_usable", {})
	if usable_idx < 0 or usable_idx >= ubar.size() or str(ubar[usable_idx].get("item", "")) == "":
		amap[id] = -1
		state["active_usable"] = amap
		select_inventory_slot(id, -1)
		return
	amap[id] = usable_idx
	state["active_usable"] = amap
	sync_hand_from_slot(id)

func assign_usable_slot(id: int, usable_idx: int, inv_slot_idx: int) -> void:
	if usable_idx < 0 or usable_idx >= USABLE_SLOTS:
		return
	var inv := ensure_inventory(id)
	if inv_slot_idx < 0 or inv_slot_idx >= inv.size():
		return
	var sl: Dictionary = inv[inv_slot_idx]
	var nm := str(sl.get("item", ""))
	if int(sl.get("count", 0)) <= 0 or nm.is_empty():
		return
	var sp := bool(sl.get("special", false))
	var ubar := ensure_usable_bar(id)
	for i in range(ubar.size()):
		if i != usable_idx and str(ubar[i].get("item", "")) == nm and bool(ubar[i].get("special", false)) == sp:
			ubar[i] = {"item": "", "special": false}
	ubar[usable_idx] = {"item": nm, "special": sp}
	select_usable_slot(id, usable_idx)

func assign_item_to_usable(id: int, item_name: String, usable_idx: int = -1, prefer_special: bool = false) -> void:
	var inv := ensure_inventory(id)
	var inv_idx := _find_inv_slot_for(inv, item_name, prefer_special)
	if inv_idx < 0:
		return
	var target_u := usable_idx
	if target_u < 0:
		var ubar := ensure_usable_bar(id)
		for i in range(ubar.size()):
			if str(ubar[i].get("item", "")) == item_name:
				target_u = i
				break
		if target_u < 0:
			for i in range(ubar.size()):
				if str(ubar[i].get("item", "")) == "":
					target_u = i
					break
		if target_u < 0:
			target_u = maxi(0, active_usable_of(id))
	assign_usable_slot(id, target_u, inv_idx)

func swap_usable_slots(id: int, a: int, b: int) -> void:
	if a == b or a < 0 or b < 0 or a >= USABLE_SLOTS or b >= USABLE_SLOTS:
		return
	var ubar := ensure_usable_bar(id)
	var tmp: Dictionary = ubar[a].duplicate()
	ubar[a] = ubar[b].duplicate()
	ubar[b] = tmp
	var amap: Dictionary = state.get("active_usable", {})
	var cur := int(amap.get(id, -1))
	if cur == a:
		amap[id] = b
	elif cur == b:
		amap[id] = a
	state["active_usable"] = amap
	sync_hand_from_slot(id)

func clear_usable_slot(id: int, usable_idx: int) -> void:
	if usable_idx < 0 or usable_idx >= USABLE_SLOTS:
		return
	var ubar := ensure_usable_bar(id)
	ubar[usable_idx] = {"item": "", "special": false}
	var amap: Dictionary = state.get("active_usable", {})
	if int(amap.get(id, -1)) == usable_idx:
		amap[id] = -1
		state["active_usable"] = amap
		var smap: Dictionary = state.get("selected_slot", {})
		smap[id] = -1
		state.selected_slot = smap
	sync_hand_from_slot(id)

func has_space_for(_id: int, item: String, _special: bool = false) -> bool:
	return not item.is_empty()

static func star_count(slot: Dictionary) -> int:
	return int(slot.get("stars", slot.count if slot.get("special", false) else 0))

func set_stack(slot: Dictionary, count: int, stars: int) -> void:
	slot.count = count
	slot.stars = clampi(stars, 0, count)
	slot.special = slot.stars > 0

func add_item(id: int, item: String, special: bool = false, _auto_select: bool = false, qty: int = 1) -> bool:
	if item.is_empty() or qty <= 0: return false
	var inv := ensure_inventory(id)
	var chosen := -1
	for i in range(inv.size()):
		var sl: Dictionary = inv[i]
		if str(sl.get("item", "")) == item and int(sl.count) > 0:
			set_stack(sl, int(sl.count) + qty, star_count(sl) + (qty if special else 0))
			chosen = i
			break
	if chosen < 0:
		for i in range(inv.size()):
			var sl: Dictionary = inv[i]
			if int(sl.get("count", 0)) <= 0 or str(sl.get("item", "")) == "":
				sl.item = item
				set_stack(sl, qty, qty if special else 0)
				chosen = i
				break
	if chosen < 0:
		var base_idx := inv.size()
		for _k in range(4):
			inv.append({"item": "", "count": 0, "special": false})
		inv[base_idx] = {"item": item, "count": qty, "special": special}
	sync_hand_from_slot(id)
	return true

func take_active_item(id: int) -> bool:
	var hand: String = hands.get(id, "")
	if hand.is_empty(): return false
	var inv := ensure_inventory(id)
	var idx := selected_slot_of(id)
	if idx < 0 or idx >= inv.size() or str(inv[idx].get("item", "")) != hand or int(inv[idx].get("count", 0)) <= 0:
		idx = _find_inv_slot_for(inv, hand, bool(state.special_hands.get(id, false)))
	if idx >= 0 and idx < inv.size():
		var sl: Dictionary = inv[idx]
		set_stack(sl, int(sl.count) - 1, star_count(sl) - 1)
		if int(sl.count) <= 0:
			sl.item = ""
			sl.count = 0
			sl.special = false
		if active_usable_of(id) >= 0:
			sync_hand_from_slot(id)
		else:
			if int(sl.count) <= 0:
				var next_same := _find_inv_slot_for(inv, hand, false)
				select_inventory_slot(id, next_same)
			else:
				sync_hand_from_slot(id)
		return true
	hands[id] = ""
	state.special_hands.erase(id)
	return true

func swap_inventory_slots(id: int, a: int, b: int) -> void:
	var inv := ensure_inventory(id)
	if a == b or a < 0 or b < 0 or a >= inv.size() or b >= inv.size(): return
	var sa: Dictionary = inv[a]
	var sb: Dictionary = inv[b]
	if str(sa.get("item", "")) != "" and str(sa.get("item", "")) == str(sb.get("item", "")):
		set_stack(sb, int(sb.count) + int(sa.count), star_count(sb) + star_count(sa))
		sa.item = ""; set_stack(sa, 0, 0)
		if selected_slot_of(id) == a: state.selected_slot[id] = b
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
			if m.item == sl.item:
				set_stack(m, int(m.count) + rem, star_count(m) + star_count(sl))
				rem = 0
				break
		if rem > 0:
			merged.append(sl.duplicate())
	merged.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return str(x.item) < str(y.item))
	var target_len := maxi(INV_SLOTS, ((merged.size() + 3) / 4) * 4)
	inv.resize(target_len)
	for i in range(target_len):
		if i < merged.size():
			inv[i] = merged[i]
		else:
			inv[i] = {"item": "", "count": 0, "special": false}
	var new_sel := -1
	if cur_item != "":
		for i in range(inv.size()):
			if str(inv[i].get("item", "")) == cur_item and int(inv[i].get("count", 0)) > 0:
				new_sel = i
				break
	select_inventory_slot(id, new_sel)

func drop_inventory_slot(id: int, slot_idx: int) -> String:
	var inv := ensure_inventory(id)
	if slot_idx < 0 or slot_idx >= inv.size(): return ""
	var sl: Dictionary = inv[slot_idx]
	if int(sl.get("count", 0)) <= 0 or str(sl.get("item", "")) == "": return ""
	var dropped := str(sl.item)
	set_stack(sl, int(sl.count) - 1, star_count(sl) - 1)
	if int(sl.count) <= 0:
		sl.item = ""; sl.count = 0; sl.special = false
	sync_hand_from_slot(id)
	return "Descartou 1× %s da mochila." % dropped

func consume_slot(id: int, slot_idx: int) -> String:
	var inv := ensure_inventory(id)
	if slot_idx < 0 or slot_idx >= inv.size(): return ""
	var sl: Dictionary = inv[slot_idx]
	if int(sl.get("count", 0)) <= 0: return ""
	var item := str(sl.get("item", ""))
	if not (REMEDIES.has(item) or MEAL_VALUES.has(item) or RAW_FOODS.has(item) or not culinary_dish_stats(item).is_empty()):
		return ""
	var prev_sel := selected_slot_of(id)
	select_inventory_slot(id, slot_idx)
	var msg := consume_hand(id)
	if prev_sel != slot_idx and prev_sel >= 0 and prev_sel < inv.size() and int(inv[prev_sel].get("count", 0)) > 0:
		select_inventory_slot(id, prev_sel)
	return msg

func _alias_names(item_name: String) -> Array:
	if INGREDIENT_ALIASES.has(item_name):
		return INGREDIENT_ALIASES[item_name]
	return [item_name]

func inventory_total(id: int, item_name: String) -> int:
	var names := _alias_names(item_name)
	var inv := ensure_inventory(id)
	var total := 0
	for sl: Dictionary in inv:
		var nm := str(sl.get("item", ""))
		if int(sl.get("count", 0)) > 0 and names.has(nm):
			total += int(sl.count)
	return total

func has_ingredients(id: int, reqs: Dictionary) -> bool:
	for req_name: String in reqs:
		if inventory_total(id, req_name) < int(reqs[req_name]):
			return false
	return true

func consume_ingredients(id: int, reqs: Dictionary) -> bool:
	if not has_ingredients(id, reqs):
		return false
	var inv := ensure_inventory(id)
	for req_name: String in reqs:
		var need := int(reqs[req_name])
		var names := _alias_names(req_name)
		for i in range(inv.size()):
			if need <= 0: break
			var sl: Dictionary = inv[i]
			if int(sl.get("count", 0)) > 0 and names.has(str(sl.get("item", ""))):
				var take := mini(need, int(sl.count))
				set_stack(sl, int(sl.count) - take, star_count(sl) - take)
				need -= take
				if int(sl.count) <= 0:
					sl.item = ""; sl.count = 0; sl.special = false
	sync_hand_from_slot(id)
	return true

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
	var ubar := ensure_usable_bar(id)
	for ui in range(ubar.size()):
		var ue: Dictionary = ubar[ui]
		var nm := str(ue.get("item", ""))
		if nm != "":
			var cnt := inventory_count(id, nm)
			if cnt > 0:
				entries.append({"kind": "usable", "usable_idx": ui, "item": nm, "icon": item_icon(nm), "count": cnt, "special": bool(ue.get("special", false)), "name": nm})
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

func utensil_defs() -> Array:
	return culinary.get("utensils", [])

func station_defs() -> Array:
	return culinary.get("stations", [])

func station_def(station_type: String) -> Dictionary:
	var canonical := "forno_lenha" if station_type == "oven" or station_type == "clay_oven" else station_type
	for sd: Dictionary in station_defs():
		if str(sd.get("id", "")) == canonical:
			return sd
	return {}

func station_type_of(key: String) -> String:
	if key == "oven" or key == "clay_oven": return "forno_lenha"
	if state.campfires.has(key): return "campfire"
	var pmap: Dictionary = state.get("placed_stations", {})
	if pmap.has(key):
		return str(pmap[key].get("type", ""))
	return ""

func has_utensil(utensil_id: String) -> bool:
	var arr: Array = state.get("crafted_utensils", [])
	return arr.has(utensil_id)

func craft_utensil(id: int, utensil_id: String) -> Dictionary:
	if has_utensil(utensil_id):
		return {"ok": true, "msg": "Utensílio já fabricado na oficina."}
	var target_def: Dictionary = {}
	for ud: Dictionary in utensil_defs():
		if str(ud.get("id", "")) == utensil_id:
			target_def = ud
			break
	if target_def.is_empty():
		return {"ok": false, "msg": "Utensílio desconhecido."}
	var cost: Dictionary = target_def.get("cost", {})
	if not consume_ingredients(id, cost):
		return {"ok": false, "msg": "Faltam materiais na mochila para %s." % str(target_def.name)}
	var arr: Array = state.get("crafted_utensils", [])
	arr.append(utensil_id)
	state.crafted_utensils = arr
	discover(str(target_def.name))
	evaluate_progression(id)
	return {"ok": true, "msg": "Utensílio artesanal criado: %s!" % str(target_def.name)}

func culinary_dish_stats(item_name: String) -> Dictionary:
	for rec: Dictionary in culinary.get("dish_recipes", []):
		if str(rec.get("out", "")) == item_name:
			return rec.get("stats", {})
	return {}

func station_built(key: String) -> bool:
	if BUILD_COSTS.has(key):
		var cur := int(state.get("built_stations", {}).get(key, 0))
		return cur >= int(BUILD_COSTS[key][1])
	if state.get("placed_stations", {}).has(key):
		return true
	return true

func station_stake_visible(key: String) -> bool:
	if BUILD_COSTS.has(key):
		return bool(state.get("book_found", false))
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

func cook_level() -> int:
	var xp := int(state.get("cook_xp", 0))
	for i in range(COOK_XP_LEVELS.size() - 1, -1, -1):
		if xp >= COOK_XP_LEVELS[i]:
			return i + 1
	return 1

func cook_speed_mult() -> float:
	return maxf(0.65, 1.0 - 0.08 * float(cook_level() - 1))

func meal_buff_for(item_name: String) -> Dictionary:
	for kind: String in MEAL_BUFF_SPECS:
		var spec: Dictionary = MEAL_BUFF_SPECS[kind]
		if item_name in spec.get("items", []):
			return {
				"kind": kind,
				"name": str(spec.name),
				"desc": str(spec.desc),
				"duration": float(spec.duration),
				"special_duration": float(spec.special_duration)
			}
	return {}

func active_buff(id: int) -> Dictionary:
	var buffs: Dictionary = state.get("buffs", {})
	var b: Dictionary = buffs.get(id, buffs.get(str(id), {}))
	if b.is_empty():
		return {}
	if state.time >= float(b.get("until", 0.0)):
		return {}
	return b

func move_speed_mult(id: int) -> float:
	if str(active_buff(id).get("kind", "")) == "agility":
		return 1.14
	return 1.0

func is_rested() -> bool:
	return state.time < float(state.get("rested_until", 0.0))

func rested_remaining() -> float:
	return maxf(0.0, float(state.get("rested_until", 0.0)) - state.time)

func _grant_meal_buff(id: int, item_name: String, is_special: bool, dur_mult: float = 1.0) -> Dictionary:
	var spec := meal_buff_for(item_name)
	if spec.is_empty():
		return {}
	var dur := (float(spec.special_duration) if is_special else float(spec.duration)) * dur_mult
	var buffs: Dictionary = state.get("buffs", {})
	var entry := {
		"kind": str(spec.kind),
		"name": str(spec.name),
		"desc": str(spec.desc),
		"until": state.time + dur
	}
	buffs[id] = entry
	state.buffs = buffs
	return entry

func seasonal_ecology_note() -> String:
	if Weather.season_index(state.time) == 0:
		return "Cheia: ervas brotam +35% mais rápido · pesca +20% ágil · peçonhentos ativos"
	return "Vazante: frutos/castanhas +35% mais rápido com safra extra · mata mais calma"

func daily_event() -> Dictionary:
	var day := Weather.day_index(state.time)
	return DAILY_EVENTS[day % DAILY_EVENTS.size()]

func daily_event_id() -> String:
	return str(daily_event().id)

func next_life_milestone_note() -> String:
	var cur := life_stage()
	var lived_days := Weather.day_index(state.time) + 1
	var sh := int(state.get("shelter_stage", 0))
	var lore := int(state.book.size())
	if cur == 0:
		return "Próxima fase (Jovem): Dia %d/4 · Abrigo %d/1 · Livro encontrado (ou Dia 6)" % [mini(lived_days, 4), mini(sh, 1)]
	if cur == 1:
		return "Próxima fase (Adulto): Dia %d/8 · Abrigo %d/2 · Saberes %d/6 (ou Dia 14)" % [mini(lived_days, 8), mini(sh, 2), mini(lore, 6)]
	if cur == 2:
		return "Próxima fase (Ancião): Dia %d/13 · Abrigo %d/3 · Saberes %d/10 (ou Dia 24)" % [mini(lived_days, 13), mini(sh, 3), mini(lore, 10)]
	return "Fase máxima alcançada: Guardião Ancião da Amazônia."

func village_trust_level() -> int:
	var pts := int(state.get("village_trust", 0))
	var lvl := 0
	for i in range(TRUST_LEVELS.size()):
		if pts >= TRUST_LEVELS[i]:
			lvl = i
	if life_stage() == 3:
		lvl = maxi(lvl, 3)
	return lvl

func daily_order() -> Dictionary:
	var day := Weather.day_index(state.time)
	var base: Dictionary = DAILY_ORDERS[day % DAILY_ORDERS.size()].duplicate(true)
	base["day"] = day
	base["done"] = int(state.get("daily_order_done_day", -1)) == day
	base["npc_name"] = str(NPC_NAMES.get(str(base.npc), str(base.npc)))
	return base

func _try_complete_daily_order(id: int, npc_key: String, hand: String) -> String:
	var ord := daily_order()
	if bool(ord.done) or str(ord.npc) != npc_key or hand != str(ord.item):
		return ""
	take_active_item(id)
	state["daily_order_done_day"] = int(ord.day)
	state["village_trust"] = int(state.get("village_trust", 0)) + 2
	var bonus_first := 1 if village_trust_level() >= 3 else 0
	var r_items: Dictionary = ord.get("reward", {})
	var idx_r := 0
	for r_k: String in r_items:
		var r_q := int(r_items[r_k]) + (bonus_first if idx_r == 0 else 0)
		add_item(id, r_k, false, false, r_q)
		discover(r_k)
		idx_r += 1
	var r_xp: Dictionary = ord.get("xp", {})
	for xk: String in r_xp:
		state[xk] = int(state.get(xk, 0)) + int(r_xp[xk])
	pending_toasts.append({
		"kind": "quest",
		"id": "daily_%d" % int(ord.day),
		"title": "Encomenda de " + str(ord.npc_name),
		"subtitle": str(ord.label) + (" (+1 bônus Respeito)" if bonus_first > 0 else ""),
		"icon": item_icon(str(ord.item))
	})
	evaluate_progression(id)
	return "%s · Gratidão pelo envio de %s! Receba %s na mochila (Respeito da Aldeia Nv.%d)." % [str(ord.npc_name), str(ord.item).to_lower(), str(ord.label), village_trust_level()]

func _npc_context_prefix() -> String:
	if life_stage() == 3:
		return "Saudações ao Ancião da Mata! "
	if Weather.raining(state.time):
		return "Sob a chuva da mata, "
	if Weather.is_night(state.time):
		return "Ao calor das brasas noturnas, "
	return "Na claridade de hoje, "

func mark_zone_visited(zone_name: String, id: int = 1) -> void:
	if not (zone_name in ["mata", "varzea", "costa"]):
		return
	var vz: Array = state.get("visited_zones", ["mata"])
	if not vz.has(zone_name):
		vz.append(zone_name)
		state.visited_zones = vz
		evaluate_progression(id)

func quest_def(qid: String) -> Dictionary:
	for q: Dictionary in QUESTS:
		if str(q.id) == qid:
			return q
	return {}

func quest_progress(qid: String) -> Dictionary:
	var done_list: Array = state.get("quests_completed", [])
	var cur := 0
	var mx := 1
	var met := false
	match qid:
		"q_book":
			met = bool(state.get("book_found", false))
			cur = 1 if met else 0
		"q_first_fire":
			met = bool(state.get("first_fire_lit", false))
			cur = 1 if met else 0
		"q_first_meal":
			met = int(state.get("cooked_meals", 0)) >= 1 or not state.get("cooked_dishes", []).is_empty()
			cur = 1 if met else 0
		"q_first_tool":
			cur = maxi(0, state.get("unlocked_tools", [0]).size() - 1)
			mx = 1
			met = cur >= 1
		"q_village_visit":
			met = bool(state.get("village_visited", false))
			cur = 1 if met else 0
		"q_varzea_expedition":
			met = "varzea" in state.get("visited_zones", [])
			cur = 1 if met else 0
		"q_costa_expedition":
			met = "costa" in state.get("visited_zones", [])
			cur = 1 if met else 0
		"q_restored_home":
			mx = 5
			cur = clampi(int(state.get("shelter_stage", 0)), 0, 5)
			met = cur >= 5
		"q_raoni_herbs":
			mx = 2
			cur = clampi(int(state.get("shaman_heals", 0)), 0, 2)
			met = cur >= 2
		"q_yara_culinary":
			mx = 3
			cur = clampi(state.get("cooked_dishes", []).size(), 0, 3)
			met = cur >= 3
		"q_caua_hunt":
			mx = 2
			cur = (1 if has_tool(4) else 0) + (1 if (hunt_level() >= 2 or fish_level() >= 2) else 0)
			met = cur >= 2
		"q_iuri_craft":
			mx = 5
			var uc := mini(3, state.get("crafted_utensils", []).size())
			var sc := mini(2, state.get("placed_stations", {}).size())
			cur = uc + sc
			met = uc >= 3 and sc >= 2
	return {"cur": cur, "max": mx, "done": done_list.has(qid) or met}

func current_active_quest() -> Dictionary:
	var aq := str(state.get("active_quest", ""))
	var done_list: Array = state.get("quests_completed", [])
	if aq != "" and not done_list.has(aq):
		var qd := quest_def(aq)
		if not qd.is_empty():
			return qd
	for q: Dictionary in QUESTS:
		if str(q.track) == "main" and not done_list.has(str(q.id)):
			return q
	for q: Dictionary in QUESTS:
		if not done_list.has(str(q.id)):
			return q
	return {}

func set_active_quest(qid: String) -> void:
	if not quest_def(qid).is_empty():
		state["active_quest"] = qid

func achievement_def(aid: String) -> Dictionary:
	for a: Dictionary in ACHIEVEMENTS:
		if str(a.id) == aid:
			return a
	return {}

func achievement_progress(aid: String) -> Dictionary:
	var unlocked: Array = state.get("achievements", [])
	var cur := 0
	var mx := 1
	var met := false
	match aid:
		"ach_book":
			met = bool(state.get("book_found", false))
			cur = 1 if met else 0
		"ach_fire_rain":
			met = bool(state.get("breu_protected_fire", false))
			cur = 1 if met else 0
		"ach_first_dish":
			met = int(state.get("cooked_meals", 0)) >= 1 or not state.get("cooked_dishes", []).is_empty()
			cur = 1 if met else 0
		"ach_chef_5":
			mx = 5
			cur = mini(5, state.get("cooked_dishes", []).size())
			met = cur >= 5
		"ach_chef_12":
			mx = 12
			cur = mini(12, state.get("cooked_dishes", []).size())
			met = cur >= 12
		"ach_builder_3":
			mx = 3
			cur = mini(3, state.get("placed_stations", {}).size())
			met = cur >= 3
		"ach_utensils_5":
			mx = 5
			cur = mini(5, state.get("crafted_utensils", []).size())
			met = cur >= 5
		"ach_shelter_3":
			mx = 3
			cur = mini(3, int(state.get("shelter_stage", 0)))
			met = cur >= 3
		"ach_shelter_5":
			mx = 5
			cur = mini(5, int(state.get("shelter_stage", 0)))
			met = cur >= 5
		"ach_zones_all":
			mx = 3
			var vz: Array = state.get("visited_zones", ["mata"])
			cur = (1 if vz.has("mata") else 0) + (1 if vz.has("varzea") else 0) + (1 if vz.has("costa") else 0)
			met = cur >= 3
		"ach_pirarucu":
			met = state.book.has("Pirarucu") or ("Pirarucu na brasa" in state.get("cooked_dishes", []))
			cur = 1 if met else 0
		"ach_special_dish":
			met = bool(state.get("special_crafted", false))
			cur = 1 if met else 0
		"ach_healer_friend":
			mx = 3
			cur = mini(3, int(state.get("shaman_heals", 0)))
			met = cur >= 3
		"ach_compendium_15":
			mx = 15
			cur = mini(15, state.book.size())
			met = cur >= 15
		"ach_elder":
			mx = 3
			cur = mini(3, life_stage())
			met = cur >= 3
		"ach_all_tools":
			mx = TOOL_NAMES.size()
			cur = mini(mx, state.get("unlocked_tools", [0]).size())
			met = cur >= mx
	return {"cur": cur, "max": mx, "done": unlocked.has(aid) or met}

func evaluate_progression(id: int = 1) -> Array:
	if _evaluating_progression:
		return []
	_evaluating_progression = true
	var newly: Array = []
	var done_q: Array = state.get("quests_completed", [])
	for q: Dictionary in QUESTS:
		var qid := str(q.id)
		if done_q.has(qid):
			continue
		var qp := quest_progress(qid)
		if bool(qp.get("done", false)):
			done_q.append(qid)
			state.quests_completed = done_q
			var r_items: Dictionary = q.get("reward_items", {})
			for ritem: String in r_items:
				var rqty := int(r_items[ritem])
				if rqty > 0:
					add_item(id, ritem, false, false, rqty)
			var r_xp: Dictionary = q.get("reward_xp", {})
			for xp_k: String in r_xp:
				state[xp_k] = int(state.get(xp_k, 0)) + int(r_xp[xp_k])
			var toast_q := {
				"kind": "quest",
				"id": qid,
				"title": str(q.title),
				"subtitle": str(q.get("reward_label", "")),
				"icon": str(q.get("icon", "home_diary"))
			}
			pending_toasts.append(toast_q)
			newly.append(toast_q)

	var done_a: Array = state.get("achievements", [])
	for a: Dictionary in ACHIEVEMENTS:
		var aid := str(a.id)
		if done_a.has(aid):
			continue
		var ap := achievement_progress(aid)
		if bool(ap.get("done", false)):
			done_a.append(aid)
			state.achievements = done_a
			var toast_a := {
				"kind": "achievement",
				"id": aid,
				"title": str(a.title),
				"subtitle": str(a.desc),
				"icon": str(a.get("icon", "tacaca_bowl"))
			}
			pending_toasts.append(toast_a)
			newly.append(toast_a)

	var nxt := current_active_quest()
	state["active_quest"] = str(nxt.get("id", ""))
	_evaluating_progression = false
	if not newly.is_empty():
		_check_growth_milestone()
	return newly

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
		evaluate_progression(1)

func _check_growth_milestone() -> int:
	var lived_days := Weather.day_index(state.time) + 1
	var shelter := int(state.get("shelter_stage", 0))
	var lore := int(state.book.size())
	var current := life_stage()
	var target_stage := current
	if current == 0 and ((bool(state.get("book_found", false)) and lived_days >= 4 and shelter >= 1) or lived_days >= 6):
		target_stage = 1
	if target_stage <= 1 and current <= 1 and ((lived_days >= 8 and shelter >= 2 and lore >= 6) or lived_days >= 14):
		target_stage = 2
	if target_stage <= 2 and current <= 2 and ((lived_days >= 13 and shelter >= 3 and lore >= 10) or lived_days >= 24):
		target_stage = 3
	if target_stage > current:
		state.age_stage = target_stage
		for pid: Variant in state.vitals:
			var v: Dictionary = state.vitals[pid]
			v.hp = float(max_hp())
			v.stamina = float(max_stamina())
		pending_toasts.append({
			"kind": "milestone",
			"title": "Nova fase: %s!" % LIFE_STAGES[target_stage],
			"sub": "O tempo na floresta amadureceu sua jornada.",
			"icon": "elder_portrait" if target_stage == 3 else "home_diary"
		})
		evaluate_progression(1)
	return target_stage

func campfire_lit(fire_key: String = "campfire") -> bool:
	var cf: Dictionary = state.campfires.get(fire_key, {})
	return bool(cf.get("built", false)) and bool(cf.get("lit", false)) and float(cf.get("fuel", 0.0)) > 0.0

func near_any_lit_fire(pos: Vector2, anchors: Dictionary, radius: float = 175.0) -> bool:
	for fk: String in state.campfires:
		if not campfire_lit(fk): continue
		var fpos: Vector2 = anchors[fk] if anchors.has(fk) else Vector2.ZERO
		if not anchors.has(fk):
			var cf: Dictionary = state.campfires[fk]
			if cf.has("pos") and cf.pos is Array and cf.pos.size() == 2:
				fpos = Vector2(float(cf.pos[0]), float(cf.pos[1]))
			else:
				continue
		if pos.distance_to(fpos) <= radius:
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

func _apply_meal_nutrition(id: int, item_name: String, is_sp: bool, buff_dur_mult: float = 1.0) -> Dictionary:
	var v := ensure_peer(id)
	var mult := 1.25 if is_sp else 1.0
	if life_stage() == 3:
		mult *= 1.2
	var dish_st := culinary_dish_stats(item_name)
	if not dish_st.is_empty():
		v.hunger = minf(100.0, float(v.hunger) + float(dish_st.get("hunger", 35)) * mult)
		v.stamina = minf(float(max_stamina()), float(v.stamina) + float(dish_st.get("stamina", 24)) * mult)
		v.hp = minf(float(max_hp()), float(v.hp) + float(dish_st.get("hp", 12)) * mult)
		v["thirst"] = minf(100.0, float(v.get("thirst", 85.0)) + float(dish_st.get("thirst", 8)))
		return _grant_meal_buff(id, item_name, is_sp, buff_dur_mult)
	if MEAL_VALUES.has(item_name):
		var vals: Array = MEAL_VALUES[item_name]
		v.hunger = minf(100.0, float(v.hunger) + float(vals[0]) * mult)
		v.stamina = minf(float(max_stamina()), float(v.stamina) + float(vals[1]) * mult)
		v.hp = minf(float(max_hp()), float(v.hp) + float(vals[2]) * mult)
		v["thirst"] = minf(100.0, float(v.get("thirst", 85.0)) + (35.0 if ("Elixir" in item_name or "Tacacá" in item_name or "Caldeirada" in item_name or "Creme" in item_name) else 15.0))
		return _grant_meal_buff(id, item_name, is_sp, buff_dur_mult)
	return {}

func consume_hand(id: int) -> String:
	var hand: String = hands.get(id, "")
	var dish_st := culinary_dish_stats(hand)
	if hand.is_empty() or (not (REMEDIES.has(hand) or MEAL_VALUES.has(hand) or RAW_FOODS.has(hand)) and dish_st.is_empty()):
		return ""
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
		v["thirst"] = minf(100.0, float(v.get("thirst", 85.0)) + 28.0)
		take_active_item(id)
		return "Você usou %s · saúde e vigor restaurados!" % hand.to_lower()
	if not dish_st.is_empty() or MEAL_VALUES.has(hand):
		var granted := _apply_meal_nutrition(id, hand, is_sp, 1.0)
		take_active_item(id)
		state["meals_eaten"] = int(state.get("meals_eaten", 0)) + 1
		evaluate_progression(id)
		if not granted.is_empty():
			return "Você comeu %s · nutrição restaurada e efeito ativo: %s!" % [hand, str(granted.name)]
		return "Você comeu %s · nutrição e vigor restaurados!" % hand
	if RAW_FOODS.has(hand):
		var rvals: Array = RAW_FOODS[hand]
		v.hunger = minf(100.0, float(v.hunger) + float(rvals[0]))
		v.stamina = minf(float(max_stamina()), float(v.stamina) + float(rvals[1]))
		v["thirst"] = minf(100.0, float(v.get("thirst", 85.0)) + 18.0)
		take_active_item(id)
		state["meals_eaten"] = int(state.get("meals_eaten", 0)) + 1
		return "Você comeu %s." % hand.to_lower()
	return ""

func drink_stream_water(id: int, filled_gourd: bool = false) -> String:
	var v := ensure_peer(id)
	v.stamina = minf(float(max_stamina()), float(v.stamina) + 28.0)
	v.hp = minf(float(max_hp()), float(v.hp) + 8.0)
	v.hunger = minf(100.0, float(v.hunger) + 6.0)
	v["thirst"] = 100.0
	if filled_gourd:
		return "Você bebeu água fresca e encheu sua cuia no igarapé!"
	return "Você bebeu água fresca do igarapé · vigor e disposição renovados!"

func drink_from_gourd(id: int) -> String:
	if not has_tool(1) or int(state.water) <= 0:
		return ""
	state.water = int(state.water) - 1
	var v := ensure_peer(id)
	v.stamina = minf(float(max_stamina()), float(v.stamina) + 26.0)
	v.hp = minf(float(max_hp()), float(v.hp) + 6.0)
	v.hunger = minf(100.0, float(v.hunger) + 5.0)
	v["thirst"] = minf(100.0, float(v.get("thirst", 85.0)) + 42.0)
	return "Você bebeu água fresca da cuia · vigor renovado! (%d/%d)" % [int(state.water), water_capacity()]

func spend_stamina(id: int, cost: float) -> void:
	var v := ensure_peer(id)
	var mult := 0.70 if str(active_buff(id).get("kind", "")) == "vigor" else 1.0
	if daily_event_id() == "serene_breeze":
		mult *= 0.80
	v.stamina = maxf(0.0, float(v.stamina) - cost * mult)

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

func tick(delta: float, warm_peers: Array = [], allow_faint: bool = true, sprinting_peers: Array = []) -> Array:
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
		var cf_pos := Vector2(9999.0, 9999.0)
		if cf.has("pos") and cf.pos is Array and cf.pos.size() == 2:
			cf_pos = Vector2(float(cf.pos[0]), float(cf.pos[1]))
		var sheltered := (int(state.get("shelter_stage", 0)) >= 2 and cf_pos.distance_to(Vector2(365.0, 395.0)) <= 220.0)
		if raining_now and not sheltered and not bool(cf.get("resin", false)):
			cf.lit = false
			cf.fuel = maxf(0.0, float(cf.fuel) * 0.5)
			continue
		cf.fuel = maxf(0.0, float(cf.fuel) - delta * (0.65 if daily_event_id() == "steady_embers" else 1.0))
		if float(cf.fuel) <= 0.0:
			cf.lit = false
			cf.resin = false

	var pmap: Dictionary = state.get("placed_stations", {})
	for sk: String in pmap:
		var ps: Dictionary = pmap[sk]
		if bool(ps.get("lit", false)):
			ps.fuel = maxf(0.0, float(ps.get("fuel", 0.0)) - delta * 0.45)
			if float(ps.fuel) <= 0.0:
				ps.lit = false

	for p: Dictionary in state.plots:
		if p.stage == 2 and state.time >= rain_at:
			if crop_season_ok(int(p.crop), rain_at):
				p.stage = 3
				p.ready = rain_at + GROW[int(p.crop)]
			else:
				p.stage = 0
		if p.stage == 3 and state.time >= p.ready:
			p.stage = 4

	var buffs: Dictionary = state.get("buffs", {})
	for bk: Variant in buffs.keys():
		if state.time >= float(buffs[bk].get("until", 0.0)):
			buffs.erase(bk)
	state.buffs = buffs

	var metab_dt := minf(delta, 45.0)
	var hunger_rate := 0.12 if life_stage() == 0 else 0.15
	for pid: Variant in state.vitals.keys():
		var v: Dictionary = state.vitals[pid]
		var b_kind := str(active_buff(int(pid)).get("kind", ""))
		var h_mult := 0.60 if b_kind == "fortitude" else 1.0
		var t_mult := 0.65 if b_kind == "agility" else 1.0
		v.hunger = maxf(0.0, float(v.hunger) - metab_dt * hunger_rate * h_mult)
		v["thirst"] = maxf(12.0, float(v.get("thirst", 85.0)) - metab_dt * 0.16 * t_mult)
		var near_fire: bool = warm_peers.has(pid)
		var is_sprinting: bool = sprinting_peers.has(pid) or sprinting_peers.has(int(pid))
		if not is_sprinting:
			var stam_regen := (5.5 if near_fire else 2.2) * (1.40 if near_fire else 1.0) * (0.5 if float(v.wound) > 0.0 else 1.0) * (1.35 if b_kind == "vigor" else 1.0) * (1.25 if is_rested() else 1.0)
			v.stamina = minf(float(max_stamina()), float(v.stamina) + metab_dt * stam_regen)
		if float(v.poison) > 0.0:
			var pd := minf(float(v.poison), metab_dt * 1.2)
			v.poison = maxf(0.0, float(v.poison) - pd)
			v.hp = maxf(1.0, float(v.hp) - pd * 0.85)
		if float(v.wound) > 0.0:
			v.wound = maxf(0.0, float(v.wound) - metab_dt * (0.8 if near_fire else 0.35))
		if b_kind == "fortitude" and float(v.poison) <= 0.0 and float(v.hunger) > 0.0:
			v.hp = minf(float(max_hp()), float(v.hp) + metab_dt * 0.8)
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
				if _c < star_count(sl):
					_add_special_storage(nm)
	if not dumped:
		var hand: String = hands.get(id, "")
		if hand != "":
			state.storage.append(hand)
			if bool(state.special_hands.get(id, false)):
				_add_special_storage(hand)
	state.inventories.erase(id)
	state.selected_slot.erase(id)
	state.get("usable_bar", {}).erase(id)
	state.get("active_usable", {}).erase(id)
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
	var roll := ((int(state.get("fish_xp", 0)) + int(state.time)) % 10) + (2 if daily_event_id() == "fish_school" else 0)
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

func craft_tool_step(id: int) -> Dictionary:
	var st := int(state.get("tool_craft_stage", 0))
	if st >= TOOL_CRAFT_STEPS.size():
		return {"ok": false, "unlocked": false, "msg": "Todas as ferramentas já foram construídas!"}
	var step_cfg: Dictionary = TOOL_CRAFT_STEPS[st]
	var materials: Dictionary = step_cfg.materials
	if not consume_ingredients(id, materials):
		return {"ok": false, "msg": "Separe os materiais para %s · %s" % [step_cfg.name, tool_materials(st)]}
	for tool: int in step_cfg.unlocks:
		unlock_tool(tool)
	state.tool_craft_stage = st + 1
	state.tool_craft_progress = 0
	spend_stamina(id, 4.0)
	evaluate_progression(id)
	return {"ok": true, "unlocked": true, "msg": "Ferramenta construída: %s!" % step_cfg.name}

func tool_materials(stage: int) -> String:
	var parts: Array[String] = []
	var materials: Dictionary = TOOL_CRAFT_STEPS[stage].materials
	for item: String in materials:
		parts.append("%d× %s" % [materials[item], item])
	return ", ".join(parts)

func place_campfire(id: int, pos: Vector2, flip_h: bool = false) -> Dictionary:
	if inventory_total(id, "Lenha") < 2:
		return {"ok": false, "msg": "Você precisa de 2× Lenha para fazer uma fogueira."}
	consume_ingredients(id, {"Lenha": 2})
	spend_stamina(id, 6.0)
	var nid := int(state.get("next_dyn_id", 1))
	state["next_dyn_id"] = nid + 1
	var key := "camp_%d" % nid
	state.campfires[key] = {
		"pos": [pos.x, pos.y],
		"built": true,
		"lit": false,
		"fuel": 150.0,
		"resin": false,
		"flip_h": flip_h
	}
	evaluate_progression(id)
	return {
		"ok": true,
		"key": key,
		"msg": "Fogueira montada! Interaja [E] para acender."
	}

func dismantle_campfire(id: int, fire_key: String) -> String:
	if not state.campfires.has(fire_key) or state.jobs.has(fire_key):
		return ""
	state.campfires.erase(fire_key)
	add_item(id, "Lenha", false, true, 1)
	return "Fogueira recolhida (+1 Lenha)."

func place_station(id: int, station_type: String, pos: Vector2, spot_id: String = "", flip_h: bool = false) -> Dictionary:
	var sdef := station_def(station_type)
	if sdef.is_empty():
		return {"ok": false, "msg": "Equipamento desconhecido."}
	var pmap: Dictionary = state.get("placed_stations", {})
	if spot_id != "" and pmap.has(spot_id):
		return {"ok": false, "msg": "Este ponto de construção já está ocupado."}
	var cost: Dictionary = sdef.get("cost", {})
	if not consume_ingredients(id, cost):
		return {"ok": false, "msg": "Faltam materiais na mochila para construir %s." % str(sdef.name)}
	spend_stamina(id, 8.0)
	var key := spot_id
	if key == "":
		var nid := int(state.get("next_dyn_id", 1))
		state["next_dyn_id"] = nid + 1
		key = "st_%s_%d" % [station_type, nid]
	var thermal := bool(sdef.get("thermal", false))
	pmap[key] = {
		"type": str(sdef.id),
		"pos": [pos.x, pos.y],
		"lit": thermal,
		"fuel": 180.0 if thermal else 0.0,
		"spot": spot_id,
		"flip_h": flip_h
	}
	state.placed_stations = pmap
	discover(str(sdef.name))
	evaluate_progression(id)
	return {"ok": true, "key": key, "msg": "%s instalado no cenário!" % str(sdef.name)}

func recipes_for_station(station_type: String) -> Array:
	var canonical := "forno_lenha" if station_type == "oven" or station_type == "clay_oven" else station_type
	var out: Array = []
	for rec: Dictionary in culinary.get("dish_recipes", []):
		var sts: Array = rec.get("stations", [])
		if canonical in sts or station_type in sts:
			var d := rec.duplicate(true)
			d["kind"] = "dish"
			out.append(d)
	for rec: Dictionary in culinary.get("processing_recipes", []):
		var sts: Array = rec.get("stations", [])
		if canonical in sts or station_type in sts:
			var d := rec.duplicate(true)
			d["kind"] = "process"
			out.append(d)
	return out

func recipe_by_id(recipe_id: String) -> Dictionary:
	for arr_key in ["dish_recipes", "processing_recipes"]:
		for rec: Dictionary in culinary.get(arr_key, []):
			if str(rec.get("id", "")) == recipe_id:
				var d := rec.duplicate(true)
				d["kind"] = "dish" if arr_key == "dish_recipes" else "process"
				return d
	return {}

func start_station_recipe(id: int, station_key: String, recipe_id: String) -> Dictionary:
	ensure_peer(id)
	if state.jobs.has(station_key):
		return {"ok": false, "msg": "Esta estação já está em preparo."}
	var stype := station_type_of(station_key)
	var rec := recipe_by_id(recipe_id)
	if rec.is_empty():
		return {"ok": false, "msg": "Receita não encontrada."}
	var sts: Array = rec.get("stations", [])
	if not state.campfires.has(station_key) and not state.placed_stations.has(station_key):
		return {"ok": false, "msg": "Construa a estação primeiro."}
	if stype not in sts:
		return {"ok": false, "msg": "Esta receita não pode ser preparada nesta estação."}
	for uid: Variant in rec.get("utensils", []):
		if not has_utensil(str(uid)):
			var uname := str(uid)
			for ud: Dictionary in utensil_defs():
				if str(ud.id) == str(uid):
					uname = str(ud.name)
					break
			return {"ok": false, "msg": "Falta o utensílio: %s (produza na Criação [B])." % uname}
	var reqs: Dictionary = rec.get("ingredients", {})
	if not has_ingredients(id, reqs):
		return {"ok": false, "msg": "Faltam ingredientes na mochila para esta receita."}

	var water_needed := int(rec.get("water", 0))
	if int(state.water) < water_needed:
		return {"ok": false, "msg": "Abasteça a cuia para este preparo."}

	# Thermal stations check active fire (campfire must be lit by interacting first)
	var sdef := station_def(stype)
	var is_thermal := (stype == "campfire") or bool(sdef.get("thermal", false))
	if is_thermal:
		if stype == "campfire":
			if not campfire_lit(station_key):
				return {"ok": false, "msg": "Acenda a fogueira primeiro interagindo [E] nela."}
		elif state.get("placed_stations", {}).has(station_key):
			var ps: Dictionary = state.placed_stations[station_key]
			if not bool(ps.get("lit", false)) or float(ps.get("fuel", 0.0)) <= 0.0:
				if inventory_total(id, "Lenha") < int(reqs.get("Lenha", 0)) + 1:
					return {"ok": false, "msg": "%s sem brasa · traga 1× Lenha para acender." % str(sdef.get("name", "Estação"))}
				consume_ingredients(id, {"Lenha": 1})
				ps.lit = true
				ps.fuel = 180.0

	if not consume_ingredients(id, reqs):
		return {"ok": false, "msg": "Não foi possível separar os ingredientes."}
	state.water = int(state.water) - water_needed
	var dur := float(rec.get("time", 4.5)) * cook_speed_mult()
	state.jobs[station_key] = {
		"product": str(rec.out),
		"qty": int(rec.get("qty", 1)),
		"ready": state.time + dur,
		"duration": dur,
		"tended": false,
		"special_in": false,
		"recipe_id": recipe_id,
		"is_dish": str(rec.get("kind", "")) == "dish"
	}
	spend_stamina(id, 4.0)
	return {"ok": true, "msg": "Preparando %s na estação..." % str(rec.out)}

func collect_station_job(id: int, target: String) -> String:
	if not state.jobs.has(target):
		return ""
	var job: Dictionary = state.jobs[target]
	if state.time < float(job.ready):
		if can_tend(target):
			job.tended = true
			job.ready = maxf(state.time + 0.5, float(job.ready) - 1.4)
			return "No ponto! %s ficará especial ★" % str(job.product)
		return ""
	var prod := str(job.product)
	var qty := maxi(1, int(job.get("qty", 1)))
	var is_sp := bool(job.get("tended", false)) or bool(job.get("special_in", false)) or life_stage() == 3
	if not is_sp and cook_level() > 1 and randf() < 0.12 * float(cook_level() - 1):
		is_sp = true
	if is_sp:
		state["special_crafted"] = true
	add_item(id, prod, is_sp, true, qty)
	discover(prod)
	var is_dish := bool(job.get("is_dish", false))
	state["cook_xp"] = int(state.get("cook_xp", 0)) + (2 if is_dish else 1) + (1 if is_rested() else 0)
	if is_dish:
		state["cooked_meals"] = int(state.get("cooked_meals", 0)) + 1
		var cd: Array = state.get("cooked_dishes", [])
		if not cd.has(prod):
			cd.append(prod)
			state.cooked_dishes = cd
	state.jobs.erase(target)
	evaluate_progression(id)
	return ("%d× %s especial pronto! ★" % [qty, prod]) if is_sp else ("%d× %s pronto!" % [qty, prod] if qty > 1 else "%s pronto!" % prod)

func apply_shelter_from_inventory(id: int, mat_name: String) -> String:
	var st := int(state.get("shelter_stage", 0))
	if st >= SHELTER_COSTS.size():
		return "A casa já está totalmente restaurada!"
	if not SHELTER_MAT_GAINS.has(mat_name) or inventory_total(id, mat_name) < 1:
		return "Falta %s na mochila." % mat_name
	consume_ingredients(id, {mat_name: 1})
	spend_stamina(id, 10.0)
	var gain := int(SHELTER_MAT_GAINS[mat_name])
	state.shelter_progress = int(state.get("shelter_progress", 0)) + gain
	var needed: int = SHELTER_COSTS[st]
	if int(state.shelter_progress) >= needed:
		state.shelter_stage = st + 1
		state.shelter_progress = 0
		var prev_age := life_stage()
		_check_growth_milestone()
		evaluate_progression(id)
		var age_note := (" · Você cresceu para %s!" % life_stage_name()) if life_stage() > prev_age else ""
		return "Casa evoluída: %s!%s" % [SHELTER_STAGES[int(state.shelter_stage)], age_note]
	return "Reforma da casa (%s): %d/%d pts." % [SHELTER_STAGES[st + 1], int(state.shelter_progress), needed]

func _handle_campfire(id: int, fire_key: String) -> String:
	var cf: Dictionary = state.campfires[fire_key]
	var hand: String = hands.get(id, "")
	var cf_pos := Vector2(9999.0, 9999.0)
	if cf.has("pos") and cf.pos is Array and cf.pos.size() == 2:
		cf_pos = Vector2(float(cf.pos[0]), float(cf.pos[1]))
	var sheltered := (int(state.get("shelter_stage", 0)) >= 2 and cf_pos.distance_to(Vector2(365.0, 395.0)) <= 220.0)

	# 1. If a cooking job is on this campfire
	if state.jobs.has(fire_key):
		return collect_station_job(id, fire_key)

	# 2. Add breu resin to waterproof and light fire
	if hand == "Resina de breu":
		take_active_item(id)
		cf.lit = true
		cf.resin = true
		state["first_fire_lit"] = true
		state["breu_protected_fire"] = true
		cf.fuel = maxf(150.0, minf(240.0, float(cf.get("fuel", 0.0)) + 110.0))
		evaluate_progression(id)
		return "Resina de breu acesa! Fogueira protegida contra a chuva."

	# 3. Light unlit campfire by interacting
	if not campfire_lit(fire_key):
		if Weather.raining(state.time) and not sheltered and not bool(cf.get("resin", false)):
			if hand == "Lenha":
				return "Chuva forte! Use Resina de breu ou restaure o telhado do abrigo para acender."
			return ""
		if float(cf.get("fuel", 0.0)) > 0.0:
			if hand == "Lenha":
				take_active_item(id)
				cf.fuel = minf(240.0, float(cf.fuel) + 95.0)
			cf.lit = true
			state["first_fire_lit"] = true
			evaluate_progression(id)
			return "Fogueira acesa! Luz, calor e brasa prontos."
		if hand == "Lenha":
			take_active_item(id)
			cf.lit = true
			cf.fuel = 150.0
			state["first_fire_lit"] = true
			evaluate_progression(id)
			return "Fogueira acesa! Luz, calor e brasa prontos."
		return ""

	# 4. Stoke lit campfire with firewood
	if hand == "Lenha":
		take_active_item(id)
		cf.fuel = minf(240.0, float(cf.fuel) + 95.0)
		evaluate_progression(id)
		return "Lenha adicionada à fogueira."

	# 4. Cook campfire quick recipe when lit
	if campfire_lit(fire_key) and recipes["campfire"].has(hand):
		var rec: Array = recipes["campfire"][hand]
		var prep := float(rec[1]) * cook_speed_mult()
		state.jobs[fire_key] = {
			"product": rec[0],
			"qty": 1,
			"ready": state.time + prep,
			"duration": prep,
			"tended": false,
			"special_in": bool(state.special_hands.get(id, false)),
			"is_dish": true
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

	if target == "costa_peixe":
		if not state.has("fish_pen"):
			if not consume_ingredients(id, {"Lenha": 4, "Cipó": 2}): return "Separe 4 lenhas e 2 cipós para cercar o pesqueiro."
			state.fish_pen = []
			return "Pesqueiro construído e vazio."
		var stock: Array = state.fish_pen
		if hand in FISH_SPECIES or hand == "Peixe fresco":
			stock.append([hand, bool(state.special_hands.get(id, false))])
			take_active_item(id)
			return "%s colocado no pesqueiro." % hand
		if not hand.is_empty() or stock.is_empty(): return "Use as mãos livres para retirar um peixe." if not stock.is_empty() else "Pesqueiro vazio."
		var fish: Array = stock.pop_front()
		add_item(id, fish[0], fish[1])
		return "Retirou %s do pesqueiro." % fish[0]
	if target == "boar_tracks":
		if not state.book_found:
			return "Dois sulcos fundos em cada pegada. O barro ainda está úmido."
		if "Javali" in state.book:
			return "As pegadas de javali levam até a terra revolvida junto às palmeiras."
		discover("Javali")
		return "Pegadas de javali! Você registrou os rastros no Livro da Floresta."

	# Forest Book discovery inside abandoned cabin
	if target == "forest_book":
		if not bool(state.get("book_found", false)):
			state.book_found = true
			for entry in ["Mandioca", "Açaí", "Copaíba", "Jararaca"]:
				discover(entry)
			var prev_age := life_stage()
			_check_growth_milestone()
			evaluate_progression(id)
			if life_stage() > prev_age:
				return "Você encontrou o Livro da Floresta e deu o primeiro passo para crescer (%s)!" % life_stage_name()
			return "Você encontrou o Livro da Floresta! Saia para colher frutos, fazer sua fogueira e sobreviver."
		return ""

	# Tool crafting stump (legacy fallback)
	if target == "craft_bench":
		if state.book_found and hand == "Cipó" and consume_ingredients(id, {"Cipó": 1}):
			add_item(id, "Barbante vegetal", false, false, 2)
			return "Torcendo as fibras do cipó, você fez dois barbantes."
		return str(craft_tool_step(id).msg) if state.book_found else "Encontre o livro dentro da casa."

	# Shelter restoration (physical workbench/beam by the cabin)
	if target == "shelter_work":
		var st := int(state.get("shelter_stage", 0))
		if st >= SHELTER_COSTS.size():
			return ""
		if not SHELTER_MAT_GAINS.has(hand):
			return ""
		var gain := int(SHELTER_MAT_GAINS[hand])
		take_active_item(id)
		spend_stamina(id, 10.0)
		state.shelter_progress = int(state.get("shelter_progress", 0)) + gain
		var needed: int = SHELTER_COSTS[st]
		if int(state.shelter_progress) >= needed:
			state.shelter_stage = st + 1
			state.shelter_progress = 0
			var prev_age := life_stage()
			_check_growth_milestone()
			evaluate_progression(id)
			var age_note := (" · Você cresceu para %s!" % life_stage_name()) if life_stage() > prev_age else ""
			return "Abrigo evoluído: %s!%s" % [SHELTER_STAGES[int(state.shelter_stage)], age_note]
		return "Reforma do abrigo: %d/%d materiais aplicados." % [int(state.shelter_progress), needed]

	# Dynamic Campfires
	if state.campfires.has(target):
		return _handle_campfire(id, target)

	# Placed / Heritage Culinary Production Stations (tending & collecting ready items; starting uses station_page!)
	if state.get("placed_stations", {}).has(target):
		if state.jobs.has(target):
			return collect_station_job(id, target)
		if hand == "Lenha":
			var ps: Dictionary = state.placed_stations[target]
			var sdef := station_def(str(ps.get("type", "")))
			if bool(sdef.get("thermal", false)):
				take_active_item(id)
				ps.lit = true
				ps.fuel = minf(240.0, float(ps.get("fuel", 0.0)) + 120.0)
				return "%s aceso com lenha." % str(sdef.name)
		return ""

	# Indigenous Village — Pajé & Villagers
	if target == "healer":
		state["village_visited"] = true
		var v := ensure_peer(id)
		var injured := float(v.poison) > 0.0 or float(v.wound) > 0.0 or float(v.hp) < float(max_hp())
		var urgent := float(v.poison) > 0.0 or float(v.wound) > 0.0 or float(v.hp) < float(max_hp()) * 0.85
		if not urgent:
			var h_ord := _try_complete_daily_order(id, "healer", hand)
			if not h_ord.is_empty():
				return h_ord
		if hand in HERBS or hand == "Ervas de cura":
			discover(hand)
			take_active_item(id)
			state.shaman_heals = int(state.get("shaman_heals", 0)) + 1
			state.lore_xp = int(state.get("lore_xp", 0)) + 3
			state["village_trust"] = int(state.get("village_trust", 0)) + 1
			var had_affliction := injured
			v.poison = 0.0
			v.wound = 0.0
			v.hp = float(max_hp())
			v.stamina = float(max_stamina())
			_check_growth_milestone()
			if had_affliction:
				evaluate_progression(id)
				return "Pajé Raoni · Com %s preparei a cura espiritual e física. Veneno e feridas cessaram!" % hand.to_lower()
			add_item(id, "Antídoto da floresta", false, true)
			discover("Antídoto da floresta")
			evaluate_progression(id)
			return "Pajé Raoni · Recebi sua %s e entreguei um Antídoto da Floresta para suas expedições!" % hand.to_lower()
		evaluate_progression(id)
		if injured:
			v.poison = 0.0
			v.wound = 0.0
			v.hp = maxf(float(v.hp), float(max_hp()) * 0.85)
			v.stamina = maxf(float(v.stamina), float(max_stamina()) * 0.65)
			return "Pajé Raoni · Tratei suas aflições e restaurei suas forças. Quando puder, traga ervas da mata para a aldeia."
		var qh := quest_progress("q_raoni_herbs")
		if not bool(qh.done):
			var has_herb_inv := false
			for hname: String in HERBS + ["Ervas de cura"]:
				if inventory_total(id, hname) > 0:
					has_herb_inv = true
					break
			var herb_hint := " (você já tem erva na mochila — arraste para a Barra Usável [6–9] e entregue!)" if has_herb_inv else ""
			return "Pajé Raoni · %sMissão (Ervas da Cura %d/2): traga copaíba, andiroba, jambu ou pariri para prepararmos antídotos%s." % [_npc_context_prefix(), int(qh.cur), herb_hint]
		return "Pajé Raoni · %sA floresta ensina quem sabe ouvir. Traga copaíba, andiroba, jambu ou pariri para prepararmos curas." % _npc_context_prefix()

	if target == "elder":
		state["village_visited"] = true
		var e_ord := _try_complete_daily_order(id, "elder", hand)
		if not e_ord.is_empty():
			return e_ord
		evaluate_progression(id)
		var d_ord := daily_order()
		if not bool(d_ord.done) and str(d_ord.npc) == "elder":
			var ord_hint_e := " (coloque na Barra Usável [6–9] para entregar)" if inventory_total(id, str(d_ord.item)) > 0 else ""
			return "Anciã Yara · %sEncomenda de hoje: estou preparando uma mesa especial e preciso de %s (%s)%s." % [_npc_context_prefix(), str(d_ord.item), str(d_ord.label), ord_hint_e]
		var qy := quest_progress("q_yara_culinary")
		if not bool(qy.done):
			return "Anciã Yara · %sMissão (Memória do Sabor %d/3): prepare 3 receitas diferentes na fogueira ou estações! Proteja o fogo com breu na Cheia." % [_npc_context_prefix(), int(qy.cur)]
		return "Anciã Yara · %sNa Cheia as chuvas apagam o fogo aberto: escolha onde acender sua fogueira [B], proteja com breu-branco e restaure a casa." % _npc_context_prefix()

	if target == "hunter_npc":
		state["village_visited"] = true
		var c_ord := _try_complete_daily_order(id, "hunter_npc", hand)
		if not c_ord.is_empty():
			return c_ord
		evaluate_progression(id)
		if not has_tool(4):
			return "Caçador Cauã · Você ainda não tem um arco! Reúna lenha, cipó e pedra e use o tronco perto da casa para construir seu Arco Indígena."
		if life_stage() == 0 and int(state.get("hunt_xp", 0)) < 3:
			return "Caçador Cauã · Enquanto criança, não enfrente a onça! Use a luz da fogueira e treine seu arco nas cutias e mutuns da mata."
		var d_ord := daily_order()
		if not bool(d_ord.done) and str(d_ord.npc) == "hunter_npc":
			var ord_hint_h := " (coloque na Barra Usável [6–9] para entregar)" if inventory_total(id, str(d_ord.item)) > 0 else ""
			return "Caçador Cauã · %sEncomenda de hoje: traga %s para a vigília da aldeia (%s)%s." % [_npc_context_prefix(), str(d_ord.item), str(d_ord.label), ord_hint_h]
		var qc := quest_progress("q_caua_hunt")
		if not bool(qc.done):
			return "Caçador Cauã · %sMissão (Trilha do Caçador): seu nível de caça é %d · alcance Nv. 2 em Caça ou Pesca!" % [_npc_context_prefix(), hunt_level()]
		return "Caçador Cauã · %sSeu nível de caça é %d. Equipe o Arco [5] e dispare com firmeza para obter carne de caça." % [_npc_context_prefix(), hunt_level()]

	if target == "craftsman":
		state["village_visited"] = true
		var i_ord := _try_complete_daily_order(id, "craftsman", hand)
		if not i_ord.is_empty():
			return i_ord
		var trades: Dictionary = VILLAGE_TRADES["craftsman"]
		if trades.has(hand):
			var reward: String = trades[hand]
			take_active_item(id)
			var qty_r := 2 if village_trust_level() >= 3 else 1
			add_item(id, reward, false, true, qty_r)
			state["village_trust"] = int(state.get("village_trust", 0)) + 1
			discover(reward)
			evaluate_progression(id)
			return "Artesão Iuri · Bela comida! Troquei seu preparo por %d× %s." % [qty_r, reward.to_lower()]
		evaluate_progression(id)
		var d_ord := daily_order()
		if not bool(d_ord.done) and str(d_ord.npc) == "craftsman":
			var ord_hint_c := " (coloque na Barra Usável [6–9] para entregar)" if inventory_total(id, str(d_ord.item)) > 0 else ""
			return "Artesão Iuri · %sEncomenda de hoje: preciso de %s para as obras da aldeia (%s)%s." % [_npc_context_prefix(), str(d_ord.item), str(d_ord.label), ord_hint_c]
		var qi := quest_progress("q_iuri_craft")
		if not bool(qi.done):
			return "Artesão Iuri · %sMissão (Oficina %d/5): fabrique 3 utensílios na Criação [B] e construa 2 estações! Também troco pratos por materiais." % [_npc_context_prefix(), int(qi.cur)]
		return "Artesão Iuri · Traga peixe moqueado, beiju, tigela de açaí ou castanha torrada para trocarmos por materiais de abrigo e resina."

	# Water stream sources (igarapé e várzea)
	if target == "stream_water" or target == "water_varzea":
		if has_tool(1) and int(state.water) < water_capacity():
			state.water = water_capacity()
			if tool == 1:
				return "Cuia abastecida nas águas limpas do riacho."
			return drink_stream_water(id, true)
		return drink_stream_water(id, false)

	# New Crops, Curral & Coastal Gather Spots
	if GATHER_SPOTS.has(target):
		var gspec: Dictionary = GATHER_SPOTS[target]
		var gcds: Dictionary = state.get("gather_cd", {})
		if state.time < float(gcds.get(target, 0.0)):
			return ""
		var req_u := str(gspec.get("req_utensil", ""))
		if req_u != "" and not has_utensil(req_u):
			return ""
		var bonus_u := str(gspec.get("bonus_utensil", ""))
		var bonus := 1 if (bonus_u != "" and has_utensil(bonus_u)) else 0
		var gained: Array[String] = []
		for drop_pair: Array in gspec.get("drops", []):
			var dname := str(drop_pair[0])
			var dqty := int(drop_pair[1]) + bonus
			add_item(id, dname, false, true, dqty)
			discover(dname)
			gained.append("%d× %s" % [dqty, dname])
		gcds[target] = state.time + float(gspec.get("cd", 22.0))
		state.gather_cd = gcds
		spend_stamina(id, 4.0)
		return "%s: colheu %s." % [str(gspec.get("label", target)), ", ".join(gained)]

	# Lake / Pier: pegar ou beber água com Cuia [2], ou pescar com Vara [4]
	if target == "pier":
		if tool == 1 and has_tool(1):
			if int(state.water) < water_capacity():
				state.water = water_capacity()
				return "Cuia abastecida nas águas limpas do lago."
			return drink_stream_water(id, false)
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
			if is_sp:
				state["special_crafted"] = true
			add_item(id, caught, is_sp, true)
			discover(caught)
			state.jobs.erase("pier")
			state.fish_xp = int(state.get("fish_xp", 0)) + (3 if is_sp else 1) + (1 if is_rested() else 0)
			spend_stamina(id, 6.0)
			evaluate_progression(id)
			return ("Captura amazônica ★: %s!" if is_sp else "Pescou %s no igarapé!") % caught
		if not has_space_for(id, "Piranha"): return ""
		var cheia_fast := 0.80 if Weather.season_index(state.time) == 0 else 1.0
		var ev_fast := 0.75 if daily_event_id() == "fish_school" else 1.0
		var dur := maxf(1.5, (4.0 - 0.55 * float(fish_level() - 1)) * cheia_fast * ev_fast)
		state.jobs["pier"] = {"product": _pick_fish(false), "ready": state.time + dur, "duration": dur, "tended": false}
		return "Linha lançada no igarapé..."

	# Biodiversity groves (Açaí, Castanha, Cupuaçu, Guaraná)
	var grove_root := target.get_slice("/", 0)
	if GROVES.has(grove_root):
		var fruit: String = GROVES[grove_root]
		var sp_fruit := life_stage() == 3
		if not has_space_for(id, fruit, sp_fruit) or state.time < float(state.groves.get(target, 0.0)): return ""
		var is_vazante := Weather.season_index(state.time) == 1
		var pick_qty := 2 if (is_vazante and (Weather.day_index(state.time) + inventory_count(id, fruit)) % 3 == 0) else 1
		if daily_event_id() == "grove_bounty":
			pick_qty += 1
		add_item(id, fruit, sp_fruit, true, pick_qty)
		var g_iv := float(GROVE_INTERVAL[grove_root]) * (0.65 if is_vazante else 1.0)
		state.groves[target] = state.time + g_iv
		discover(fruit)
		spend_stamina(id, 4.0)
		if pick_qty > 1:
			return "%s colhido (%d× · safra farta!)." % [fruit, inventory_count(id, fruit)]
		return "%s colhido na floresta (×%d)." % [fruit, inventory_count(id, fruit)]

	# Firewood, shelter materials, and breu resin
	if WOOD_SPOTS.has(target):
		var mat: String = WOOD_SPOTS[target]
		if not has_space_for(id, mat) or state.time < float(state.woods.get(target, 0.0)): return ""
		add_item(id, mat, false, true)
		if mat == "Material de abrigo":
			add_item(id, "Cipó", false, false, 1)
			discover("Cipó")
		state.woods[target] = state.time + WOOD_INTERVAL
		discover(mat)
		spend_stamina(id, 5.0)
		return "%s recolhido (×%d)." % [mat, inventory_count(id, mat)]

	# Medicinal herbs
	if HERB_SPOTS.has(target):
		var herb: String = HERB_SPOTS[target]
		var sp_herb := life_stage() == 3
		if not has_space_for(id, herb, sp_herb) or state.time < float(state.herbs.get(target, 0.0)): return ""
		var h_qty := 2 if daily_event_id() == "herbs_bounty" else 1
		add_item(id, herb, sp_herb, true, h_qty)
		var h_iv := HERB_INTERVAL * (0.65 if Weather.season_index(state.time) == 0 else 1.0)
		state.herbs[target] = state.time + h_iv
		discover(herb)
		return "%s colhida na mata (×%d)." % [herb, inventory_count(id, herb)]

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
			return collect_station_job(id, target)
		if not recipes[target].has(hand): return ""
		var recipe: Array = recipes[target][hand]
		var prep_time := float(recipe[1]) * (0.8 if int(state.get("shelter_stage", 0)) >= 3 else 1.0) * cook_speed_mult()
		state.jobs[target] = {
			"product": recipe[0],
			"ready": state.time + prep_time,
			"duration": prep_time,
			"tended": false,
			"special_in": bool(state.special_hands.get(id, false)),
			"is_dish": target == "oven"
		}
		take_active_item(id)
		return "Preparo artesanal iniciado."

	match target:
		"table":
			var feast: Dictionary = state.get("table_feast", {})
			var is_cooked := (not culinary_dish_stats(hand).is_empty()) or MEAL_VALUES.has(hand)
			if int(feast.get("servings", 0)) <= 0 and is_cooked:
				var is_sp := bool(state.special_hands.get(id, false))
				take_active_item(id)
				state["table_feast"] = {"item": hand, "servings": 3, "special": is_sp}
				return "Você serviu %s na mesa da casa (3 porções compartilháveis)!" % hand
			if int(feast.get("servings", 0)) > 0:
				var f_item := str(feast.get("item", ""))
				var f_sp := bool(feast.get("special", false))
				var left := int(feast.get("servings", 1)) - 1
				if left <= 0:
					state["table_feast"] = {}
				else:
					feast["servings"] = left
					state["table_feast"] = feast
				var granted := _apply_meal_nutrition(id, f_item, f_sp, 1.25)
				state["meals_eaten"] = int(state.get("meals_eaten", 0)) + 1
				evaluate_progression(id)
				var b_note := (" · %s (+25%% duração)" % str(granted.name)) if not granted.is_empty() else ""
				return "Refeição na mesa: %s%s · %s" % [f_item, b_note, ("%d porções restantes" % left) if left > 0 else "última porção!"]
			return ""
		"bed":
			var prev_age := life_stage()
			var day := Weather.day_index(state.time)
			var next_morning := Weather.time_at(day, Weather.DAY_START_MINUTE)
			if next_morning <= state.time:
				next_morning = Weather.time_at(day + 1, Weather.DAY_START_MINUTE)
			if next_morning > state.time:
				tick(next_morning - state.time, [], false)
			var v := ensure_peer(id)
			var shelter := int(state.get("shelter_stage", 0))
			var rest_ratio := 0.75 if (shelter < 2 and Weather.raining(state.time)) else 1.0
			v.hp = maxf(float(v.hp), float(max_hp()) * rest_ratio)
			v.stamina = float(max_stamina()) * rest_ratio
			v.wound = maxf(0.0, float(v.wound) - 20.0)
			var rested_note := ""
			if shelter >= 1:
				state["rested_until"] = state.time + (90.0 + 30.0 * float(shelter))
				rested_note = " · Descansado (+25% vigor e +XP)!"
			_check_growth_milestone()
			if life_stage() > prev_age:
				return "Novo amanhecer na Amazônia · Você amadureceu para a fase %s!%s" % [life_stage_name(), rested_note]
			return "Bom dia! Você descansou na rede até o amanhecer." + rested_note
	return ""

func required_tool(target: String) -> int:
	if target == "pier": return 3
	if not target.begins_with("plot"): return -1
	var index := target.trim_prefix("plot").to_int()
	if index < 0 or index >= state.plots.size(): return -1
	var stage: int = state.plots[index].stage
	return [2, 2, 1, -1, 0][stage]

func unavailable_reason(id: int, target: String, _tool: int) -> String:
	var hand: String = hands.get(id, "")
	if target == "craft_bench":
		if not state.book_found: return "Encontre o livro dentro da casa."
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
		if st >= SHELTER_COSTS.size(): return "Casa totalmente restaurada (%s)" % SHELTER_STAGES[st]
		return ""
	if state.campfires.has(target):
		if state.jobs.has(target):
			var j: Dictionary = state.jobs[target]
			if state.time < float(j.ready) and not can_tend(target):
				return "Assando %s · %d s" % [str(j.product).to_lower(), ceili(float(j.ready) - state.time)]
			return ""
		if not campfire_lit(target):
			var cf: Dictionary = state.campfires[target]
			var cf_pos := Vector2(9999.0, 9999.0)
			if cf.has("pos") and cf.pos is Array and cf.pos.size() == 2:
				cf_pos = Vector2(float(cf.pos[0]), float(cf.pos[1]))
			var sheltered := (int(state.get("shelter_stage", 0)) >= 2 and cf_pos.distance_to(Vector2(365.0, 395.0)) <= 220.0)
			if Weather.raining(state.time) and not sheltered and not bool(cf.get("resin", false)) and hand != "Resina de breu":
				return "Chuva forte · selecione Resina de breu na barra usável para acender"
			if float(cf.get("fuel", 0.0)) <= 0.0 and hand not in ["Lenha", "Resina de breu"]:
				return "Fogueira sem lenha · selecione Lenha na barra usável para acender"
		return ""
	if state.get("placed_stations", {}).has(target):
		if state.jobs.has(target):
			var pj: Dictionary = state.jobs[target]
			if state.time < float(pj.ready) and not can_tend(target):
				return "Preparando %s · %d s" % [str(pj.product).to_lower(), ceili(float(pj.ready) - state.time)]
		return ""
	if GATHER_SPOTS.has(target):
		var gspec: Dictionary = GATHER_SPOTS[target]
		var rem_g: float = float(state.get("gather_cd", {}).get(target, 0.0)) - state.time
		if rem_g > 0.0:
			return "%s recompondo · %d s" % [str(gspec.get("label", target)), ceili(rem_g)]
		var req_u := str(gspec.get("req_utensil", ""))
		if req_u != "" and not has_utensil(req_u):
			return str(gspec.get("req_msg", "Produza a ferramenta na Criação [B]"))
		return ""
	var grove_root := target.get_slice("/", 0)
	if GROVES.has(grove_root):
		var rem: float = float(state.groves.get(target, 0.0)) - state.time
		if rem > 0.0: return "%s maturando · %d s" % [GROVES[grove_root], ceili(rem)]
	if WOOD_SPOTS.has(target):
		var rem_w: float = float(state.woods.get(target, 0.0)) - state.time
		if rem_w > 0.0: return "Recurso recompondo na mata · %d s" % ceili(rem_w)
	if HERB_SPOTS.has(target):
		var rem_h: float = float(state.herbs.get(target, 0.0)) - state.time
		if rem_h > 0.0: return "Erva brotando na mata · %d s" % ceili(rem_h)
	if target == "pier":
		if _tool == 1 and has_tool(1):
			return ""
		if not has_tool(3): return "Construa primeiro a Vara de pesca no tronco junto à casa"
		if state.jobs.has("pier"):
			var pjob: Dictionary = state.jobs["pier"]
			if state.time < float(pjob.ready) and not can_tend("pier"): return "Aguardando peixe no igarapé..."
			return ""
	if target == "table":
		var feast: Dictionary = state.get("table_feast", {})
		if int(feast.get("servings", 0)) > 0:
			return ""
		if hand.is_empty(): return "Selecione um prato cozido na barra usável para servir na mesa (3 porções)"
		if not MEAL_VALUES.has(hand) and culinary_dish_stats(hand).is_empty():
			return "Coloque um prato preparado na barra usável para servir na mesa"
	if target.begins_with("plot"):
		var idx := target.trim_prefix("plot").to_int()
		if not has_tool(2): return "Prepare as Mudas nativas na Criação [B] para cultivar na clareira"
		if not plot_unlocked(idx): return "Restaure o Abrigo (Nv. 1) para ampliar o plantio"
		var p: Dictionary = state.plots[idx]
		if hand == "Adubo" and (p.stage == 2 or p.stage == 3): return ""
		if p.stage == 2 and not has_tool(1): return "Construa a Cuia de coco para regar (ou aguarde chuva)"
		if p.stage == 2 and int(state.water) <= 0: return "Encha a cuia d'água no igarapé"
		if p.stage == 3: return "Crescendo (%s) · estágio %d/3" % [CROPS[int(p.crop)], plot_growth_stage(p)]
	return ""

func hint_is_passive(id: int, target: String, tool: int = 0) -> bool:
	if unavailable_reason(id, target, tool) != "": return true
	if recipes.has(target) and target != "campfire" and station_built(target):
		if state.jobs.has(target):
			if can_tend(target): return false
			return state.time < float(state.jobs[target].ready)
	return false

func prompt(id: int, target: String, tool: int = 0, seed_type: int = -1) -> String:
	if target == "craft_bench":
		if hands.get(id, "") == "Cipó": return "Torcer fibras de cipó em barbante"
		var stage := int(state.tool_craft_stage)
		if stage >= TOOL_CRAFT_STEPS.size(): return "Ferramentas concluídas"
		return "Fabricar %s · %s (para fazer barbante, equipe cipó)" % [TOOL_CRAFT_STEPS[stage].name, tool_materials(stage)]
	if target == "costa_peixe":
		if not state.has("fish_pen"): return "Construir pesqueiro · 4 lenhas e 2 cipós"
		return "Colocar peixe equipado · mãos livres para retirar (%d)" % state.fish_pen.size()
	if target.begins_with("spot_") and not state.get("placed_stations", {}).has(target):
		return "Marco de construção · [E] Construir equipamento integrado aqui"
	var reason := unavailable_reason(id, target, tool)
	if reason != "": return reason
	var hand: String = hands.get(id, "")
	if target == "boar_tracks":
		return "Reexaminar rastros de javali" if "Javali" in state.book else "Examinar pegadas no barro"
	if target == "forest_book":
		return "Examinar o Livro da Floresta encontrado na casa" if not bool(state.get("book_found", false)) else "Abrir Livro da Floresta"
	if target == "shelter_work":
		var st := int(state.get("shelter_stage", 0))
		if st >= SHELTER_COSTS.size(): return "Abrigo restaurado"
		if SHELTER_MAT_GAINS.has(hand):
			return "Aplicar %s na reforma → %s (%d/%d)" % [hand.to_lower(), SHELTER_STAGES[st + 1], int(state.get("shelter_progress", 0)), SHELTER_COSTS[st]]
		return "Painel de Reforma da Casa (%s · %d/%d)" % [SHELTER_STAGES[st + 1], int(state.get("shelter_progress", 0)), SHELTER_COSTS[st]]
	if state.campfires.has(target):
		if state.jobs.has(target):
			var j: Dictionary = state.jobs[target]
			if can_tend(target): return "Virar %s na brasa! ★" % str(j.product).to_lower()
			return "Retirar %s da fogueira" % str(j.product).to_lower()
		if not campfire_lit(target):
			if hand == "Resina de breu": return "Acender fogueira com resina de breu"
			return "Acender fogueira"
		if hand == "Resina de breu": return "Aplicar resina de breu (proteger fogo da chuva)"
		if hand == "Lenha": return "Alimentar fogueira com lenha"
		return "Abrir Painel da Fogueira · receitas & assados"
	if state.get("placed_stations", {}).has(target):
		var ps: Dictionary = state.placed_stations[target]
		var sdef := station_def(str(ps.get("type", "")))
		if state.jobs.has(target):
			var pj: Dictionary = state.jobs[target]
			if can_tend(target): return "Ajustar preparo: %s! ★" % str(pj.product).to_lower()
			return "Recolher %s pronto" % str(pj.product)
		if hand == "Lenha" and bool(sdef.get("thermal", false)):
			return "Abastecer %s com lenha" % str(sdef.get("name", "estação")).to_lower()
		return "Usar %s · abrir painel de receitas" % str(sdef.get("name", target))
	var d_ord := daily_order()
	if target in ["healer", "elder", "hunter_npc", "craftsman"] and not bool(d_ord.done) and str(d_ord.npc) == target and hand == str(d_ord.item):
		if target != "healer" or (not is_poisoned(id) and not is_wounded(id) and float(ensure_peer(id).hp) >= float(max_hp()) * 0.85):
			return "Entregar Encomenda do Dia: %s (%s)" % [hand, str(d_ord.label)]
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
	if target == "stream_water" or target == "water_varzea":
		if tool == 1 and has_tool(1) and int(state.water) < water_capacity():
			return "Encher cuia no riacho · %d/%d" % [int(state.water), water_capacity()]
		if has_tool(1) and int(state.water) < water_capacity():
			return "Beber água e encher cuia no riacho"
		return "Beber água fresca do riacho"
	if GATHER_SPOTS.has(target):
		return "Colher / Coletar: %s" % str(GATHER_SPOTS[target].get("label", target))
	if target == "pier":
		if tool == 1 and has_tool(1):
			if int(state.water) < water_capacity():
				return "Encher cuia no lago · %d/%d" % [int(state.water), water_capacity()]
			return "Beber água fresca do lago"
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
	if target.begins_with("plot"):
		var idx := target.trim_prefix("plot").to_int()
		var p: Dictionary = state.plots[idx]
		if hand == "Adubo" and (p.stage == 2 or p.stage == 3): return "Aplicar adubo orgânico"
		var chosen_crop: String = CROPS[seed_type] if (int(p.stage) <= 1 and seed_type >= 0 and seed_type < CROPS.size()) else CROPS[int(p.crop)]
		return ["Plantar muda (%s)" % chosen_crop, "Plantar muda (%s)" % chosen_crop, "Regar muda", "Crescendo", "Colher " + chosen_crop.to_lower()][int(p.stage)]
	match target:
		"table":
			var feast: Dictionary = state.get("table_feast", {})
			if int(feast.get("servings", 0)) > 0:
				return "Comer %s na mesa (%d/3 porções · +25%% efeito)" % [str(feast.get("item", "")), int(feast.get("servings", 0))]
			if (not culinary_dish_stats(hand).is_empty()) or MEAL_VALUES.has(hand):
				return "Servir %s na mesa (3 porções)" % hand
			return ""
		"bed": return "Deitar na rede e descansar até o amanhecer"
	return ""
