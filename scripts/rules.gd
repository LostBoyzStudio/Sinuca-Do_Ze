extends RefCounted
## Regras da Bola 8 (versão casual) para os jogadores 0 e 1.
## Guarda só fatos (vez, grupos, falta); quem mostra na tela monta o texto do seu ponto de vista.

var turn := 0
var group := [0, 0] # 0 = indefinido, 1 = lisas, 2 = listradas
var winner := -1
var ball_in_hand := false
var foul := false

static func group_of(num: int) -> int:
	if num >= 1 and num <= 7:
		return 1
	if num >= 9:
		return 2
	return 0

## Bolas que o jogador pode acertar primeiro.
func legal_targets(balls: Array, player: int) -> Array:
	var own: Array = []
	var any: Array = []
	for b in balls:
		if not b.alive or b.num == 0 or b.num == 8:
			continue
		any.append(b.num)
		if group_of(b.num) == group[player]:
			own.append(b.num)
	if group[player] == 0:
		return any if not any.is_empty() else [8]
	return own if not own.is_empty() else [8]

## targets deve ser calculado ANTES da tacada.
func resolve(targets: Array, first_hit: int, potted: Array) -> void:
	foul = potted.has(0) or first_hit == -1 or not targets.has(first_hit)
	if potted.has(8):
		var legal := targets == [8] and not foul
		winner = turn if legal else 1 - turn
		return
	if group[turn] == 0 and not foul:
		for n in potted:
			if group_of(n) != 0:
				group[turn] = group_of(n)
				group[1 - turn] = 3 - group[turn]
				break
	var scored := false
	for n in potted:
		if group[turn] != 0 and group_of(n) == group[turn]:
			scored = true
	ball_in_hand = foul
	if foul or not scored:
		turn = 1 - turn

## Bola encaçapada "na mão" (trapaça que passou batido): conta como do jogador.
## Com a mesa aberta, ela define o grupo dele, como numa tacada boa.
func cheat_pot(num: int, player: int) -> void:
	if group[player] == 0 and group_of(num) != 0:
		group[player] = group_of(num)
		group[1 - player] = 3 - group[player]

## Para mandar pela rede.
func to_array() -> Array:
	return [turn, group[0], group[1], winner, ball_in_hand, foul]

func from_array(a: Array) -> void:
	turn = int(a[0])
	group = [int(a[1]), int(a[2])]
	winner = int(a[3])
	ball_in_hand = bool(a[4])
	foul = bool(a[5])
