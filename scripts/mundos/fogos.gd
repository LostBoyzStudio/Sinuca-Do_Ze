extends Node3D
## Solta fogos de artifício numa caixa de céu em volta deste nó (arraial, 2º andar).
## Usa o fx.gd do jogo (grupo "fx"); sem ele (no editor) não faz nada.

@export var area := Vector3(12, 2, 4) ## Tamanho da caixa onde os fogos estouram.
@export var intervalo := Vector2(0.8, 1.8) ## Segundos entre um estouro e outro (mín, máx).
@export var cores: Array[Color] = [Color("ffd60a"), Color("ef233c"), Color("4cc9f0"), Color("70e000"), Color("ff4dd8")]

var _next := 0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = randf_range(intervalo.x, intervalo.y)
	var fx := get_tree().get_first_node_in_group("fx")
	if fx == null or cores.is_empty():
		return
	var at := global_position + Vector3(randf_range(-0.5, 0.5) * area.x, randf_range(-0.5, 0.5) * area.y, randf_range(-0.5, 0.5) * area.z)
	fx.burst(at, cores.pick_random(), 40, 2.5, 0.08)
