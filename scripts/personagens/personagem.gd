@tool
extends Node3D
## Um adversário em pé ao lado da mesa (cenas/personagens/*.tscn). Todos herdam a mesma cena base
## (personagem.tscn) e mudam só o visual pelo inspetor: pele, roupa, chapéu, bigode...
##
## Na trapaça ele é o "fiscal": enquanto é a sua vez, alterna entre olhar a mesa e se distrair
## (celular, cerveja, TV). Antes de voltar a olhar ele VIRA a cabeça devagar: esse é o aviso
## para você soltar a bola. Se ele estiver OLHANDO com você mexendo numa bola: flagra.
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

var estado := Olhar.MESA
var _watching := false ## É a vez do jogador (o adversário fica de olho e se distrai).
var _timer := 0.0
var _time := 0.0
var _alarm := 0.0 ## Tempo restante do "!" do flagra.

@onready var _head: Node3D = $Cabeca
@onready var _arm: Node3D = $BracoDireito
@onready var _shout: Label3D = $Flagra

func _ready() -> void:
	_paint()
	if not Engine.is_editor_hint():
		_shout.visible = false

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
	_head.rotation.y = lerpf(_head.rotation.y, head_yaw, k)
	_head.rotation.x = lerpf(_head.rotation.x, head_pitch, k)
	_arm.rotation.x = lerpf(_arm.rotation.x, -arm * 1.9, k)
	scale = Vector3(1.0, 1.0 + sin(_time * 2.2) * 0.012, 1.0) * altura # respirando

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
		var node := get_node_or_null("Cabeca/Chapeus/" + hat) as Node3D
		if node:
			node.visible = hats.get(chapeu, "") == hat
	_show("Cabeca/Bigode", bigode)
	_show("Cabeca/Oculos", oculos)
	_show("BracoDireito/Mao/Celular", distracao == Distracao.CELULAR)
	_show("BracoDireito/Mao/Copo", distracao == Distracao.CERVEJA)
	var belly := get_node_or_null("Barriga") as Node3D
	if belly:
		belly.scale = Vector3(barriga, 1.0, barriga)
	if not Engine.is_editor_hint():
		scale = Vector3.ONE * altura

func _show(path: String, on: bool) -> void:
	var node := get_node_or_null(path) as Node3D
	if node:
		node.visible = on
