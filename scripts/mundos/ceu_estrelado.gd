@tool
extends MultiMeshInstance3D
## Céu estrelado: centenas de estrelinhas num MultiMesh só (barato no celular).
## Gerado a partir dos números abaixo; a mesma "semente" dá sempre o mesmo céu.

@export var estrelas := 400:
	set(value):
		estrelas = maxi(0, value)
		_build()
@export var raio := 45.0: ## Distância das estrelas até o centro.
	set(value):
		raio = value
		_build()
@export var semente := 1:
	set(value):
		semente = value
		_build()
@export var tamanho := Vector2(0.5, 1.8): ## Escala mínima e máxima de cada estrela.
	set(value):
		tamanho = value
		_build()

func _ready() -> void:
	_build()

func _build() -> void:
	if not is_inside_tree():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16
	mesh.radial_segments = 4
	mesh.rings = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = estrelas
	for i in estrelas:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.05, 1.0), rng.randf_range(-1, 1)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(tamanho.x, tamanho.y)), dir * raio))
	multimesh = mm # gerado: não precisa ir para o arquivo (o setter refaz ao abrir)
