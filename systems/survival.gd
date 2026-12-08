extends RefCounted

const Weather = preload("res://systems/weather.gd")

const LIFE_STAGES := ["Criança", "Jovem", "Adulto", "Ancião"]
const LIFE_SCALES := [70.0, 82.0, 92.0, 88.0]
const LIFE_MAX_HP := [80, 95, 115, 120]
const LIFE_MAX_STAMINA := [80, 100, 120, 100]

const INV_SLOTS := 12
const USABLE_SLOTS := 4
const MAX_STACK := 999999
# O ID 2 fica reservado para saves que já guardavam Mudas nativas.
const TOOL_NAMES := {0: "Mãos livres", 1: "Cuia amazônica", 3: "Vara de pesca", 4: "Arco indígena"}
const TOOL_ICONS := {0: "hud_leaf", 1: "water_gourd", 3: "fishing_rod", 4: "hunting_bow"}
const ACTION_DURATION := {
	"build": 0.75, "pour": 0.60,
	"harvest": 0.65, "fish": 0.85, "cook": 0.65, "pick": 0.52, "hunt": 0.55
}

# Ferramentas construídas progressivamente no Tronco de criação / Oficina [B]
const TOOL_CRAFT_STEPS := [
	{"name": "Cuia amazônica", "unlocks": [1], "materials": {"Lenha": 1, "Argila": 1}},
	{"name": "Vara de pesca", "unlocks": [3], "materials": {"Lenha": 1, "Barbante vegetal": 1, "Pedra": 1}},
	{"name": "Arco indígena", "unlocks": [4], "materials": {"Lenha": 2, "Cipó": 1, "Pedra": 1}}
]

const BUILD_COSTS := {}

const FISHING_REACH := 60.0
const FISH_SPECIES := ["Piranha", "Tucunaré", "Tambaqui", "Pirarucu", "Pacu", "Jaraqui", "Poraquê"]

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
	"Carne moqueada": [48, 26, 16],
	"Pirarucu na brasa": [62, 34, 24],
	"Macaxeira assada": [36, 18, 8],
	"Mandioca assada": [36, 18, 8],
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
	"Chá antiveneno": {"cure_poison": true, "cure_illness": true, "heal": 14, "stamina": 15},
	"Infusão de andiroba": {"cure_poison": true, "cure_illness": false, "heal": 16, "stamina": 14},
	"Bálsamo de copaíba": {"cure_wound": true, "heal": 28, "stamina": 10},
	"Infusão calmante": {"cure_wound": false, "cure_illness": true, "heal": 16, "stamina": 38},
	"Antídoto da floresta": {"cure_poison": true, "cure_wound": true, "cure_illness": true, "heal": 45, "stamina": 30}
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
	"Material de abrigo": 3,
	"Barbante vegetal": 2,
	"Pedra": 3,
	"Palha de milho": 2,
	"Resina de breu": 3
}

const INGREDIENT_ALIASES := {
	"Peixe fresco": ["Peixe fresco", "Piranha", "Tucunaré", "Tambaqui", "Pirarucu", "Pacu", "Jaraqui", "Poraquê"],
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
	"crop_temperos_2": {"drops": [["Açafrão-da-terra", 2], ["Alho", 1], ["Cebola", 1]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Açafrão-da-terra e raízes"},
	"crop_especiarias": {"drops": [["Canela", 2], ["Cravo", 2]], "bonus_utensil": "", "cd": 22.0, "label": "Cravo-do-maranhão e casca-preciosa"},
	"crop_mandioca": {"drops": [["Mandioca", 2]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Mandioca da várzea"},
	"varzea_horta": {"drops": [["Couve", 2], ["Tomate", 2]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Horta da várzea"},
	"mandioca_clareira": {"drops": [["Mandioca", 2]], "cd": 22.0, "label": "Mandioca da clareira"},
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
	"curral_vaca": {"drops": [["Leite", 2]], "req_utensil": "milk_bucket", "req_msg": "Produza o Balde de Ordenha na Oficina [B] para ordenhar a vaca.", "cd": 20.0, "label": "Vaca do curral"},
	"curral_galinheiro": {"drops": [["Ovos", 2], ["Carne de galinha", 1]], "bonus_utensil": "", "cd": 20.0, "label": "Galinheiro do curral"},
	"curral_boi": {"drops": [["Carne bovina", 2], ["Costela bovina", 2], ["Coalho animal", 1]], "req_utensil": "utensil_knife", "req_msg": "Produza Faca, Facão e Cutelo na Oficina [B] para preparar cortes bovinos.", "cd": 26.0, "label": "Boi do curral"},
	"costa_coco_1": {"drops": [["Coco", 2]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Coqueiro da foz"},
	"costa_coco_2": {"drops": [["Coco", 2]], "bonus_utensil": "utensil_knife", "cd": 22.0, "label": "Coqueiro da foz"},
	"costa_dende_1": {"drops": [["Dendê", 2]], "bonus_utensil": "utensil_knife", "cd": 24.0, "label": "Dendezeiro"},
	"costa_dende_2": {"drops": [["Dendê", 2]], "bonus_utensil": "utensil_knife", "cd": 24.0, "label": "Dendezeiro"},
	"costa_sal": {"drops": [["Sal", 3], ["Pedra", 1]], "bonus_utensil": "utensil_mattock", "cd": 22.0, "label": "Salina costeira da foz"},
	"costa_camarao": {"drops": [["Camarão fresco", 2]], "req_utensil": "fishing_net", "req_msg": "Produza a Rede de Pesca na Oficina [B] para recolher camarão do matapi.", "cd": 20.0, "label": "Matapi de camarão"},
	"costa_peixe": {"label": "Viveiro de peixes da foz"}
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
	"elder": "Anciã Jaci",
	"hunter_npc": "Caçador Arari",
	"craftsman": "Artesão Rudá"
}

const COMPENDIUM := {
	"Açaí": ["Fruto de palmeira de várzea", "Rico em energia; misture com farinha d'água no pilão para fazer Tigela de açaí."],
	"Cupuaçu": ["Fruto aromático de terra firme", "Sua polpa cremosa rende doces e cremes nutritivos na panela de barro."],
	"Castanha-do-pará": ["Semente da grande castanheira", "Pode ser comida crua ou torrada na fogueira/chapa."],
	"Guaraná": ["Fruto energético amazônico", "Rale as sementes e ferva para preparar o Elixir de guaraná."],
	"Banana-da-terra": ["Fruto das bananeiras da mata", "Nutritiva crua com [R] ou assada diretamente na brasa da fogueira."],
	"Banana assada": ["Banana-da-terra assada na brasa", "Refeição simples de sobrevivência que aquece e recupera vigor."],
	"Mel": ["Mel de abelhas nativas sem ferrão", "Doce nutritivo da mata; arraste para a barra de atalhos e consuma com [R] para recuperar vigor."],
	"Argila": ["Barro úmido das margens", "Colhido perto dos igarapés; essencial para moldar o Forno de barro na Oficina [B]."],
	"Pedra": ["Rocha firme da clareira e do igarapé", "Essencial para construir fornos, fogões, moinhos e ferramentas de pedra."],
	"Cipó": ["Fibra resistente de árvores amazônicas", "Usado para amarrar ferramentas, baldes, tipitis e esteiras."],
	"Mandioca": ["Raiz base da culinária indígena (brava e macaxeira)", "A macaxeira assa direto na brasa; a mandioca-brava é ralada e prensada no tipiti para retirar o ácido e render tucupi, goma e farinha d'água."],
	"Jambu": ["Erva amazônica que adormece a boca", "Ingrediente essencial do Tacacá e de infusões calmantes."],
	"Pimenta-de-cheiro": ["Pimenta aromática de roçado", "Colhida nos roçados da mata, tempera o tambaqui para a caldeirada."],
	"Cará": ["Tubérculo rústico da mata", "Resistente na Cheia e na Vazante; sustenta bem em caminhadas longas."],
	"Copaíba": ["Óleo-resina cicatrizante", "Ferva na fogueira ou leve ao Pajé para curar ferimentos e cortes."],
	"Andiroba": ["Semente medicinal protetora", "Combate inflamações e compõe preparados do Pajé contra picadas e febres."],
	"Capim-santo": ["Erva calmante da clareira", "Sua infusão restaura o fôlego e alivia a Febre da Mata."],
	"Pariri": ["Folha medicinal avermelhada", "Valorizada pelo Pajé Raoni para revigorar o sangue após picadas."],
	"Tigela de açaí": ["Açaí batido com farinha d'água", "Alimento ribeirinho clássico; fornece energia sustentada para caminhar e remar."],
	"Tacacá": ["Caldo quente de tucupi com goma e jambu", "Servido na cuia com camarão seco; aquece e revitaliza todo o corpo."],
	"Caldeirada de tambaqui": ["Peixe amazônico cozido com cheiro-verde", "Prato farto dos rios amazônicos; repõe saúde, nutrição e hidratação."],
	"Creme de cupuaçu": ["Polpa apurada de cupuaçu", "Sobremesa aromática da floresta rica em vigor."],
	"Elixir de guaraná": ["Infusão energética de sementes raladas", "Bebida revigorante que devolve vigor rapidamente."],
	"Peixe moqueado": ["Peixe assado lentamente no moquém", "Técnica tradicional indígena de assar sobre brasas e fumaça."],
	"Pirarucu na brasa": ["Posta nobre do gigante dos rios", "Rende refeição altamente nutritiva na fogueira ou forno de barro."],
	"Caça moqueada": ["Carne de caça selada no moquém", "Seca ao calor da brasa para sustentar expedições longas."],
	"Carne moqueada": ["Carne preparada lentamente na brasa", "Preparo tradicional de defumação leve sem desperdício."],
	"Macaxeira assada": ["Macaxeira assada diretamente na brasa", "Raiz mansa tostada na fogueira; alimento básico dos roçados."],
	"Mandioca assada": ["Mandioca-mansa assada no forno ou brasa", "Raiz assada macia por dentro e dourada por fora."],
	"Castanha torrada": ["Amêndoa da castanheira tostada na chapa", "Lanche leve e calórico que não estraga nas trilhas."],
	"Farinha d'água": ["Farinha pubada e torrada em forno largo", "Acompanha peixes, caças, açaí e tacacá em toda a Amazônia."],
	"Beiju de folha": ["Disco fino de goma na folha de bananeira", "Massa leve assada no forno de farinha ou chapa quente."],
	"Tucupi fervido": ["Caldo amarelo extraído da mandioca-brava", "Depois de longa fervura que elimina toxinas, torna-se base ácida e aromática."],
	"Queijo": ["Queijo artesanal prensado na forma", "Beneficiamento de leite coalhado na pastagem da várzea."],
	"Queijo coalho": ["Queijo firme próprio para dourar na chapa", "Acompanha tapioca e baião de dois sem derreter."],
	"Pamonha": ["Massa de milho verde cozida na própria palha", "Doce tradicional enrolado em trouxinhas amarradas com barbante."],
	"Curau de milho": ["Creme doce de milho verde ralado", "Cozido lentamente com especiarias aromáticas."],
	"Canjica": ["Milho branco cozido no leite com coco", "Alimento doce reconfortante após jornadas na mata."],
	"Bolo de fubá": ["Bolo assado no forno de barro", "Feito com fubá moído na pedra e ovos do terreiro."],
	"Pão de queijo": ["Bolinho assado de polvilho e queijo", "Polvilho extraído da mandioca e assado no forno de barro."],
	"Feijão tropeiro": ["Feijão refogado com farinha e ovos", "Refeição encorpada para longos deslocamentos."],
	"Feijoada": ["Cozido completo de feijão-preto", "Preparo lento rico em proteínas para trabalhos pesados."],
	"Arroz carreteiro": ["Arroz cozido com carne-seca curada", "Prato farto pensado para viagens extensas."],
	"Galinhada": ["Arroz dourado no açafrão-da-terra", "Cozido na panela de barro com ervas e temperos."],
	"Baião de dois": ["Arroz e feijão-verde cozidos juntos", "Combinado ao queijo coalho e temperos pilados."],
	"Vaca atolada": ["Costela cozida lentamente com mandioca", "Caldo encorpado pela raiz macia na panela de barro."],
	"Tutu de feijão": ["Feijão batido e engrossado com farinha", "Textura cremosa finalizada com temperos refogados."],
	"Moqueca de peixe": ["Peixe fresco cozido em leite de coco e dendê", "Prato perfumado da região costeira com tomate e coentro."],
	"Acarajé": ["Bolinho de feijão-fradinho frito no dendê", "Recheado com camarão seco na tradição afro-brasileira."],
	"Tapioca": ["Goma hidratada e peneirada na chapa", "Recheada com coco ralado e queijo coalho."],
	"Cuscuz nordestino": ["Flocão de milho cozido no vapor", "Servido quente com manteiga batida."],
	"Escondidinho de carne-seca": ["Purê de mandioca assado com carne-seca", "Montado em camadas e gratinado no forno de barro."],
	"Doce de abóbora": ["Abóbora apurada no tacho de cobre", "Cozida com açúcar mascavo, coco e cravo."],
	"Cocada": ["Doce de coco ralado apurado na calda", "Modelado em tabletes energéticos."],
	"Pé de moleque": ["Amendoim torrado envolto em rapadura", "Doce crocante rico em energia imediata."],
	"Bálsamo de copaíba": ["Óleo medicinal aquecido de copaíba", "Alivia ferimentos e ajuda a cicatrizar cortes feitos por garras na mata."],
	"Infusão calmante": ["Chá morno de folhas de capim-santo", "Combate a Febre da Mata e restaura o fôlego."],
	"Antídoto da floresta": ["Decocção concentrada preparada com saberes do Pajé", "Contém envenenamento severo, feridas e Febre da Mata em situações urgentes."],
	"Chá antiveneno": ["Infusão medicinal de capim-santo e jambu", "Auxilia a conter febres e efeitos de picadas leves; casos graves exigem Antídoto ou o Pajé."],
	"Infusão de andiroba": ["Preparado tradicional da semente de andiroba", "Alivia picadas leves e inflamações; picadas graves de serpentes exigem o Pajé."],
	"Piranha": ["Peixe ágil de cardume nos igarapés", "Fisgada rápida na margem; pode ser assada na brasa como Peixe moqueado."],
	"Tucunaré": ["Peixe esportivo de águas calmas", "Saboroso na brasa ou em moquecas amazônicas."],
	"Tambaqui": ["Peixe nobre dos igarapés", "Excelente moqueado na folha de bananeira ou em caldeirada."],
	"Pirarucu": ["Gigante das águas amazônicas", "Exige boa habilidade de pesca; rende porções muito nutritivas."],
	"Pacu": ["Peixe arredondado das várzeas alagadas", "Alimenta-se de frutos na Cheia; ótimo assado na fogueira."],
	"Jaraqui": ["Peixe prateado de cauda listrada", "Muito apreciado na culinária ribeirinha; rende Peixe moqueado."],
	"Poraquê": ["Peixe-elétrico de águas rasas e paradas", "Evite nadar sobre ele para não levar choque; pode ser pescado com vara ou rede."],
	"Javali": ["Espécie introduzida", "Na várzea, anda em bandos e revolve a terra junto às palmeiras. Procure pegadas no barro perto da pastagem."],
	"Paca": ["Roedor noturno de pelagem pintada", "Vive perto de igarapés e matas úmidas; carne muito apreciada após o abate com arco."],
	"Cutia": ["Roedor ágil da terra firme", "Espalha castanhas pela mata; presa arisca para quem já construiu o arco."],
	"Tatu": ["Mamífero encouraçado de tocas secas", "Caminha entre folhas da terra firme e terrenos arenosos da foz."],
	"Capivara": ["Maior roedor das margens amazônicas", "Frequenta a várzea e áreas alagáveis perto do igarapé."],
	"Caititu": ["Porco-do-mato de colar claro", "Desloca-se pelo sub-bosque da terra firme; arisco à aproximação."],
	"Queixada": ["Porco-do-mato de queixo branco", "Habita a floresta densa ao norte; exige cautela do caçador."],
	"Anta": ["Maior mamífero terrestre da Amazônia", "Circula entre a várzea e os cursos d'água."],
	"Veado": ["Veado-mateiro das bordas de pastagem", "Ágil e arisco; foge rapidamente ao avistar o sobrevivente."],
	"Macaco-prego": ["Primata arborícola curioso", "Salta pelas copas das grandes árvores da terra firme."],
	"Macaco-aranha": ["Primata ágil de braços longos", "Habita o dossel alto da floresta densa ao norte."],
	"Bugio": ["Macaco de pelagem ruiva e canto grave", "Seu rugido ecoa ao amanhecer e no crepúsculo sobre as copas."],
	"Preguiça": ["Mamífero lento das copas altas", "Passa o dia imóvel entre galhos de samaúmas e embaúbas."],
	"Arara": ["Ave colorida em voo sobre a mata", "Cruza os céus da clareira à foz durante o dia claro."],
	"Tucano": ["Ave de bico vibrante nas copas", "Procura frutos maduros nas árvores da mata e da várzea."],
	"Papagaio": ["Ave verde barulhenta das copas", "Pousa em palmeiras e bordas de várzea em dias ensolarados."],
	"Harpia": ["Maior águia das Américas", "Plana alto sobre a floresta densa ao norte observando o dossel."],
	"Mutum": ["Ave de grande porte da floresta", "Caminha pelo sub-bosque; foge rápido ao menor barulho."],
	"Jacamim": ["Ave terrestre de canto grave na mata", "Caminha pelo chão da terra firme em busca de sementes e insetos."],
	"Boto-cor-de-rosa": ["Cetáceo lendário dos rios amazônicos", "Aflora suavemente nas águas doces do igarapé e da foz."],
	"Ariranha": ["Lontra gigante dos rios amazônicos", "Patrulha as margens do igarapé e da várzea em busca de peixes."],
	"Peixe-boi": ["Mamífero aquático dócil da foz", "Desliza calmamente nas águas largas e salobras da região costeira."],
	"Tracajá": ["Quelônio amazônico de manchas amarelas", "Aquece-se nas margens e mergulha na água ao sentir passos."],
	"Jararaca": ["Serpente peçonhenta camuflada", "Evite pisar perto! Seu bote injeta veneno que exige chá ou o Pajé."],
	"Surucucu": ["Maior víbora peçonhenta das Américas", "Oculta-se na floresta densa ao norte; seu bote injeta veneno severo."],
	"Cobra-coral": ["Serpente de anéis vermelhos, pretos e brancos", "Discreta sob a serrapilheira; mantenha distância para não ser picado."],
	"Escorpião": ["Aracnídeo peçonhento de pedras e areia", "Mais ativo à noite e em rochas costeiras; sua picada envenena."],
	"Lacraia": ["Artrópode peçonhento de troncos úmidos", "Rápida na estação da Cheia; afaste-se ou mantenha fogueiras acesas."],
	"Aranha-armadeira": ["Aranha agressiva da mata e bananeiras", "Ergue as patas dianteiras antes do bote; causa envenenamento."],
	"Abelhas": ["Abelhas nativas sem ferrão da mata", "Polinizam árvores frutíferas em torno de suas colmeias durante o dia."],
	"Mosquitos": ["Nuvens de insetos das áreas alagadas", "Proliferam no crepúsculo e na Cheia; podem transmitir Febre da Mata longe da fumaça."],
	"Formigas": ["Formigas cortadeiras do sub-bosque", "Carregam pedaços de folhas em trilhas organizadas pelo chão da floresta."],
	"Borboletas": ["Borboletas azuis das clareiras iluminadas", "Sobrevoam flores e clareiras ensolaradas; recolhem-se na chuva e à noite."],
	"Besouros": ["Besouros robustos da madeira caída", "Encontram-se junto a troncos musgosos e raízes úmidas."],
	"Cupins": ["Insetos construtores de cupinzeiros", "Erguem montes de terra firme nas bordas da pastagem e várzea."],
	"Sapos": ["Anfíbios robustos do barreiro e margens", "Mais ativos à noite e sob chuva da Cheia."],
	"Rãs": ["Anfíbios ágeis de áreas alagadas", "Saltam entre vitórias-régias e arrozais úmidos."],
	"Pererecas": ["Anfíbios arborícolas de ventosas nos dedos", "Coaxam nos arbustos ribeirinhos quando cai a noite."],
	"Onça-pintada": ["Predador de topo da floresta", "Foge do clarão das fogueiras. Crianças devem correr para o abrigo!"],
	"Onça-parda": ["Felino ágil da mata fechada ao norte", "Patrulha territórios densos longe da clareira; evite sem preparo."],
	"Jaguatirica": ["Felino manchado de hábitos noturnos", "Caça pelas bordas de várzea especialmente após o anoitecer."],
	"Jacaré-açu": ["Grande réptil predador dos igarapés e da foz", "Guarda margens alagadas; mantenha distância de suas mandíbulas."],
	"Sucuri": ["Serpente constritora gigante da várzea", "Fica à espreita nas áreas alagáveis próximas ao igarapé."]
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
		"desc": "+14% velocidade · -35% queda de hidratação",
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
		"desc": "Abra a Oficina [B], posicione uma fogueira (2× Lenha) e pressione [E] para acendê-la.",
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
		"desc": "Siga a trilha principal ao sul da clareira até a borda do mapa para alcançar a Várzea dos Cultivos & Engenho.",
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
		"desc": "Reforme aos poucos a antiga casa na Oficina [B] (aba Reforma da Casa) ou na bancada externa até o estágio 5 (Lar Restaurado).",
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
		"id": "q_yara_culinary", "track": "village", "npc": "Anciã Jaci",
		"title": "Jaci · Memória do Sabor",
		"desc": "Prepare ao menos 3 pratos ou receitas diferentes na fogueira ou estações culinárias.",
		"icon": "feijoada_bowl", "goal_target": "elder",
		"reward_items": {"Açúcar mascavo": 3, "Canela": 2},
		"reward_xp": {"cook_xp": 4},
		"reward_label": "+3× Açúcar mascavo, +2× Canela, +4 XP Culinária"
	},
	{
		"id": "q_caua_hunt", "track": "village", "npc": "Caçador Arari",
		"title": "Arari · Trilha do Caçador",
		"desc": "Construa seu Arco indígena e atinja Nível 2 em Caça ou em Pesca.",
		"icon": "hunting_bow", "goal_target": "hunter_npc",
		"reward_items": {"Carne de caça": 2, "Tambaqui": 2},
		"reward_xp": {"hunt_xp": 3},
		"reward_label": "+2× Carne de caça, +2× Tambaqui, +3 XP Caça"
	},
	{
		"id": "q_iuri_craft", "track": "village", "npc": "Artesão Rudá",
		"title": "Rudá · Oficina da Floresta",
		"desc": "Produza 3 utensílios artesanais na Oficina [B] e construa 2 estações culinárias.",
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
	{"id": "ach_builder_3", "title": "Mestre do Engenho", "desc": "Construiu e posicionou 3 estações culinárias pela floresta.", "category": "Construção", "icon": "panela_barro_prop"},
	{"id": "ach_utensils_5", "title": "Artesão Completo", "desc": "Produziu 5 utensílios tradicionais na Oficina [B].", "category": "Construção", "icon": "batedor_manteiga"},
	{"id": "ach_shelter_3", "title": "Paredes Firmes", "desc": "Consolidou as paredes e a estrutura da casa abandonada (Estágio 3).", "category": "Abrigo", "icon": "cabin_stage_3"},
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
static var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/recipes.json"))
static var culinary_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/culinary.json"))
static var item_icons: Dictionary = culinary_data["item_icons"]
var culinary: Dictionary = culinary_data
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
	return {"hp": 80.0, "hunger": 100.0, "thirst": 85.0, "stamina": 80.0, "poison": 0.0, "wound": 0.0, "illness": 0.0}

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
		"hunting_drops": {},
		"next_hunting_drop": 1,
		"bowl": "",
		"storage": [],
		"special_storage": {},
		"special_hands": {}
	}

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
	if not vitals_map[id].has("illness"):
		vitals_map[id]["illness"] = 0.0
	return vitals_map[id]

static func item_icon(item_name: String, fallback: String = "roots") -> String:
	return str(item_icons.get(item_name, fallback))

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
	for ti: int in TOOL_NAMES:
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
	return TOOL_NAMES.has(tool_idx) and ut.has(tool_idx)

func unlock_tool(tool_idx: int) -> void:
	if not TOOL_NAMES.has(tool_idx): return
	var ut: Array = state.get("unlocked_tools", [0])
	if not ut.has(tool_idx):
		ut.append(tool_idx)
		state.unlocked_tools = ut
		state.tool_craft_stage = next_tool_stage(ut)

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

static func _is_fem(label: String) -> bool:
	var low := label.to_lower()
	for prefix: String in [
		"panela", "moenda", "prensa", "peneira", "esteira", "fogueira",
		"andiroba", "copaíba", "lenha", "resina", "argila", "castanha",
		"banana", "erva", "pimenta", "mandioca", "couve", "abóbora"
	]:
		if low.begins_with(prefix):
			return true
	return false

static func _daily_order_matches(hand: String, req_item: String) -> bool:
	if hand == req_item:
		return true
	if (req_item == "Carne moqueada" and hand == "Caça moqueada") or (req_item == "Caça moqueada" and hand == "Carne moqueada"):
		return true
	if (req_item == "Mandioca assada" and hand == "Macaxeira assada") or (req_item == "Macaxeira assada" and hand == "Mandioca assada"):
		return true
	return false

func _try_complete_daily_order(id: int, npc_key: String, hand: String) -> String:
	var ord := daily_order()
	if bool(ord.done) or str(ord.npc) != npc_key or not _daily_order_matches(hand, str(ord.item)):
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
	return ""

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

func is_ill(id: int) -> bool:
	return float(ensure_peer(id).get("illness", 0.0)) > 0.0

func unwell(id: int) -> bool:
	var v := ensure_peer(id)
	return float(v.get("poison", 0.0)) > 0.0 or float(v.get("wound", 0.0)) > 0.0 or float(v.get("illness", 0.0)) > 0.0 or float(v.get("hunger", 100.0)) < 20.0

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

func apply_illness(id: int, source: String = "Mosquitos") -> String:
	var v := ensure_peer(id)
	discover(source)
	v["illness"] = minf(60.0, float(v.get("illness", 0.0)) + 28.0)
	v.stamina = maxf(0.0, float(v.stamina) - 8.0)
	return "Febre da Mata (%s)! Tome infusão calmante ou procure o Pajé Raoni." % source.to_lower()

func apply_hazard_hit(id: int, species: String) -> String:
	var v := ensure_peer(id)
	discover(species)
	if species == "Poraquê":
		v.hp = maxf(0.0, float(v.hp) - 10.0)
		v.stamina = maxf(0.0, float(v.stamina) - 26.0)
		if float(v.hp) <= 0.0:
			return trigger_faint(id, false)
		return "Descarga elétrica de poraquê! Saia da água rasa para recuperar o fôlego."
	elif species in ["Jararaca", "Surucucu", "Cobra-coral", "Escorpião", "Lacraia", "Aranha-armadeira"]:
		var dmg := 18.0 if species in ["Surucucu", "Cobra-coral"] else (16.0 if species == "Jararaca" else 11.0)
		v.hp = maxf(0.0, float(v.hp) - dmg)
		v.poison = minf(60.0, float(v.poison) + (32.0 if species in ["Surucucu", "Cobra-coral"] else (28.0 if species == "Jararaca" else 18.0)))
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
	v["illness"] = 0.0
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
		if bool(rem.get("cure_illness", false)): v["illness"] = 0.0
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

func stamina_cost(id: int, cost: float) -> float:
	var mult := 0.70 if str(active_buff(id).get("kind", "")) == "vigor" else 1.0
	if daily_event_id() == "serene_breeze":
		mult *= 0.80
	return cost * mult

func spend_stamina(id: int, cost: float) -> void:
	var v := ensure_peer(id)
	v.stamina = maxf(0.0, float(v.stamina) - stamina_cost(id, cost))

func tick(delta: float, warm_peers: Array = [], allow_faint: bool = true, sprinting_peers: Array = []) -> Array:
	var events: Array = []
	var prev_day := int(state.get("last_day", Weather.day_index(state.time)))
	var raining_now := Weather.raining(state.time)
	state.time += delta
	if allow_faint:
		state.playtime = float(state.get("playtime", 0.0)) + minf(delta, 5.0)

	for fk: String in state.campfires:
		var cf: Dictionary = state.campfires[fk]
		if not bool(cf.get("built", false)) or not bool(cf.get("lit", false)): continue
		var cf_pos := Vector2(9999.0, 9999.0)
		if cf.has("pos") and cf.pos is Array and cf.pos.size() == 2:
			cf_pos = Vector2(float(cf.pos[0]), float(cf.pos[1]))
		var sheltered := (int(state.get("shelter_stage", 0)) >= 2 and cf_pos.distance_to(Vector2(420.0, 560.0)) <= 220.0)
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

	var buffs: Dictionary = state.get("buffs", {})
	for bk: Variant in buffs.keys():
		if state.time >= float(buffs[bk].get("until", 0.0)):
			buffs.erase(bk)
	state.buffs = buffs

	var faint_reasons: Dictionary = {}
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
			var stam_regen := (5.5 if near_fire else 2.2) * (1.40 if near_fire else 1.0) * (0.5 if float(v.wound) > 0.0 else 1.0) * (0.65 if float(v.get("illness", 0.0)) > 0.0 else 1.0) * (1.35 if b_kind == "vigor" else 1.0) * (1.25 if is_rested() else 1.0)
			v.stamina = minf(float(max_stamina()), float(v.stamina) + metab_dt * stam_regen)
		var was_poisoned := float(v.poison) > 0.0
		if float(v.poison) > 0.0:
			var pd := minf(float(v.poison), metab_dt * 1.2)
			v.poison = maxf(0.0, float(v.poison) - pd)
			v.hp = maxf(0.0, float(v.hp) - pd * 0.85)
		if float(v.get("illness", 0.0)) > 0.0:
			var idr := minf(float(v.illness), metab_dt * 0.75)
			v["illness"] = maxf(0.0, float(v.illness) - idr)
			v.hp = maxf(0.0, float(v.hp) - idr * 0.55)
		if float(v.wound) > 0.0:
			v.wound = maxf(0.0, float(v.wound) - metab_dt * (0.8 if near_fire else 0.35))
		if b_kind == "fortitude" and float(v.poison) <= 0.0 and float(v.get("illness", 0.0)) <= 0.0 and float(v.wound) <= 0.0 and float(v.hunger) > 0.0:
			v.hp = minf(float(max_hp()), float(v.hp) + metab_dt * 0.8)
		if float(v.hunger) <= 0.0:
			v.hp = maxf(1.0, float(v.hp) - metab_dt * 0.6)
			if allow_faint and float(v.hp) <= 1.0:
				events.append(pid)
				faint_reasons[pid] = {"by_poison": false, "by_hunger": true}
		elif allow_faint and float(v.hp) <= 0.0:
			events.append(pid)
			faint_reasons[pid] = {"by_poison": was_poisoned, "by_hunger": false}
		elif float(v.hunger) >= 65.0 and float(v.poison) <= 0.0 and float(v.get("illness", 0.0)) <= 0.0 and float(v.wound) <= 0.0:
			v.hp = minf(float(max_hp()), float(v.hp) + metab_dt * (1.4 if near_fire else 0.5))

	var new_day := Weather.day_index(state.time)
	if new_day > prev_day:
		state.last_day = new_day
		_check_growth_milestone()

	var out: Array = []
	for fainted: Variant in events:
		var fr: Dictionary = faint_reasons.get(fainted, {})
		out.append({"peer": fainted, "message": trigger_faint(int(fainted), bool(fr.get("by_poison", false)), bool(fr.get("by_hunger", true)))})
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
	state.jobs.erase(fishing_job_key(id))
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
	var roll := ((int(state.get("fish_xp", 0)) + int(state.time)) % 12) + (2 if daily_event_id() == "fish_school" else 0)
	if special and (lvl >= 2 or cheia or roll >= 8):
		return "Pirarucu"
	var slot := roll % 12
	if slot >= 10:
		return "Poraquê"
	if slot >= 8:
		return "Pacu"
	if slot >= 5:
		return "Tambaqui"
	if slot >= 3:
		return "Jaraqui"
	if slot >= 1:
		return "Tucunaré"
	return "Piranha"

func fishing_job_key(id: int) -> String:
	return "shore_%d" % id

func fishing_cost(method: String) -> float:
	return 10.0 if method == "net" else 6.0

func can_cast(id: int, method: String) -> bool:
	return float(ensure_peer(id).stamina) >= stamina_cost(id, fishing_cost(method))

func can_use_fishing_gear(id: int, method: String) -> bool:
	if method == "rod": return has_tool(3)
	return method == "net" and has_utensil("fishing_net") and hands.get(id, "") == ""

func fishing_prompt(id: int, method: String) -> String:
	var key := fishing_job_key(id)
	var job: Dictionary = state.jobs.get(key, {})
	if job.get("method") == method:
		if state.time >= job.ready: return "Recolher a pesca"
		if method == "rod" and can_tend(key): return "Fisgar! ★"
		return "Aguardando o peixe…"
	if not can_cast(id, method): return "Recupere vigor para pescar"
	return "Lançar a rede" if method == "net" else "Lançar a linha"

func fish(id: int, method: String, origin: Vector2, cast: Vector2) -> String:
	if not can_use_fishing_gear(id, method): return ""
	var key := fishing_job_key(id)
	var job: Dictionary = state.jobs.get(key, {})
	if job.get("method") != method or origin.distance_to(Vector2(job.x, job.y)) > FISHING_REACH:
		if not can_cast(id, method): return ""
		var cheia := 0.80 if Weather.season_index(state.time) == 0 else 1.0
		var school := 0.75 if daily_event_id() == "fish_school" else 1.0
		var duration := maxf(1.5, ((5.0 if method == "net" else 4.0) - 0.55 * (fish_level() - 1)) * cheia * school)
		spend_stamina(id, fishing_cost(method))
		state.jobs[key] = {"method": method, "x": origin.x, "y": origin.y, "cast_x": cast.x, "cast_y": cast.y, "ready": state.time + duration, "duration": duration, "product": _pick_fish(false), "tended": false}
		return "Rede lançada na água rasa." if method == "net" else "Linha lançada da margem."
	if state.time < float(job.ready):
		if method != "rod" or not can_tend(key): return ""
		job.tended = true
		job.ready = maxf(state.time + 0.4, float(job.ready) - 1.2)
		job.product = _pick_fish(true)
		return "Fisgada firme! Prepare-se para recolher ★"
	var caught := str(job.product)
	var special := bool(job.tended) or caught == "Pirarucu"
	var quantity := 2 if method == "net" else 1
	if special: state.special_crafted = true
	add_item(id, caught, special, false, quantity)
	discover(caught)
	state.jobs.erase(key)
	state.fish_xp += (3 if special else 1) + (1 if is_rested() else 0)
	evaluate_progression(id)
	return "Pescou %d× %s%s." % [quantity, caught, " ★" if special else ""]

func blend_key(first: String, second: String) -> String:
	var ingredients := [first, second]
	ingredients.sort()
	return "|".join(ingredients)

static func next_tool_stage(unlocked: Array) -> int:
	for i in range(TOOL_CRAFT_STEPS.size()):
		for tool: int in TOOL_CRAFT_STEPS[i].unlocks:
			if not unlocked.has(tool):
				return i
	return TOOL_CRAFT_STEPS.size()

func craft_tool_step(id: int) -> Dictionary:
	var st := int(state.get("tool_craft_stage", 0))
	if st >= TOOL_CRAFT_STEPS.size():
		return {"ok": false, "unlocked": false, "msg": "Todas as ferramentas já foram construídas!"}
	var step_cfg: Dictionary = TOOL_CRAFT_STEPS[st]
	var materials: Dictionary = step_cfg.materials
	var crafted := consume_ingredients(id, materials)
	if not crafted and st == 0:
		crafted = consume_ingredients(id, {"Coco": 1})
	if not crafted:
		return {"ok": false, "msg": "Separe os materiais para %s · %s" % [step_cfg.name, tool_materials(st)]}
	for tool: int in step_cfg.unlocks:
		unlock_tool(tool)
	state.tool_craft_progress = 0
	spend_stamina(id, 4.0)
	evaluate_progression(id)
	return {"ok": true, "unlocked": true, "msg": "Ferramenta construída: %s!" % step_cfg.name}

func tool_materials(stage: int) -> String:
	var parts: Array[String] = []
	var materials: Dictionary = TOOL_CRAFT_STEPS[stage].materials
	for item: String in materials:
		parts.append("%d× %s" % [materials[item], item])
	var base_txt := ", ".join(parts)
	return (base_txt + " (ou 1× Coco)") if stage == 0 else base_txt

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
	var sname := str(sdef.name)
	return {"ok": true, "key": key, "msg": "%s %s no cenário!" % [sname, "instalada" if _is_fem(sname) else "instalado"]}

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
			return {"ok": false, "msg": "Falta o utensílio: %s (produza na Oficina [B])." % uname}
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
		var excess := int(state.shelter_progress) - needed
		state.shelter_stage = st + 1
		state.shelter_progress = excess if int(state.shelter_stage) < SHELTER_COSTS.size() else 0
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
	var sheltered := (int(state.get("shelter_stage", 0)) >= 2 and cf_pos.distance_to(Vector2(420.0, 560.0)) <= 220.0)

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

func act(id: int, target: String, tool: int = 0) -> String:
	ensure_peer(id)
	var hand: String = hands.get(id, "")

	if target == "costa_peixe":
		if not state.has("fish_pen"):
			if not consume_ingredients(id, {"Lenha": 4, "Cipó": 2}): return "Separe 4 lenhas e 2 cipós para cercar o viveiro de peixes."
			state.fish_pen = []
			return "Viveiro de peixes construído e vazio."
		var stock: Array = state.fish_pen
		if hand in FISH_SPECIES or hand == "Peixe fresco":
			stock.append([hand, bool(state.special_hands.get(id, false))])
			take_active_item(id)
			return "%s colocado no viveiro de peixes." % hand
		if not hand.is_empty() or stock.is_empty(): return "Use as mãos livres para retirar um peixe." if not stock.is_empty() else "Viveiro de peixes vazio."
		var fish: Array = stock.pop_front()
		add_item(id, fish[0], fish[1])
		return "Retirou %s do viveiro de peixes." % fish[0]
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
			var excess := int(state.shelter_progress) - needed
			state.shelter_stage = st + 1
			state.shelter_progress = excess if int(state.shelter_stage) < SHELTER_COSTS.size() else 0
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
				var sname := str(sdef.name)
				return "%s %s com lenha." % [sname, "acesa" if _is_fem(sname) else "aceso"]
		return ""

	# Indigenous Village — Pajé & Villagers
	if target == "healer":
		state["village_visited"] = true
		var v := ensure_peer(id)
		var injured := float(v.poison) > 0.0 or float(v.wound) > 0.0 or float(v.get("illness", 0.0)) > 0.0 or float(v.hp) < float(max_hp())
		var urgent := float(v.poison) > 0.0 or float(v.wound) > 0.0 or float(v.get("illness", 0.0)) > 0.0 or float(v.hp) < float(max_hp()) * 0.85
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
			v["illness"] = 0.0
			v.hp = float(max_hp())
			v.stamina = float(max_stamina())
			_check_growth_milestone()
			if had_affliction:
				evaluate_progression(id)
				return "Pajé Raoni · Com %s preparei a cura espiritual e física. Veneno, febre e feridas cessaram!" % hand.to_lower()
			add_item(id, "Antídoto da floresta", false, true)
			discover("Antídoto da floresta")
			evaluate_progression(id)
			var h_low := hand.to_lower()
			var prep_h := ("suas " + h_low) if h_low.begins_with("ervas") else (("sua " if _is_fem(h_low) else "seu ") + h_low)
			return "Pajé Raoni · Recebi %s e entreguei um Antídoto da floresta para suas expedições!" % prep_h
		evaluate_progression(id)
		if injured:
			v.poison = 0.0
			v.wound = 0.0
			v["illness"] = 0.0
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
			var herb_hint := " (você já tem erva na mochila — arraste para a barra de atalhos e entregue!)" if has_herb_inv else ""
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
			var ord_hint_e := " (coloque na barra de atalhos para entregar)" if inventory_total(id, str(d_ord.item)) > 0 else ""
			return "Anciã Jaci · %sEncomenda de hoje: estou preparando uma mesa especial e preciso de %s (%s)%s." % [_npc_context_prefix(), str(d_ord.item), str(d_ord.label), ord_hint_e]
		var qy := quest_progress("q_yara_culinary")
		if not bool(qy.done):
			return "Anciã Jaci · %sMissão (Memória do Sabor %d/3): prepare 3 receitas diferentes na fogueira ou estações! Proteja o fogo com breu na Cheia." % [_npc_context_prefix(), int(qy.cur)]
		return "Anciã Jaci · %sNa Cheia as chuvas apagam o fogo aberto: escolha onde acender sua fogueira [B], proteja com breu-branco e restaure a casa." % _npc_context_prefix()

	if target == "hunter_npc":
		state["village_visited"] = true
		var c_ord := _try_complete_daily_order(id, "hunter_npc", hand)
		if not c_ord.is_empty():
			return c_ord
		evaluate_progression(id)
		if not has_tool(4):
			return "Caçador Arari · Você ainda não tem um arco! Reúna lenha, cipó e pedra e use o tronco perto da casa para construir seu Arco indígena."
		if life_stage() == 0 and int(state.get("hunt_xp", 0)) < 3:
			return "Caçador Arari · Enquanto for criança, não enfrente a onça! Use a luz da fogueira e treine seu arco nas cutias e mutuns da mata."
		var d_ord := daily_order()
		if not bool(d_ord.done) and str(d_ord.npc) == "hunter_npc":
			var ord_hint_h := " (coloque na barra de atalhos para entregar)" if inventory_total(id, str(d_ord.item)) > 0 else ""
			return "Caçador Arari · %sEncomenda de hoje: traga %s para a vigília da aldeia (%s)%s." % [_npc_context_prefix(), str(d_ord.item), str(d_ord.label), ord_hint_h]
		var qc := quest_progress("q_caua_hunt")
		if not bool(qc.done):
			return "Caçador Arari · %sMissão (Trilha do Caçador): seu nível de caça é %d · alcance Nv. 2 em Caça ou Pesca!" % [_npc_context_prefix(), hunt_level()]
		return "Caçador Arari · %sSeu nível de caça é %d. Equipe o arco e dispare com firmeza para obter carne de caça." % [_npc_context_prefix(), hunt_level()]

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
			return "Artesão Rudá · Bela comida! Troquei seu preparo por %d× %s." % [qty_r, reward.to_lower()]
		evaluate_progression(id)
		var d_ord := daily_order()
		if not bool(d_ord.done) and str(d_ord.npc) == "craftsman":
			var ord_hint_c := " (coloque na barra de atalhos para entregar)" if inventory_total(id, str(d_ord.item)) > 0 else ""
			return "Artesão Rudá · %sEncomenda de hoje: preciso de %s para as obras da aldeia (%s)%s." % [_npc_context_prefix(), str(d_ord.item), str(d_ord.label), ord_hint_c]
		var qi := quest_progress("q_iuri_craft")
		if not bool(qi.done):
			return "Artesão Rudá · %sMissão (Oficina %d/5): fabrique 3 utensílios na Oficina [B] e construa 2 estações! Também troco pratos por materiais." % [_npc_context_prefix(), int(qi.cur)]
		return "Artesão Rudá · Traga peixe moqueado, beiju, tigela de açaí ou castanha torrada para trocarmos por materiais de abrigo e resina."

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

	if target == "pier" or target == "foz_pier":
		if tool != 1 or not has_tool(1): return ""
		if int(state.water) < water_capacity():
			state.water = water_capacity()
			return "Cuia abastecida na nascente de água doce da foz." if target == "foz_pier" else "Cuia abastecida nas águas limpas do igarapé."
		return drink_stream_water(id, false)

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
		var picked_w := "colhida" if _is_fem(fruit) else "colhido"
		if pick_qty > 1:
			return "%s %s (%d× · safra farta!)." % [fruit, picked_w, inventory_count(id, fruit)]
		return "%s %s na floresta (×%d)." % [fruit, picked_w, inventory_count(id, fruit)]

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
		return "%s %s (×%d)." % [mat, "recolhida" if _is_fem(mat) else "recolhido", inventory_count(id, mat)]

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
		return "%s %s na mata (×%d)." % [herb, "colhida" if _is_fem(herb) else "colhido", inventory_count(id, herb)]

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
			var sheltered := (int(state.get("shelter_stage", 0)) >= 2 and cf_pos.distance_to(Vector2(420.0, 560.0)) <= 220.0)
			if Weather.raining(state.time) and not sheltered and not bool(cf.get("resin", false)) and hand != "Resina de breu":
				return "Chuva forte · selecione Resina de breu na barra de atalhos para acender"
			if float(cf.get("fuel", 0.0)) <= 0.0 and hand not in ["Lenha", "Resina de breu"]:
				return "Fogueira sem lenha · selecione Lenha na barra de atalhos para acender"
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
			return str(gspec.get("req_msg", "Produza o utensílio na Oficina [B]"))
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
	if target == "pier" or target == "foz_pier":
		if not has_tool(1): return "Fabrique a cuia no tronco de criação para usar o trapiche"
		if _tool != 1: return "Equipe a cuia para beber ou a vara para pescar" if has_tool(3) else "Equipe a cuia para beber"
	if target == "table":
		var feast: Dictionary = state.get("table_feast", {})
		if int(feast.get("servings", 0)) > 0:
			return ""
		if hand.is_empty():
			if not state.storage.is_empty():
				return ""
			return "Selecione um prato cozido na barra de atalhos para servir na mesa (3 porções)"
		if not MEAL_VALUES.has(hand) and culinary_dish_stats(hand).is_empty():
			return "Coloque um prato preparado na barra de atalhos para servir na mesa"
	return ""

func hint_is_passive(id: int, target: String, tool: int = 0) -> bool:
	if unavailable_reason(id, target, tool) != "": return true
	if recipes.has(target) and target != "campfire" and station_built(target):
		if state.jobs.has(target):
			if can_tend(target): return false
			return state.time < float(state.jobs[target].ready)
	return false

func prompt(id: int, target: String, tool: int = 0) -> String:
	if target == "craft_bench":
		if hands.get(id, "") == "Cipó": return "Torcer fibras de cipó em barbante"
		var stage := int(state.tool_craft_stage)
		if stage >= TOOL_CRAFT_STEPS.size(): return "Ferramentas concluídas"
		return "Fabricar %s · %s (para fazer barbante, equipe cipó)" % [TOOL_CRAFT_STEPS[stage].name, tool_materials(stage)]
	if target == "home":
		return "Entrar na casa abandonada" if int(state.get("shelter_stage", 0)) < 3 else "Entrar no abrigo"
	if target == "costa_peixe":
		if not state.has("fish_pen"): return "Construir viveiro de peixes · 4 lenhas e 2 cipós"
		return "Colocar peixe equipado · [E com mãos livres] Retirar (%d)" % state.fish_pen.size()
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
		return "Reformar abrigo (%s · %d/%d)" % [SHELTER_STAGES[st + 1], int(state.get("shelter_progress", 0)), SHELTER_COSTS[st]]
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
		if recipes["campfire"].has(hand): return "Preparar %s na fogueira" % str(recipes["campfire"][hand][0]).to_lower()
		return "Preparar alimentos e receitas na fogueira"
	if state.get("placed_stations", {}).has(target):
		var ps: Dictionary = state.placed_stations[target]
		var sdef := station_def(str(ps.get("type", "")))
		if state.jobs.has(target):
			var pj: Dictionary = state.jobs[target]
			if can_tend(target): return "Ajustar preparo: %s! ★" % str(pj.product).to_lower()
			return "Recolher %s pronto" % str(pj.product)
		if hand == "Lenha" and bool(sdef.get("thermal", false)):
			return "Abastecer %s com lenha" % str(sdef.get("name", "estação")).to_lower()
		return "Preparar na %s" % str(sdef.get("name", target)).to_lower() if _is_fem(str(sdef.get("name", target))) else "Preparar no %s" % str(sdef.get("name", target)).to_lower()
	var d_ord := daily_order()
	if target in ["healer", "elder", "hunter_npc", "craftsman"] and not bool(d_ord.done) and str(d_ord.npc) == target and _daily_order_matches(hand, str(d_ord.item)):
		if target != "healer" or (not is_poisoned(id) and not is_wounded(id) and not is_ill(id) and float(ensure_peer(id).hp) >= float(max_hp()) * 0.85):
			return "Entregar Encomenda do Dia: %s (%s)" % [hand, str(d_ord.label)]
	if target == "healer":
		if hand in HERBS or hand == "Ervas de cura":
			return "Entregar %s ao Pajé Raoni (cura completa / antídoto)" % hand.to_lower()
		if is_poisoned(id) or is_wounded(id) or is_ill(id) or float(ensure_peer(id).hp) < float(max_hp()):
			return "Pedir tratamento urgente ao Pajé Raoni"
		return "Conversar com o Pajé Raoni"
	if target == "elder": return "Ouvir conselhos da Anciã Jaci"
	if target == "hunter_npc": return "Conversar com o Caçador Arari"
	if target == "craftsman":
		if VILLAGE_TRADES["craftsman"].has(hand):
			return "Trocar %s por %s" % [hand, VILLAGE_TRADES["craftsman"][hand]]
		return "Conversar com o Artesão Rudá (trocas indígenas)"
	if target == "stream_water" or target == "water_varzea":
		if tool == 1 and has_tool(1) and int(state.water) < water_capacity():
			return "Encher cuia no riacho · %d/%d" % [int(state.water), water_capacity()]
		if has_tool(1) and int(state.water) < water_capacity():
			return "Beber água e encher cuia no riacho"
		return "Beber água fresca do riacho"
	if target == "curral_vaca":
		return "Ordenhar: Vaca do curral"
	if GATHER_SPOTS.has(target):
		return "Colher: %s" % str(GATHER_SPOTS[target].get("label", target))
	if target == "pier" or target == "foz_pier":
		if tool == 1 and has_tool(1):
			if int(state.water) < water_capacity():
				return "Encher cuia no trapiche · %d/%d" % [int(state.water), water_capacity()]
			return "Beber água fresca do trapiche"
		return "Trapiche da foz" if target == "foz_pier" else "Trapiche do igarapé"
	var grove_root := target.get_slice("/", 0)
	if GROVES.has(grove_root):
		return "Colher %s" % GROVES[grove_root]
	if WOOD_SPOTS.has(target):
		return "Recolher %s" % WOOD_SPOTS[target].to_lower()
	if HERB_SPOTS.has(target):
		return "Colher %s (erva medicinal)" % HERB_SPOTS[target].to_lower()
	match target:
		"table":
			var feast: Dictionary = state.get("table_feast", {})
			if int(feast.get("servings", 0)) > 0:
				return "Comer %s na mesa (%d/3 porções · +25%% efeito)" % [str(feast.get("item", "")), int(feast.get("servings", 0))]
			if hand.is_empty() and not state.storage.is_empty():
				return "Abrir depósito do abrigo (%d itens)" % state.storage.size()
			if (not culinary_dish_stats(hand).is_empty()) or MEAL_VALUES.has(hand):
				return "Servir %s na mesa (3 porções)" % hand
			return ""
		"bed": return "Deitar na rede e descansar até o amanhecer"
	return ""

# Validação de estado recebido via rede (MP-001)
# Garante que o dicionário farm.state vindo do host tem estrutura consistente
# antes de ser aplicado no cliente, prevenindo corrupção de estado por
# host malicioso ou bugs de serialização.
static func validate_net_state(s: Variant, defaults: Dictionary) -> bool:
	if not s is Dictionary: return false
	# Chaves obrigatórias do estado
	var required: Array = ["version", "vitals", "inventories", "time", "age_stage", "shelter_stage", "hp", "hunger", "thirst", "stamina"]
	for k: String in required:
		if not s.has(k): return false
	# Valida versões aceitáveis
	var ver := int(s.get("version", -1))
	if not (ver in [15, 16]): return false
	# Valida vitais básicas
	if not is_finite(float(s.hp)) or float(s.hp) < 0.0: return false
	if not is_finite(float(s.hunger)) or float(s.hunger) < 0.0: return false
	if not is_finite(float(s.thirst)) or float(s.thirst) < 0.0: return false
	if not is_finite(float(s.stamina)) or float(s.stamina) < 0.0: return false
	if not is_finite(float(s.time)) or float(s.time) < 0.0: return false
	if int(s.age_stage) < 0 or int(s.age_stage) > 3: return false
	if int(s.shelter_stage) < 0 or int(s.shelter_stage) > 5: return false
	# Valida inventários
	var invs: Variant = s.get("inventories", {})
	if not invs is Dictionary: return false
	for inv_key: Variant in invs:
		var inv: Variant = invs[inv_key]
		if not inv is Array or inv.size() < INV_SLOTS: return false
		for sl: Variant in inv:
			if not sl is Dictionary: return false
			var it: Variant = sl.get("item", "")
			if not it is String: return false
			var ct: Variant = sl.get("count", 0)
			if not ct is int or ct < 0: return false
	# Valida vitais por peer
	var vitals_map: Variant = s.get("vitals", {})
	if not vitals_map is Dictionary: return false
	for pid: Variant in vitals_map:
		var v: Variant = vitals_map[pid]
		if not v is Dictionary: return false
		if not is_finite(float(v.get("hp", 0.0))) or float(v.hp) < 0.0: return false
		if not is_finite(float(v.get("hunger", 0.0))) or float(v.hunger) < 0.0: return false
		if not is_finite(float(v.get("thirst", 0.0))) or float(v.thirst) < 0.0: return false
		if not is_finite(float(v.get("stamina", 0.0))) or float(v.stamina) < 0.0: return false
	return true
