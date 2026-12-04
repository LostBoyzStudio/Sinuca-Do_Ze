extends Node3D
## Gira sem parar em volta de um eixo (a Terra no céu da Lua, um ventilador...).

@export var eixo := Vector3.UP
@export var velocidade := 0.05 ## Voltas em radianos por segundo.

func _process(delta: float) -> void:
	rotate(eixo.normalized(), velocidade * delta)
