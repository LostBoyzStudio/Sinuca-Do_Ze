extends Node3D
## Fogo que tremula: estica a chama e faz a luz filha (OmniLight3D chamada Luz, opcional) pulsar junto.

@export var forca := 1.0 ## Quanto tremula.

var _light: OmniLight3D
var _energy := 0.0
var _time := 0.0

func _ready() -> void:
	_light = get_node_or_null("Luz") as OmniLight3D
	if _light:
		_energy = _light.light_energy
	_time = global_position.x * 5.0

func _process(delta: float) -> void:
	_time += delta
	var k := 1.0 + (sin(_time * 13.0) * 0.12 + sin(_time * 7.3) * 0.08) * forca
	scale = Vector3(1.0, k, 1.0)
	if _light:
		_light.light_energy = _energy * k
