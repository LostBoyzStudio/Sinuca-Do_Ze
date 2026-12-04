extends RefCounted
## Roguelite: estado da corrida + progresso permanente (o que faz ser "lite").

const SAVE_PATH := "user://save.json"
const FLOORS := 8
## Andares pares são duelos de Bola 8 contra estes bots (os ímpares são desafios de limpar a mesa).
const DUELISTS := {2: "Tião Malandro", 4: "O Avarento", 6: "Dona Sinuca", 8: "O Rei da Mesa"}

## Mundos: cada um ocupa 2 andares (desafio + duelo/chefe) e tem uma regra física própria.
## O visual de cada um mora em worlds.gd; aqui só a regra do jogo.
const WORLD_ORDER := ["buteco", "praia", "arraial", "lua"]
const WORLDS := {
	"buteco": {"short": "mesa de casa, sem surpresa.", "name": "Buteco do Zé", "rule": "Mesa de casa. Aqui é só sinuca."},
	"praia": {"short": "o vento muda a cada tacada.", "name": "Barraca de Praia", "rule": "Brisa do mar: o vento empurra as bolas que rolam. Olhe a biruta: ele muda a cada tacada!"},
	"arraial": {"short": "mesa torta, a bola desce a ladeira.", "name": "Arraial Junino", "rule": "Chão de terra torto: a mesa é inclinada e as bolas descem a ladeira (siga as setas no pano)."},
	"lua": {"short": "gravidade baixa, a bola não para.", "name": "A Lua", "rule": "Gravidade baixa: as bolas rolam muito mais e a tabela devolve com força."},
}

# Perks são dados: para criar um novo, basta uma linha aqui e o efeito em main.gd/apply.
const PERKS := {
	"boca": {"name": "Boca Larga", "desc": "Caçapas 12% maiores", "max": 3},
	"mira": {"name": "Olho de Águia", "desc": "Mostra o rumo da bola atingida, mais longe", "max": 2},
	"folego": {"name": "Fôlego Extra", "desc": "+2 tacadas por andar", "max": 3},
	"bomba": {"name": "Giz Explosivo", "desc": "O primeiro impacto espalha as bolas", "max": 2},
	"ima": {"name": "Caçapa Magnética", "desc": "Caçapas puxam as bolas próximas", "max": 2},
	"liso": {"name": "Pano Encerado", "desc": "Bolas rolam por mais tempo", "max": 2},
	"anjo": {"name": "Branca Fantasma", "desc": "Encaçapar a branca não gasta tacada extra", "max": 1},
	"combo": {"name": "Embalo", "desc": "2+ bolas numa tacada devolvem a tacada", "max": 1},
	"vida": {"name": "Segunda Chance", "desc": "+1 vida", "max": 9},
	# Perks dos mundos ("world"): só são oferecidos enquanto aquele mundo ainda vem pela frente.
	"sol": {"name": "Protetor Solar", "desc": "Corta o vento da praia pela metade", "max": 2, "world": "praia"},
	"coco": {"name": "Água de Coco", "desc": "A 1ª bola encaçapada no andar devolve a tacada", "max": 1},
	"nivel": {"name": "Nível de Pedreiro", "desc": "Corta a inclinação da mesa pela metade", "max": 2, "world": "arraial"},
	"quentao": {"name": "Quentão", "desc": "A branca bate mais forte nas outras bolas", "max": 2, "world": "arraial"},
	"bota": {"name": "Bota de Astronauta", "desc": "A branca para mais rápido (ótimo na Lua)", "max": 1, "world": "lua"},
	"coringa": {"name": "Caçapa Coringa", "desc": "Uma caçapa dourada por andar: +1 tacada e giz em dobro", "max": 1},
}

const UPGRADES := {
	"vida": {"name": "Coração de Feltro", "desc": "Começa com +1 vida", "cost": 30, "max": 2},
	"tacada": {"name": "Pulso Firme", "desc": "+1 tacada em todo andar", "cost": 25, "max": 3},
	"sorte": {"name": "Amuleto", "desc": "Começa com um perk aleatório", "cost": 40, "max": 1},
}

var meta := {"chalk": 0, "up": {}, "music": 0.8, "sfx": 1.0}
var floor_num := 1
var lives := 1
var perks := {}
var shots := 0
var notes: Array = [] ## Avisos da última tacada ("ÁGUA DE COCO! +1"): o main mostra na tela.
var _coco_ready := false
var _golden_hit := false

func _init() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
		if data is Dictionary:
			meta.merge(data, true)

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(meta))

func up(id: String) -> int:
	return int(meta.up.get(id, 0))

func perk(id: String) -> int:
	return int(perks.get(id, 0))

func buy(id: String) -> bool:
	var u: Dictionary = UPGRADES[id]
	if up(id) >= u.max or int(meta.chalk) < u.cost:
		return false
	meta.chalk = int(meta.chalk) - u.cost
	meta.up[id] = up(id) + 1
	save()
	return true

func start() -> void:
	floor_num = 1
	perks = {}
	lives = 1 + up("vida")
	if up("sorte") > 0:
		take(offer()[0])

func offer() -> Array:
	var pool: Array = []
	var next := WORLD_ORDER.find(world_of(floor_num + 1))
	for id in PERKS:
		var only: String = PERKS[id].get("world", "")
		if only != "" and WORLD_ORDER.find(only) < next:
			continue # o mundo desse perk já passou
		if perk(id) < PERKS[id].max:
			pool.append(id)
	pool.shuffle()
	return pool.slice(0, 3)

func take(id: String) -> void:
	if id == "vida":
		lives += 1
	perks[id] = perk(id) + 1

func boss() -> String:
	if floor_num == 4:
		return "O Avarento: caçapas apertadas"
	if floor_num == FLOORS:
		return "O Rei da Mesa: pano pesado e caçapas apertadas"
	return ""

## Mundo de um andar: 1-2 buteco, 3-4 praia, 5-6 arraial, 7-8 lua.
static func world_of(n: int) -> String:
	return WORLD_ORDER[clampi((n - 1) / 2, 0, WORLD_ORDER.size() - 1)]

func world() -> String:
	return world_of(floor_num)

## Primeiro andar de um mundo novo (mostra a abertura do mundo).
func new_world() -> bool:
	return floor_num > 1 and world_of(floor_num - 1) != world()

func is_duel() -> bool:
	return DUELISTS.has(floor_num)

func duelist() -> String:
	return DUELISTS.get(floor_num, "")

## Fácil no primeiro duelo, médio no segundo, difícil daí em diante.
func bot_level() -> int:
	return mini(floor_num / 2 - 1, 2)

func ball_count() -> int:
	return mini(2 + floor_num, 9)

func setup_floor(table) -> void:
	var numbers: Array
	if is_duel():
		# Mini Bola 8: k lisas, k listradas e a 8 no meio do triângulo.
		var k := mini(1 + floor_num / 2, 7)
		var solids := range(1, 8)
		var stripes := range(9, 16)
		solids.shuffle()
		stripes.shuffle()
		numbers = []
		for i in k:
			numbers.append_array([solids[i], stripes[i]])
		numbers.insert(mini(4, numbers.size()), 8)
	else:
		numbers = range(1, 16)
		numbers.erase(8)
		numbers.shuffle()
		numbers = numbers.slice(0, ball_count())
	table.rack(numbers)
	table.pocket_radius = 0.065 * (1.0 + 0.12 * perk("boca")) * (0.85 if boss() != "" else 1.0)
	table.friction = 0.45 - 0.09 * perk("liso") + (0.25 if floor_num == FLOORS else 0.0)
	table.blast = 0.9 * perk("bomba")
	table.magnet = 1.1 * perk("ima")
	table.kick = 0.15 * perk("quentao")
	table.cue_drag = 0.3 * perk("bota")
	# Zera as regras de mundo antes de aplicar as deste andar (não depende de a mesa ser nova).
	table.tilt = Vector2.ZERO
	table.bounce = table.RAIL_BOUNCE
	var second := floor_num % 2 == 0 # o 2º andar de cada mundo aperta a regra
	match world():
		"lua":
			table.friction *= 0.5
			table.bounce = 0.92
		"arraial":
			# Ladeira na diagonal, para um canto sorteado; nunca maior que o atrito (a bola sempre para).
			var corner := Vector2([-1.0, 1.0].pick_random(), [-1.0, 1.0].pick_random()).normalized()
			table.tilt = corner * (0.17 if second else 0.1) * (1.0 - 0.5 * perk("nivel"))
	shuffle_wind(table)
	table.golden = randi() % 6 if perk("coringa") > 0 and not is_duel() else -1
	_coco_ready = perk("coco") > 0
	_golden_hit = false
	notes = []
	shots = 0 if is_duel() else ball_count() + 3 + 2 * perk("folego") + up("tacada")

## Praia: o vento troca de lado a cada tacada (o main chama antes de cada vez).
func shuffle_wind(table) -> void:
	if world() != "praia":
		table.wind = Vector2.ZERO
		return
	var strength := (0.2 if floor_num % 2 == 0 else 0.12) * (1.0 - 0.5 * perk("sol"))
	table.wind = Vector2.RIGHT.rotated(randf() * TAU) * strength

func reward() -> int:
	var amount := 5 + floor_num * 2 + shots
	if _golden_hit:
		amount *= 2 # Caçapa Coringa: giz em dobro
	meta.chalk = int(meta.chalk) + amount
	save()
	return amount

## Processa uma tacada. Devolve "continua", "limpou", "perdeu_vida" ou "fim".
func resolve(table, potted: Array) -> String:
	notes = []
	shots -= 1
	if potted.has(0):
		if perk("anjo") == 0:
			shots -= 1
		table.respot_cue()
	var objects := potted.filter(func(n): return n != 0)
	if perk("combo") > 0 and objects.size() >= 2:
		shots += 1
	if _coco_ready and not objects.is_empty():
		_coco_ready = false
		shots += 1
		notes.append("ÁGUA DE COCO! +1")
	if table.golden_pots > 0:
		_golden_hit = true
		shots += table.golden_pots
		notes.append("CAÇAPA CORINGA! +%d" % table.golden_pots)
	var left: Array = table.balls.filter(func(b): return b.alive and b.num != 0)
	if left.is_empty():
		return "limpou"
	if shots > 0:
		return "continua"
	return lose_life()

## Devolve "perdeu_vida" ou "fim".
func lose_life() -> String:
	lives -= 1
	return "perdeu_vida" if lives > 0 else "fim"
