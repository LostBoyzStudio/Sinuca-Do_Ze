extends Node3D
## Vai e volta devagar (espuma do mar). Parte de onde foi posto no editor.

@export var distancia := Vector3(0, 0, 0.35) ## Até onde vai para cada lado.
@export var sobe := 0.015 ## Quanto sobe e desce junto.
@export var velocidade := 0.9

var _base: Vector3
var _time := 0.0

func _ready() -> void:
	_base = position
	_time = position.z # cada onda num tempo diferente

func _process(delta: float) -> void:
	_time += delta
	position = _base + distancia * sin(_time * velocidade) + Vector3.UP * sobe * sin(_time * velocidade * 1.45)
