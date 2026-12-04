extends RefCounted
## Trapaça: na sua vez, arrastar uma bola com a mão enquanto o adversário não olha.
## Aqui fica só a regra (que bola pode, até onde ela vai, se caiu na caçapa, a multa, o castigo);
## quem liga com a tela e com o personagem que vigia é o main.gd.
##
## - Pegou uma bola e o adversário está OLHANDO: flagra. A bola volta, você paga 2% do dinheiro
##   (só em partida valendo) e fica uma rodada sem jogar.
## - Soltou a bola numa caçapa sem ser visto: ela conta como sua.
## - Soltou em outro lugar: a bola fica onde você deixou. Depois disso você ainda taca normal.

const FINE := 0.02 ## Fração do dinheiro que vai embora no flagra (partida valendo).
const GRAB := 0.07 ## Até que distância do dedo dá para pegar uma bola (metros da mesa).

var ball := -1 ## Número da bola na mão (-1 = nenhuma).
var from := Vector2.ZERO ## De onde ela saiu (volta para cá no flagra).
var used := false ## Já mexeu numa bola nesta vez (uma por vez).
var grounded := -1 ## Jogador de castigo: perde a próxima vez dele (-1 = ninguém).

## Começo de uma vez nova.
func new_turn() -> void:
	ball = -1
	used = false

func holding() -> bool:
	return ball >= 0

## A branca e a 8 não valem (encaçapar a 8 na mão seria ganhar no grito).
static func allowed(b: Dictionary) -> bool:
	return b.alive and b.num != 0 and b.num != 8

## Pega a bola mais perto do toque. Devolve true se pegou.
func grab(table, point: Vector2) -> bool:
	if used:
		return false
	var best: Dictionary = {}
	for b in table.balls:
		if allowed(b) and b.pos.distance_to(point) < GRAB and (best.is_empty() or b.pos.distance_to(point) < best.pos.distance_to(point)):
			best = b
	if best.is_empty():
		return false
	ball = best.num
	from = best.pos
	used = true
	return true

## Arrasta a bola na mão até o ponto (sem sair da mesa). Devolve a caçapa em que ela caiu,
## ou Vector2.INF se ainda está no pano.
func drag(table, point: Vector2) -> Vector2:
	var b: Dictionary = table.ball(ball)
	var r: float = table.R
	b.pos = Vector2(clampf(point.x, -table.HALF_W + r, table.HALF_W - r), clampf(point.y, -table.HALF_H + r, table.HALF_H - r))
	for p in table.pockets():
		if b.pos.distance_to(p) < table.pocket_radius + r * 0.5:
			return p
	return Vector2.INF

## Solta a bola onde está.
func release() -> void:
	ball = -1

## Flagra: a bola volta para onde estava e o jogador fica de castigo.
func undo(table, player: int) -> void:
	if holding():
		table.ball(ball).pos = from
	ball = -1
	grounded = player
