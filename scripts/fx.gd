extends Node3D
## Efeitos especiais do roguelite: brilhos de anime, ondas de choque, textos de impacto e flashes.
## Cada efeito se cria, anima e se destrói sozinho — quem chama não guarda nada.

const Toon := preload("res://scripts/toon.gd")

var _star: ImageTexture
var _flash: ColorRect

func _ready() -> void:
	_star = _make_star()
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	layer.add_child(_flash)

## Estrela de 4 pontas: brilha onde |x|*|y| é pequeno (os dois eixos) e some com a distância.
func _make_star() -> ImageTexture:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var p := (Vector2(x, y) + Vector2.ONE * 0.5) / size * 2.0 - Vector2.ONE
			var a := clampf(1.0 - absf(p.x * p.y) * 18.0 - p.length() * 0.9, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

func _sparkle_mesh(size: float) -> QuadMesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = _star
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = mat
	return quad

func _particles(pos: Vector3, amount: int, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.mesh = _sparkle_mesh(size)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	add_child(p)
	return p

func _fade(color: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, color.lightened(0.4))
	g.set_color(1, Color(color, 0.0))
	return g

## Explosão de brilhos que sobe e cai.
func burst(pos: Vector3, color: Color, amount := 24, speed := 1.2, size := 0.04) -> void:
	var p := _particles(pos, amount, size)
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.8
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -2.5, 0)
	p.damping_min = 1.0
	p.damping_max = 2.5
	p.color_ramp = _fade(color)
	p.emitting = true
	p.finished.connect(p.queue_free)

## Chuva de confete colorido (andar limpo).
func confetti(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 90
	var quad := QuadMesh.new()
	quad.size = Vector2(0.03, 0.018)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	p.mesh = quad
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 2.2
	p.direction = Vector3.UP
	p.spread = 50.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -1.6, 0)
	p.damping_min = 0.8
	p.damping_max = 1.6
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	var colors := Gradient.new()
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colors.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	colors.colors = PackedColorArray([Color("e63946"), Color("ffbe0b"), Color("3a86ff"), Color("38b000"), Color("ff006e")])
	p.color_initial_ramp = colors
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

## Anel que se expande rente à mesa.
func shockwave(pos: Vector3, color: Color, radius := 0.4) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.0
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	ring.material_override = mat
	ring.position = pos
	ring.scale = Vector3.ONE * 0.02
	add_child(ring)
	var tw := create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(radius, radius * 0.25, radius), 0.45) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(ring.queue_free)

## Texto de impacto estilo mangá: estoura de pequeno para grande, sobe e some.
func popup(text: String, pos: Vector3, color: Color, size := 1.0) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = 0.0011 * size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 10
	label.outline_render_priority = 9
	label.modulate = color
	label.outline_modulate = Toon.INK
	label.outline_size = 28
	label.position = pos
	label.scale = Vector3.ONE * 0.2
	add_child(label)
	var tw := create_tween()
	tw.tween_property(label, "scale", Vector3.ONE * 1.25, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "scale", Vector3.ONE, 0.1)
	tw.set_parallel()
	tw.tween_property(label, "position:y", pos.y + 0.22, 0.9)
	tw.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.45)
	tw.tween_property(label, "outline_modulate:a", 0.0, 0.5).set_delay(0.45)
	tw.chain().tween_callback(label.queue_free)

## Pisca a tela inteira numa cor.
func flash(color: Color, strength := 0.3) -> void:
	_flash.color = Color(color, strength)
	create_tween().tween_property(_flash, "color:a", 0.0, 0.35)

## Rastro de cometa preso a uma bola; ligue/desligue com .emitting.
func trail(target: Node3D, color: Color) -> CPUParticles3D:
	var p := _particles(Vector3.ZERO, 40, 0.05)
	remove_child(p)
	target.add_child(p)
	p.local_coords = false
	p.lifetime = 0.35
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.05
	p.color_ramp = _fade(color)
	p.emitting = false
	return p

## Redemoinho que suga para o centro (caçapa magnética).
func swirl(pos: Vector3, color: Color) -> CPUParticles3D:
	var p := _particles(pos, 16, 0.03)
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.12
	p.emission_ring_inner_radius = 0.1
	p.emission_ring_height = 0.0
	p.gravity = Vector3.ZERO
	p.radial_accel_min = -0.35
	p.radial_accel_max = -0.25
	p.tangential_accel_min = 0.4
	p.tangential_accel_max = 0.6
	p.color_ramp = _fade(color)
	p.emitting = true
	return p
