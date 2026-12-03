@tool
extends RefCounted
## Fábrica de malhas com visual cartoon: luz em degraus (toon), brilho seco e contorno preto.
## O contorno é uma "casca invertida": uma cópia um pouco maior que só desenha as faces de trás.

const INK := Color("1d1020")

static func material(color: Color, gloss := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = gloss
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	return m

## Material que brilha sozinho (neon, lâmpadas, tela de TV).
static func glow(color: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.BLACK
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

static func outline(grow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = INK
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	if grow > 0.0:
		m.grow = true
		m.grow_amount = grow
	return m

## Malha arredondada (esfera, cilindro): o contorno cresce ao longo das normais.
static func add(parent: Node, mesh: Mesh, color: Color, pos := Vector3.ZERO, ink := 0.0, gloss := 0.7) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	var mat := material(color, gloss)
	if ink > 0.0:
		mat.next_pass = outline(ink)
	node.material_override = mat
	parent.add_child(node)
	return node

## Caixa: normais de face não servem para crescer, então a casca é outra caixa maior.
static func box(parent: Node, size: Vector3, pos: Vector3, color: Color, ink := 0.01, gloss := 0.8) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := add(parent, mesh, color, pos, 0.0, gloss)
	if ink > 0.0:
		var hull := MeshInstance3D.new()
		var hull_mesh := BoxMesh.new()
		hull_mesh.size = size + Vector3.ONE * ink * 2.0
		hull.mesh = hull_mesh
		hull.material_override = outline(0.0)
		hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(hull)
	return node

static func cyl(parent: Node, top: float, bottom: float, height: float, pos: Vector3, color: Color, ink := 0.005, gloss := 0.7) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 20
	return add(parent, mesh, color, pos, ink, gloss)

## Textura xadrez 2x2 (piso, azulejo); repetida pelo mapeamento triplanar.
static func checker(a: Color, b: Color, tile: float, gloss := 0.8) -> StandardMaterial3D:
	var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
	img.set_pixel(0, 0, a)
	img.set_pixel(1, 1, a)
	img.set_pixel(1, 0, b)
	img.set_pixel(0, 1, b)
	var m := material(Color.WHITE, gloss)
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / (tile * 2.0)
	return m
