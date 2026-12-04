@tool
extends Node3D
## Raiz de uma peça de cenário (cenas/pecas/*.tscn). Muda a cor e o texto pelo inspetor:
## - "cor" pinta as malhas que estão no grupo "cor" (o material delas é local de cada cópia);
## - "texto" e "cor_do_texto" vão para o Label3D chamado Placa, se a peça tiver um.

@export var cor := Color.WHITE:
	set(value):
		cor = value
		_apply()
@export_multiline var texto := "":
	set(value):
		texto = value
		_apply()
@export var cor_do_texto := Color("fff3c4"):
	set(value):
		cor_do_texto = value
		_apply()

func _ready() -> void:
	_apply()

func _apply() -> void:
	if not is_inside_tree():
		return # ainda montando a cena: o _ready aplica
	for node in find_children("*", "GeometryInstance3D", true, false):
		if node.is_in_group("cor") and node.material_override is StandardMaterial3D:
			(node.material_override as StandardMaterial3D).albedo_color = cor
	var sign := get_node_or_null("Placa") as Label3D
	if sign:
		sign.text = texto
		sign.modulate = cor_do_texto
