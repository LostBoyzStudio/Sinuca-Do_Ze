@tool
extends Node3D
## Raiz de um cenário do roguelite (cenas/mundos/*.tscn). O chão fica em y = 0 desta cena;
## o worlds.gd põe a cena na altura do pé da mesa.
##
## Organização da cena:
## - Ceu (WorldEnvironment): céu, névoa e luz ambiente do 1º andar do mundo;
## - Andar1 / Andar2: o que só aparece no 1º ou só no 2º andar (ex.: sol de dia, tochas à noite);
## - todo o resto aparece nos dois andares.
## No editor aparece uma mesa fantasma (só para referência, não é salva) e "previa_segundo_andar"
## mostra as peças do 2º andar (o céu do 2º andar fica em "ceu_segundo_andar": abra o recurso para editar).

const TABLE_TOP := 0.81 ## Altura do pano acima do chão.

@export var ceu_segundo_andar: Environment ## Céu do 2º andar. Vazio = o mesmo do 1º.
@export_group("Luz da mesa")
@export var luz_da_mesa := Color("fff3e0") ## Cor da luminária em cima da mesa.
@export var forca_da_luz := 2.2
@export var luz_da_mesa_segundo_andar := Color("fff3e0")
@export var forca_da_luz_segundo_andar := 2.2
@export_group("Cores da mesa")
@export var pano := Color("0e7d45")
@export var tabela := Color("0b6a3a")
@export var madeira := Color("9c5a2b")
@export_group("Editor")
@export var previa_segundo_andar := false:
	set(value):
		previa_segundo_andar = value
		if is_inside_tree():
			set_andar(value)

var _sky: Environment
var _ghost: Node3D

func _ready() -> void:
	var ceu := get_node_or_null("Ceu") as WorldEnvironment
	if ceu:
		_sky = ceu.environment
	if Engine.is_editor_hint():
		set_andar(previa_segundo_andar)
		_add_ghost_table()
	elif ceu:
		# No jogo quem desenha o céu é o WorldEnvironment do bar (só pode haver um ligado):
		# o worlds.gd passa este céu para ele.
		ceu.queue_free()

## Liga o 1º ou o 2º andar do mundo.
func set_andar(second: bool) -> void:
	var one := get_node_or_null("Andar1") as Node3D
	var two := get_node_or_null("Andar2") as Node3D
	if one:
		one.visible = not second
	if two:
		two.visible = second

func ceu(second: bool) -> Environment:
	return ceu_segundo_andar if second and ceu_segundo_andar else _sky

func lampada(second: bool) -> Array:
	return [luz_da_mesa_segundo_andar, forca_da_luz_segundo_andar] if second else [luz_da_mesa, forca_da_luz]

func cores_da_mesa() -> Array:
	return [pano, tabela, madeira]

## Mesa de referência só no editor, para posicionar as peças em volta dela.
func _add_ghost_table() -> void:
	_ghost = Node3D.new()
	_ghost.name = "_MesaFantasma"
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(pano, 0.5)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var top := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.9, 0.15, 1.63)
	top.mesh = box
	top.material_override = mat
	top.position.y = TABLE_TOP - 0.07
	_ghost.add_child(top)
	var legs := MeshInstance3D.new()
	var leg_box := BoxMesh.new()
	leg_box.size = Vector3(2.4, TABLE_TOP - 0.15, 1.1)
	legs.mesh = leg_box
	legs.material_override = mat
	legs.position.y = (TABLE_TOP - 0.15) * 0.5
	_ghost.add_child(legs)
	add_child(_ghost) # sem dono: não vai para o arquivo da cena
