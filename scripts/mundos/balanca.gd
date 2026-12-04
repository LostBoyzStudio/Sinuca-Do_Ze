extends Node3D
## Balança de leve em volta de um eixo local (bandeira, placa pendurada, folha).

@export var eixo := Vector3.RIGHT
@export var angulo := 0.25 ## Radianos para cada lado.
@export var velocidade := 3.0

var _base: Basis
var _time := 0.0

func _ready() -> void:
	_base = basis
	_time = global_position.x * 2.0

func _process(delta: float) -> void:
	_time += delta
	basis = _base * Basis(eixo.normalized(), sin(_time * velocidade) * angulo)
