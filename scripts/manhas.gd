extends RefCounted
## A "manha" de cada adversário do roguelite: o jeito dele de complicar a sua vida.
## Qual manha cada um tem fica no andar (AndarDados.manha); aqui fica só a regra.
## O main chama os ganchos nos momentos certos (começo de cada vez, depois da tacada dele).

const Table := preload("res://scripts/physics.gd")
const Rules := preload("res://scripts/rules.gd")

## Mesma ordem do @export_enum de AndarDados.manha.
enum Manha { NENHUMA, AJEITADINHA, CARTOLA, CROCHE, LEI_DO_REI }

const MAX_CROCHE := 3 ## Paninhos de crochê na mesa ao mesmo tempo.

var kind := Manha.NENHUMA
var _extra_ready := true ## Lei do Rei: a jogada a mais da rodada ainda não foi usada.

func _init(manha := 0) -> void:
	kind = manha as Manha

## Uma linha para a abertura do andar.
func describe(rival: String) -> String:
	match kind:
		Manha.AJEITADINHA:
			return "%s é malandro: fica de olho nas bolas dele. Viu mexer? Aperte PEGA LADRÃO!" % rival
		Manha.CARTOLA:
			return "%s tampa uma caçapa com a cartola em toda vez sua." % rival
		Manha.CROCHE:
			return "%s deixa um paninho de crochê na mesa a cada vez dela. A bola agarra nele." % rival
		Manha.LEI_DO_REI:
			return "Lei do Rei: ele tampa uma caçapa com a coroa e, quando erra, joga de novo (uma vez por rodada)."
	return ""

## Começo da sua vez. Devolve o aviso para a tela ("" = nada aconteceu).
func my_turn(table: Table, rules: Rules, me: int) -> String:
	_extra_ready = true
	table.closed = []
	if kind == Manha.CARTOLA or kind == Manha.LEI_DO_REI:
		var pocket := _best_pocket(table, rules.legal_targets(table.balls, me))
		if pocket >= 0:
			table.closed = [pocket]
			return "TAMPOU A CAÇAPA!" if kind == Manha.CARTOLA else "A COROA TAMPOU A CAÇAPA!"
	return ""

## Começo da vez dele: ele tira a cartola (joga com a mesa toda).
func rival_turn(table: Table) -> void:
	table.closed = []

## Cartola na caçapa ou coroa? (o view desenha o chapéu certo)
func cover_look() -> String:
	return "cartola" if kind == Manha.CARTOLA else "coroa"

## A caçapa que você mais queria: a mais perto de alguma bola sua.
func _best_pocket(table: Table, targets: Array) -> int:
	var best := -1
	var best_d := INF
	var all := table.pockets()
	for i in all.size():
		for b in table.balls:
			if b.alive and targets.has(b.num):
				var d: float = b.pos.distance_to(all[i])
				if d < best_d:
					best_d = d
					best = i
	return best

## Depois da tacada dele. Crochê: um paninho novo na mesa. Devolve true se a mesa mudou.
func after_rival_shot(table: Table) -> bool:
	if kind != Manha.CROCHE:
		return false
	var count := table.traps.filter(func(t): return t.look == "croche").size()
	if count >= MAX_CROCHE:
		return false
	return not table.place_trap(Table.Trap.STICKY, 0.12, 1.3, "croche").is_empty()

## Lei do Rei: ele errou (sem falta) e ainda tem a jogada a mais desta rodada?
func rival_again(rules: Rules, shooter: int, me: int) -> bool:
	if kind != Manha.LEI_DO_REI or not _extra_ready or shooter == me:
		return false
	if rules.turn != me or rules.foul or rules.winner >= 0:
		return false
	_extra_ready = false
	rules.turn = shooter
	return true

## Ajeitadinha: qual bola ele empurra e para onde. {} = desta vez ele não arrisca.
## Escolhe uma bola dele que ainda não está na boca da caçapa e leva para perto dela.
func sneak_pick(table: Table, targets: Array) -> Dictionary:
	if kind != Manha.AJEITADINHA or randf() > 0.55:
		return {}
	var options: Array = []
	for b in table.balls:
		if not b.alive or not targets.has(b.num) or b.num == 8:
			continue
		for p in table.open_pockets():
			var d: float = b.pos.distance_to(p)
			if d < 0.18 or d > 0.7:
				continue
			var to: Vector2 = p + (b.pos - p).normalized() * maxf(0.1, d - 0.16)
			if _free(table, to, b.num):
				options.append({"num": b.num, "from": b.pos, "to": to, "d": d})
	if options.is_empty():
		return {}
	options.sort_custom(func(a, c): return a.d < c.d)
	return options[0]

static func _free(table: Table, p: Vector2, skip: int) -> bool:
	for b in table.balls:
		if b.alive and b.num != skip and b.pos.distance_to(p) < 2.2 * Table.R:
			return false
	for t in table.traps:
		if Table.is_solid(t) and t.pos.distance_to(p) < t.r + Table.R * 1.5:
			return false
	return true
