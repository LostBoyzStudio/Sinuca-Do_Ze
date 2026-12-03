extends RefCounted
## Roguelite: estado da corrida + progresso permanente (o que faz ser "lite").

const SAVE_PATH := "user://save.json"
const FLOORS := 8
## Andares pares são duelos de Bola 8 contra estes bots (os ímpares são desafios de limpar a mesa).
const DUELISTS := {2: "Tião Malandro", 4: "O Avarento", 6: "Dona Sinuca", 8: "O Rei da Mesa"}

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
	for id in PERKS:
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
	shots = 0 if is_duel() else ball_count() + 3 + 2 * perk("folego") + up("tacada")

func reward() -> int:
	var amount := 5 + floor_num * 2 + shots
	meta.chalk = int(meta.chalk) + amount
	save()
	return amount

## Processa uma tacada. Devolve "continua", "limpou", "perdeu_vida" ou "fim".
func resolve(table, potted: Array) -> String:
	shots -= 1
	if potted.has(0):
		if perk("anjo") == 0:
			shots -= 1
		table.respot_cue()
	var objects := potted.filter(func(n): return n != 0)
	if perk("combo") > 0 and objects.size() >= 2:
		shots += 1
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
