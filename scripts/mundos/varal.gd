@tool
extends Node3D
## Varal de bandeirinhas de "ponta_a" a "ponta_b" (posições locais), com a corda caindo no meio.
## As bandeirinhas são geradas na hora (no editor também): mude as pontas e veja o varal se refazer.
## Fica na camada visual do teto, para não tapar as câmeras de cima (igual ao teto do bar).

const Toon := preload("res://scripts/toon.gd")

@export var ponta_a := Vector3(-1, 0, 0):
	set(value):
		ponta_a = value
		_rebuild()
@export var ponta_b := Vector3(1, 0, 0):
	set(value):
		ponta_b = value
		_rebuild()
@export var bandeiras := 15:
	set(value):
		bandeiras = maxi(1, value)
		_rebuild()
@export var barriga := 0.45: ## Quanto a corda cai no meio.
	set(value):
		barriga = value
		_rebuild()
@export var lampadas := true:
	set(value):
		lampadas = value
		_rebuild()
@export var cores: Array[Color] = [Color("ef233c"), Color("ffd60a"), Color("1b5fe6"), Color("70e000"), Color("ff4dd8"), Color("ff7b00")]:
	set(value):
		cores = value
		_rebuild()
@export_range(1, 20) var camada := 2

var _flags: Array[Node3D] = []
var _time := 0.0

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("gerado"):
			child.free()
	_flags.clear()
	var n := bandeiras + 1
	var prev := ponta_a
	var rope := Toon.material(Color("fff3c4"))
	var bulb := Toon.glow(Color("ffe066"), 3.0)
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := ponta_a.lerp(ponta_b, t) + Vector3.DOWN * sin(t * PI) * barriga
		var seg := MeshInstance3D.new()
		var line := CylinderMesh.new()
		line.top_radius = 0.008
		line.bottom_radius = 0.008
		line.height = prev.distance_to(p)
		line.radial_segments = 4
		seg.mesh = line
		seg.material_override = rope
		_span(seg, prev, p)
		_add(seg)
		if i < n and not cores.is_empty():
			var flag := MeshInstance3D.new()
			var tri := PrismMesh.new()
			tri.size = Vector3(0.2, 0.26, 0.01)
			flag.mesh = tri
			var mat := Toon.material(cores[i % cores.size()])
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			flag.material_override = mat
			flag.position = p + Vector3(0, -0.14, 0)
			var d := ponta_b - ponta_a
			flag.rotation = Vector3(0, atan2(-d.z, d.x), PI) # ponta para baixo
			_add(flag)
			_flags.append(flag)
			if lampadas and i % 4 == 2:
				var b := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = 0.05
				s.height = 0.1
				s.radial_segments = 8
				s.rings = 4
				b.mesh = s
				b.material_override = bulb
				b.position = p + Vector3(0, -0.03, 0)
				_add(b)
		prev = p

func _add(node: VisualInstance3D) -> void:
	node.set_meta("gerado", true)
	node.layers = 1 << (camada - 1)
	add_child(node) # sem dono: não é salvo na cena, é refeito a cada vez

func _span(node: Node3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	node.basis = Basis(x, y, x.cross(y))
	node.position = (a + b) * 0.5

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	for flag in _flags:
		flag.rotation.x = sin(_time * 3.0 + flag.position.x * 2.0) * 0.25
