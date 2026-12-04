@tool
extends Node3D
## Um adversário em pé ao lado da mesa (cenas/personagens/*.tscn). Todos herdam a mesma cena base
## (personagem.tscn) e mudam só o visual pelo inspetor: pele, roupa, chapéu, bigode...
##
## Na trapaça ele é o "fiscal": enquanto é a sua vez, alterna entre olhar a mesa e se distrair
## (celular, cerveja, TV). Antes de voltar a olhar ele VIRA a cabeça devagar: esse é o aviso
## para você soltar a bola. Se ele estiver OLHANDO com você mexendo numa bola: flagra.
##
## Na vez dele, ele é quem joga: anda em volta da mesa até atrás da branca (andar), se debruça
## com o taco (mirar) e dá a tacada (tacar). Depois volta para o lugar dele.
##
## A frente do personagem é o +Z local: o jogo vira ele para a mesa.

signal olhar_mudou(estado: int)

enum Olhar { MESA, DISTRAIDO, VIRANDO }
enum Chapeu { NENHUM, BONE, PALHA, COROA, CARTOLA }
enum Distracao { CELULAR, CERVEJA, TV }

@export_group("Visual")
@export var pele := Color("e0a370"):
	set(value):
		pele = value
		_paint()
@export var camisa := Color("ef233c"):
	set(value):
		camisa = value
		_paint()
@export var calca := Color("264653"):
	set(value):
		calca = value
		_paint()
@export var cabelo := Color("2b1b12"):
	set(value):
		cabelo = value
		_paint()
@export var chapeu := Chapeu.NENHUM:
	set(value):
		chapeu = value
		_paint()
@export var cor_do_chapeu := Color("ffb703"):
	set(value):
		cor_do_chapeu = value
		_paint()
@export var bigode := false:
	set(value):
		bigode = value
		_paint()
@export var oculos := false:
	set(value):
		oculos = value
		_paint()
@export_range(0.7, 1.6, 0.05) var barriga := 1.0: ## Largura da barriga.
	set(value):
		barriga = value
		_paint()
@export_range(0.8, 1.2, 0.02) var altura := 1.0:
	set(value):
		altura = value
		_paint()

@export_group("Atenção (trapaça)")
@export var distracao := Distracao.CELULAR:
	set(value):
		distracao = value
		_paint()
## Segundos olhando a mesa antes de se distrair (mínimo, máximo).
@export var tempo_olhando := Vector2(1.2, 2.8)
## Segundos distraído (mínimo, máximo).
@export var tempo_distraido := Vector2(2.2, 4.5)
## Segundos virando a cabeça de volta: o aviso. Menor = adversário mais esperto.
@export_range(0.2, 2.0, 0.05) var aviso := 0.8

@export_group("Jogando")
## Velocidade andando em volta da mesa (metros por segundo).
@export_range(0.5, 3.0, 0.1) var passo := 1.4
## Quanto ele se debruça na mesa para tacar (radianos, dobrando no quadril).
@export_range(0.0, 1.0, 0.05) var debrucar := 0.6

var estado := Olhar.MESA
var _watching := false ## É a vez do jogador (o adversário fica de olho e se distrai).
var _timer := 0.0
var _time := 0.0
var _alarm := 0.0 ## Tempo restante do "!" do flagra.
var _yaw := 0.0 ## Para onde ele vira (o corpo gira suave até aqui).
var _walking := false
var _step := 0.0 ## Fase da passada.
var _aiming := false ## Debruçado na mesa com o taco.
var _lean := 0.0
var _stroke := 0.0 ## Braço da tacada: puxa para trás e solta.
var _route: Tween
var _rest := {} ## Posições originais das pernas e sapatos (a passada mexe em volta delas).

@onready var _hip: Node3D = $Tronco ## Quadril: é aqui que ele dobra para tacar.
@onready var _head: Node3D = $Tronco/Cabeca
@onready var _arm: Node3D = $Tronco/BracoDireito
@onready var _arm_l: Node3D = $Tronco/BracoEsquerdo
@onready var _shout: Label3D = $Flagra

func _ready() -> void:
	_paint()
	for leg in ["Perna", "Perna2", "Sapato", "Sapato2"]:
		var node := get_node_or_null(leg) as Node3D
		if node:
			_rest[leg] = node.position
	_yaw = rotation.y
	if not Engine.is_editor_hint():
		_shout.visible = false

## Vira de frente para um ponto (global). instant = sem girar devagar.
func virar_para(alvo: Vector3, instant := false) -> void:
	var d := alvo - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	_yaw = atan2(d.x, d.z) # a frente é o +Z
	if instant:
		rotation.y = _yaw

## Anda pelos pontos (globais) e no fim vira para "olhar". Devolve quantos segundos leva.
func andar(pontos: PackedVector3Array, olhar: Vector3) -> float:
	if _route:
		_route.kill()
	_aiming = false
	_route = create_tween()
	var total := 0.0
	var prev := global_position
	for p in pontos:
		var d := prev.distance_to(p)
		if d < 0.02:
			continue
		var t := d / passo
		_route.tween_callback(virar_para.bind(p))
		_route.tween_property(self, "global_position", p, t)
		total += t
		prev = p
	_walking = total > 0.0
	_route.tween_callback(func():
		_walking = false
		virar_para(olhar))
	return total

## Debruça na mesa com o taco (true) ou fica em pé (false).
func mirar(on: bool) -> void:
	_aiming = on

## A tacada: puxa o braço e solta.
func tacar() -> void:
	var tw := create_tween()
	tw.tween_property(self, "_stroke", -0.35, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_stroke", 0.3, 0.07)
	tw.tween_interval(0.35)
	tw.tween_property(self, "_stroke", 0.0, 0.3)
	tw.tween_callback(mirar.bind(false))

func andando() -> bool:
	return _walking

## Até onde a frente do corpo (a barriga) vai, a partir dos pés, quando ele está debruçado.
## O jogo usa isso para ele parar longe o bastante da mesa e a barriga não entrar na madeira.
func frente() -> float:
	var belly := get_node_or_null("Tronco/Barriga") as Node3D
	if belly == null:
		return 0.35
	var p := belly.position # em relação ao quadril
	var z := p.z * cos(debrucar) + p.y * sin(debrucar)
	var radius := 0.24 * belly.scale.z
	return (z + radius) * altura

## Liga a vigia (vez do jogador: ele olha e se distrai) ou desliga (vez dele: só olha a mesa).
func vigiar(on: bool) -> void:
	_watching = on
	_mudar(Olhar.MESA)
	_timer = randf_range(tempo_olhando.x, tempo_olhando.y)

## Está vendo a mesa agora? (só OLHANDO conta; VIRANDO ainda é o aviso)
func vendo() -> bool:
	return estado == Olhar.MESA

## Testes e tutoriais: força um estado e segura ele por "seconds".
func forcar(novo: int, seconds := 999.0) -> void:
	_mudar(novo)
	_timer = seconds

## Pegou no flagra: grita "!" e aponta.
func flagra() -> void:
	_alarm = 2.0
	_mudar(Olhar.MESA)
	_shout.visible = true

func _mudar(novo: int) -> void:
	if novo == estado:
		return
	estado = novo
	olhar_mudou.emit(estado)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	if _watching and _alarm <= 0.0:
		_timer -= delta
		if _timer <= 0.0:
			match estado:
				Olhar.MESA:
					_mudar(Olhar.DISTRAIDO)
					_timer = randf_range(tempo_distraido.x, tempo_distraido.y)
				Olhar.DISTRAIDO:
					_mudar(Olhar.VIRANDO)
					_timer = aviso
				Olhar.VIRANDO:
					_mudar(Olhar.MESA)
					_timer = randf_range(tempo_olhando.x, tempo_olhando.y)
	if _alarm > 0.0:
		_alarm -= delta
		_shout.visible = _alarm > 0.0
		_shout.position.y = 2.15 + sin(_time * 18.0) * 0.03
	_animate(delta)

## Cabeça e braço seguem o estado; o corpo respira.
func _animate(delta: float) -> void:
	var head_yaw := 0.0
	var head_pitch := 0.0
	var arm := 0.0 # 0 = braço baixo, 1 = celular/copo na cara
	match estado:
		Olhar.DISTRAIDO:
			head_yaw = 1.3 if distracao == Distracao.TV else 0.5
			head_pitch = 0.0 if distracao == Distracao.TV else 0.45
			arm = 0.0 if distracao == Distracao.TV else 1.0
		Olhar.VIRANDO:
			# Vai virando de volta para a mesa ao longo do aviso (devagar no começo, rápido no fim).
			var t := 1.0 - clampf(_timer / maxf(aviso, 0.01), 0.0, 1.0)
			head_yaw = lerpf(1.3 if distracao == Distracao.TV else 0.5, 0.0, t * t)
			head_pitch = lerpf(0.0 if distracao == Distracao.TV else 0.45, 0.0, t)
			arm = 1.0 - t
	if _alarm > 0.0:
		arm = 1.4 # apontando para você
	var k := clampf(delta * 8.0, 0.0, 1.0)
	var arm_l := 0.0
	var swing := 0.0
	if _walking:
		_step += delta * passo * 7.0
		swing = sin(_step)
		arm = 0.0
		arm_l = 0.0
	if _aiming:
		head_yaw = 0.0
		head_pitch = 0.35 # olhando a branca
		arm = 0.62 - _stroke # braço do taco (a tacada puxa e solta)
		arm_l = 0.75 # mão da ponte, apoiada na mesa
	_head.rotation.y = lerpf(_head.rotation.y, head_yaw, k)
	_head.rotation.x = lerpf(_head.rotation.x, head_pitch, k)
	_arm.rotation.x = lerpf(_arm.rotation.x, -arm * 1.9 - swing * 0.5, k)
	_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -arm_l * 1.9 + swing * 0.5, k)
	# Passada: as pernas balançam em volta do lugar delas (perna e sapato do mesmo lado juntos).
	for side in [["Perna", "Sapato", 1.0], ["Perna2", "Sapato2", -1.0]]:
		var leg := get_node_or_null(side[0]) as Node3D
		var shoe := get_node_or_null(side[1]) as Node3D
		if leg and shoe and _rest.has(side[0]):
			leg.rotation.x = lerpf(leg.rotation.x, swing * side[2] * 0.4, k)
			shoe.position.z = lerpf(shoe.position.z, _rest[side[1]].z - swing * side[2] * 0.16, k)
			shoe.position.y = _rest[side[1]].y + maxf(0.0, -swing * side[2]) * 0.05
	_lean = lerpf(_lean, debrucar if _aiming else 0.0, clampf(delta * 5.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, _yaw, clampf(delta * 10.0, 0.0, 1.0))
	_hip.rotation.x = _lean # dobra no quadril (os pés ficam no chão)
	var bob := absf(sin(_step)) * 0.03 if _walking else 0.0
	scale = Vector3(1.0, 1.0 + sin(_time * 2.2) * 0.012 + bob, 1.0) * altura # respirando

## Aplica as cores e liga/desliga os acessórios (grupos e nomes da cena base).
func _paint() -> void:
	if not is_inside_tree():
		return
	for group_name in ["pele", "camisa", "calca", "cabelo", "chapeu"]:
		var color: Color = {"pele": pele, "camisa": camisa, "calca": calca, "cabelo": cabelo, "chapeu": cor_do_chapeu}[group_name]
		for node in find_children("*", "GeometryInstance3D", true, false):
			if node.is_in_group(group_name) and node.material_override is StandardMaterial3D:
				(node.material_override as StandardMaterial3D).albedo_color = color
	var hats := {Chapeu.BONE: "Bone", Chapeu.PALHA: "Palha", Chapeu.COROA: "Coroa", Chapeu.CARTOLA: "Cartola"}
	for hat in hats.values():
		var node := get_node_or_null("Tronco/Cabeca/Chapeus/" + hat) as Node3D
		if node:
			node.visible = hats.get(chapeu, "") == hat
	_show("Tronco/Cabeca/Bigode", bigode)
	_show("Tronco/Cabeca/Oculos", oculos)
	_show("Tronco/BracoDireito/Mao/Celular", distracao == Distracao.CELULAR)
	_show("Tronco/BracoDireito/Mao/Copo", distracao == Distracao.CERVEJA)
	var belly := get_node_or_null("Tronco/Barriga") as Node3D
	if belly:
		belly.scale = Vector3(barriga, 1.0, barriga)
	if not Engine.is_editor_hint():
		scale = Vector3.ONE * altura

func _show(path: String, on: bool) -> void:
	var node := get_node_or_null(path) as Node3D
	if node:
		node.visible = on
