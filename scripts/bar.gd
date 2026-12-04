@tool
extends Node3D
## O buteco em volta da mesa. Os objetos moram na cena res://cenas/bar.tscn: mova, apague e
## acrescente à vontade no editor. Aqui fica só o que se mexe, achado pelo nome único (%):
## ventilador, vinil, falantes, neon, placar da TV e a cor da luz de cada modo.
## Tudo dentro de %Teto vai para a camada visual 2 (CEILING_LAYER) para não tapar as câmeras de cima.

const CEILING_LAYER := 2

var music_on := true ## A radiola só gira e pulsa com o som ligado.
## Fora do bar (mundos do roguelite): quem cuida da luz e do céu é o worlds.gd.
var outdoor := false
var _time := 0.0
var _mood := 0
var _goals := [2, 1]

@onready var _env: Environment = (%Ambiente as WorldEnvironment).environment
@onready var _lamp: SpotLight3D = %LuzDaMesa
@onready var _fan: Node3D = %Ventilador
@onready var _neon: Label3D = %Neon
@onready var _vinyl: Node3D = %Vinil
@onready var _woofers: Array[Node3D] = [%FalanteEsq, %FalanteDir]
@onready var _score: Label3D = %Placar

func _ready() -> void:
	_set_layer(%Teto, CEILING_LAYER)
	_show_score()

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return # no editor nada gira: senão a cena ficaria sempre "modificada"
	_time += delta
	_fan.rotate_y(delta * 5.0)
	# Disco girando a 33 rpm de cartoon e alto-falantes batendo a 120 bpm.
	if music_on:
		_vinyl.rotate_y(delta * 3.5)
	var beat := 1.0 + 0.12 * pow(1.0 - fmod(_time * 2.0, 1.0), 3.0) if music_on else 1.0
	for woofer in _woofers:
		woofer.scale = Vector3(beat, beat, beat)
	# No chefe o neon pisca como em filme de terror.
	var flicker := 1.0
	if _mood == 2 and fmod(_time, 2.3) < 0.18:
		flicker = 0.15
	_neon.modulate.a = flicker

## 0 = clássico, 1 = roguelite, 2 = chefe.
func set_mood(mood: int) -> void:
	_mood = mood
	if outdoor:
		return
	var lamp: Color = [Color("ffd9a0"), Color("e9b8ff"), Color("ff4040")][mood]
	var fog: Color = [Color("5a3d2b"), Color("3c2a5d"), Color("5a0d1a")][mood]
	var ambient: Color = [Color("ffe2c2"), Color("d9c8ff"), Color("ff9a9a")][mood]
	var tw := create_tween().set_parallel()
	tw.tween_property(_lamp, "light_color", lamp, 0.8)
	tw.tween_property(_env, "fog_light_color", fog, 0.8)
	tw.tween_property(_env, "ambient_light_color", ambient, 0.8)

func current_mood() -> int:
	return _mood

## Posição de um marcador da cena (%Assento, %LugarDaGarrafa, %MiraRadiola): mover o marcador no editor muda o jogo.
func spot(marker: String) -> Vector3:
	return (get_node("%" + marker) as Node3D).global_position

## Sai um gol na TV. Devolve true se foi do time do bar.
func goal() -> bool:
	var home := randf() < 0.6
	_goals[0 if home else 1] += 1
	_show_score()
	return home

func _show_score() -> void:
	_score.text = "BAR %d x %d VIZINHO" % _goals

func _set_layer(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		node.layers = 1 << (layer - 1)
	for child in node.get_children():
		_set_layer(child, layer)
