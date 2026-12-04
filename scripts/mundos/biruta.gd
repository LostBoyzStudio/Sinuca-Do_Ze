extends Node3D
## Biruta: a Manga (filha) vira para onde o vento sopra e tremula.
## O vento chega pelo grupo "birutas" (worlds.gd chama apontar() a cada tacada).

var _wind := Vector2.ZERO
var _time := 0.0
@onready var _sock: Node3D = $Manga

func _ready() -> void:
	add_to_group("birutas")

## Vento no plano da mesa (x = comprimento, y = largura).
func apontar(wind: Vector2) -> void:
	_wind = wind

func _process(delta: float) -> void:
	_time += delta
	if _wind.length() > 0.01:
		# A manga aponta para o +X local; Y do Godot gira ao contrário do plano da mesa.
		var target := atan2(-_wind.y, _wind.x) - global_rotation.y # desconta o giro da própria biruta
		_sock.rotation.y = lerp_angle(_sock.rotation.y, target, delta * 2.0)
	_sock.rotation.z = -0.25 + sin(_time * 7.0 + position.x) * 0.06
