extends Node3D
## Cenários dos mundos do Rei da Mesa: Praia, Arraial e Lua (o Buteco é a cena cenas/bar.tscn).
## Cada mundo é montado uma vez, na primeira visita, com as mesmas peças cartum do toon.gd
## (contorno preto e luz em degraus), e depois só liga/desliga.
## Aqui é só visual: a regra de cada mundo (vento, ladeira, gravidade) mora no run.gd.

const Toon := preload("res://scripts/toon.gd")
const FLOOR_Y := -0.81 ## Altura do chão (pé da mesa).
const CEILING_LAYER := 2 ## Igual ao do bar: some nas câmeras de cima.

## Cores da mesa em cada mundo (pano, tabela, madeira).
const TABLE := {
	"buteco": [Color("0e7d45"), Color("0b6a3a"), Color("9c5a2b")],
	"praia": [Color("1f7ac2"), Color("16609e"), Color("d9a066")],
	"arraial": [Color("b5262d"), Color("7d1d22"), Color("8b5a2b")],
	"lua": [Color("4b3f8f"), Color("3a3170"), Color("8d99ae")],
}

var bar: Node3D ## O buteco (cenas/bar.tscn): some fora do mundo "buteco".
var fx: Node ## fx.gd, para os fogos do arraial.
var current := "buteco"
var _env: Environment
var _defaults := {}
var _scenes := {} ## id -> Node3D já montado
var _night := {} ## id -> Node3D com o que só aparece no 2º andar (noite, fogos, trono)
var _sun: DirectionalLight3D
var _time := 0.0
var _socks: Array[Node3D] = []
var _waves: Array[Node3D] = []
var _flames: Array = [] ## [chama, luz] que tremulam
var _flags: Array[Node3D] = []
var _earth: Node3D
var _fireworks := false
var _next_firework := 0.0
var _wind := Vector2.ZERO

func _ready() -> void:
	_env = (bar.get_node("%Ambiente") as WorldEnvironment).environment
	for key in ["background_mode", "background_color", "ambient_light_color", "ambient_light_energy",
			"fog_light_color", "fog_density", "fog_sky_affect", "sky"]:
		_defaults[key] = _env.get(key)
	_sun = DirectionalLight3D.new()
	_sun.visible = false
	add_child(_sun)

## Liga o mundo. second = 2º andar do mundo (praia à noite, fogos no arraial, trono na lua).
func show_world(id: String, second := false) -> void:
	current = id
	var outdoor := id != "buteco"
	# Do bar só fica a iluminação da mesa; paredes, balcão e teto somem.
	for child in bar.get_children():
		if child.name != "Iluminacao":
			child.visible = not outdoor
	for other in _scenes:
		_scenes[other].visible = false
	_fireworks = false
	_socks.clear()
	_flames.clear()
	_waves.clear()
	_flags.clear()
	_earth = null
	bar.outdoor = outdoor
	if not outdoor:
		_sun.visible = false
		for key in _defaults:
			_env.set(key, _defaults[key])
		bar.set_mood(bar.current_mood()) # a luz do bar volta ao normal
		return
	if not _scenes.has(id):
		var root := Node3D.new()
		root.name = id
		add_child(root)
		var extra := Node3D.new()
		extra.name = "SegundoAndar"
		root.add_child(extra)
		_scenes[id] = root
		_night[id] = extra
		call("_build_" + id, root, extra)
	_scenes[id].visible = true
	_night[id].visible = second
	_collect(_scenes[id])
	call("_light_" + id, second)

## Vento atual (praia): as birutas apontam para onde ele sopra.
func set_wind(wind: Vector2) -> void:
	_wind = wind

## Acha as peças animadas do mundo ligado (pelo nome dado na montagem).
func _collect(root: Node) -> void:
	for node in root.find_children("*", "Node3D", true, false):
		if not node.is_visible_in_tree():
			continue
		match node.get_meta("anim", ""):
			"sock": _socks.append(node)
			"wave": _waves.append(node)
			"flag": _flags.append(node)
			"earth": _earth = node
			"flame": _flames.append([node, node.get_meta("light", null)])
	_fireworks = current == "arraial" and _night["arraial"].visible

func _process(delta: float) -> void:
	if current == "buteco":
		return
	_time += delta
	for sock in _socks:
		if _wind.length() > 0.01:
			var target := atan2(-_wind.y, _wind.x) # Y do Godot gira ao contrário do plano da mesa
			sock.rotation.y = lerp_angle(sock.rotation.y, target, delta * 2.0)
		sock.rotation.z = -0.25 + sin(_time * 7.0 + sock.position.x) * 0.06 # a biruta tremula
	for wave in _waves:
		var base: float = wave.get_meta("z")
		wave.position.z = base + sin(_time * 0.9 + base) * 0.35
		wave.position.y = FLOOR_Y - 0.02 + sin(_time * 1.3 + base) * 0.015
	for f in _flames:
		var k := 1.0 + sin(_time * 13.0 + f[0].position.x * 5.0) * 0.12 + sin(_time * 7.3) * 0.08
		f[0].scale = Vector3(1.0, k, 1.0)
		if f[1]:
			f[1].light_energy = f[1].get_meta("energy") * k
	for flag in _flags:
		flag.rotation.x = sin(_time * 3.0 + flag.position.x * 2.0) * 0.25
	if _earth:
		_earth.rotate_y(delta * 0.05)
	if _fireworks and fx and _time > _next_firework:
		_next_firework = _time + randf_range(0.8, 1.8)
		var at := Vector3(randf_range(-6, 6), randf_range(3.5, 5.5), randf_range(-8, -4))
		fx.burst(at, [Color("ffd60a"), Color("ef233c"), Color("4cc9f0"), Color("70e000"), Color("ff4dd8")].pick_random(), 40, 2.5, 0.08)

# ---------- Luz e céu ----------

func _sky(top: Color, horizon: Color, ground: Color) -> void:
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = top
	mat.sky_horizon_color = horizon
	mat.ground_horizon_color = horizon
	mat.ground_bottom_color = ground
	mat.sun_angle_max = 30.0
	mat.sun_curve = 0.1
	var sky := Sky.new()
	sky.sky_material = mat
	_env.sky = sky
	_env.background_mode = Environment.BG_SKY
	_env.fog_sky_affect = 0.0

func _air(ambient: Color, energy: float, fog: Color, density: float) -> void:
	_env.ambient_light_color = ambient
	_env.ambient_light_energy = energy
	_env.fog_light_color = fog
	_env.fog_density = density

func _sunlight(color: Color, energy: float, angles: Vector3) -> void:
	_sun.visible = true
	_sun.light_color = color
	_sun.light_energy = energy
	_sun.rotation_degrees = angles

func _lamp(color: Color, energy: float) -> void:
	var lamp: SpotLight3D = bar.get_node("%LuzDaMesa")
	lamp.light_color = color
	lamp.light_energy = energy

func _light_praia(night: bool) -> void:
	if night:
		_sky(Color("0b1a3a"), Color("ff7b54"), Color("1b2a4a"))
		_air(Color("9fb3ff"), 0.45, Color("2a2350"), 0.015)
		_sunlight(Color("ff9e6b"), 0.35, Vector3(-8, 0, 0))
		_lamp(Color("ffd9a0"), 3.4)
	else:
		_sky(Color("3a86ff"), Color("ffd6a5"), Color("f2d29b"))
		_air(Color("fff0d6"), 0.75, Color("ffd7a8"), 0.008)
		_sunlight(Color("ffe2b8"), 1.1, Vector3(-28, 20, 0))
		_lamp(Color("fff3e0"), 2.2)

func _light_arraial(_second: bool) -> void:
	_sky(Color("0a0a2a"), Color("4a2160"), Color("1a0f1f"))
	_air(Color("ffb070"), 0.5, Color("2a1530"), 0.018)
	_sunlight(Color("8fa3ff"), 0.25, Vector3(-50, 30, 0))
	_lamp(Color("ffcf8a"), 3.4)

func _light_lua(_second: bool) -> void:
	_sky(Color("05030f"), Color("1a1035"), Color("05030f"))
	_air(Color("b8c4ff"), 0.45, Color("0a0618"), 0.006)
	_sunlight(Color("e8eeff"), 1.2, Vector3(-35, -40, 0))
	_lamp(Color("e8eeff"), 2.6)

# ---------- Peças ----------

func _ground(root: Node3D, color: Color, size := Vector2(46, 46), center := Vector3.ZERO) -> MeshInstance3D:
	var g := Toon.box(root, Vector3(size.x, 0.2, size.y), Vector3(center.x, FLOOR_Y - 0.1, center.z), color, 0.0, 1.0)
	g.material_override.rim_enabled = false
	return g

func _sign(parent: Node3D, text: String, pos: Vector3, color: Color, size := 64, yaw := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://scripts/ui_kit.gd").display()
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_modulate = Toon.INK
	l.outline_size = 18
	l.position = pos
	l.rotation.y = yaw
	parent.add_child(l)
	return l

## Algo que tremula (fogo): chama brilhante + luz que pulsa junto.
func _flame(parent: Node3D, pos: Vector3, size: float, energy: float, color := Color("ff9f1c")) -> void:
	var flame := Node3D.new()
	flame.position = pos
	parent.add_child(flame)
	var outer := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = size
	cone.height = size * 2.6
	outer.mesh = cone
	outer.position.y = size * 1.3
	outer.material_override = Toon.glow(color, 3.0)
	flame.add_child(outer)
	var inner := MeshInstance3D.new()
	var core := CylinderMesh.new()
	core.top_radius = 0.0
	core.bottom_radius = size * 0.55
	core.height = size * 1.6
	inner.mesh = core
	inner.position.y = size * 0.8
	inner.material_override = Toon.glow(Color("ffe066"), 4.0)
	flame.add_child(inner)
	var light: OmniLight3D = null
	if energy > 0.0:
		light = OmniLight3D.new()
		light.light_color = color
		light.light_energy = energy
		light.omni_range = 4.0
		light.position.y = size * 2.0
		light.set_meta("energy", energy)
		flame.add_child(light)
	flame.set_meta("anim", "flame")
	if light:
		flame.set_meta("light", light)

func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, ink := 0.01, segments := 16) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(4, segments / 2)
	return Toon.add(parent, mesh, color, pos, ink)

## Cone (guarda-sol, telhado de palha, biruta).
func _cone(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, ink := 0.01, segments := 16) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	return Toon.add(parent, mesh, color, pos, ink)

## Gira um nó para o eixo Y dele apontar de "a" para "b" (troncos, cordas, varais).
func _span(node: Node3D, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	node.basis = Basis(x, y, x.cross(y))
	node.position = (a + b) * 0.5

func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color, ink := 0.006) -> MeshInstance3D:
	var r := Toon.cyl(parent, radius, radius, a.distance_to(b), Vector3.ZERO, color, ink)
	_span(r, a, b)
	return r

# ---------- Praia ----------

func _build_praia(root: Node3D, night: Node3D) -> void:
	var y := FLOOR_Y
	_ground(root, Color("f2d29b"), Vector2(46, 26), Vector3(0, 0, 7))
	# Mar: faixa azul atrás da mesa, com espuma que vai e volta.
	var sea := Toon.box(root, Vector3(120, 0.2, 80), Vector3(0, y - 0.16, -46), Color("1f8fd6"), 0.0, 0.3)
	sea.material_override.rim_enabled = false
	Toon.box(root, Vector3(46, 0.04, 1.6), Vector3(0, y - 0.03, -6.4), Color("7fd1f5"), 0.0) # água rasa
	for z in [-6.0, -9.5, -14.0]:
		var foam := Toon.box(root, Vector3(46, 0.03, 0.18), Vector3(0, y - 0.02, z), Color("fffbea"), 0.0)
		foam.set_meta("anim", "wave")
		foam.set_meta("z", z)
	# Sol se pondo no mar.
	var sun := _sphere(root, 4.0, Vector3(6, 1.5, -60), Color.WHITE, 0.0)
	sun.material_override = Toon.glow(Color("ffb347"), 2.2)
	# Coqueiros
	for p in [[Vector3(-4.2, y, -3.2), 0.25], [Vector3(4.6, y, -2.8), -0.3], [Vector3(-5.2, y, 3.6), 0.2], [Vector3(6.0, y, 4.0), -0.2]]:
		_palm(root, p[0], p[1])
	# Guarda-sóis com cadeira, a barraca do Avarento e brinquedos de praia
	_umbrella(root, Vector3(3.4, y, 2.6), Color("ef233c"))
	_umbrella(root, Vector3(-3.2, y, 3.0), Color("ffb703"))
	_chair(root, Vector3(3.9, y, 3.2), Color("4cc9f0"))
	_chair(root, Vector3(-2.6, y, 3.6), Color("ef233c"))
	_kiosk(root, Vector3(5.6, y, -0.4), "BARRACA DO\nAVARENTO", Color("ffd60a"))
	var ball := _sphere(root, 0.18, Vector3(-2.4, y + 0.18, -1.9), Color("fffbea"))
	for i in 3: # bola de praia com gomos coloridos
		var band := Toon.cyl(ball, 0.184, 0.184, 0.08, Vector3.ZERO, [Color("ef233c"), Color("1b5fe6"), Color("ffd60a")][i], 0.0)
		band.rotation = Vector3(0, i * PI / 3.0, PI * 0.5)
	var board := Toon.box(root, Vector3(0.5, 1.7, 0.08), Vector3(-4.0, y + 0.75, 0.6), Color("ff7b00"), 0.012)
	board.rotation.z = 0.15
	Toon.box(board, Vector3(0.52, 0.12, 0.09), Vector3(0, 0.3, 0), Color("fffbea"), 0.0)
	Toon.box(root, Vector3(0.6, 0.4, 0.4), Vector3(2.6, y + 0.2, -2.6), Color("1b5fe6"), 0.012) # isopor
	Toon.box(root, Vector3(0.62, 0.08, 0.42), Vector3(2.6, y + 0.42, -2.6), Color("fffbea"), 0.01)
	# Birutas: mostram para onde o vento sopra (seguem o vento do run).
	_windsock(root, Vector3(-2.6, y, -1.6))
	_windsock(root, Vector3(2.8, y, 1.7))
	# Noite (andar do chefe): tochas em volta da mesa.
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		_torch(night, Vector3(cos(a) * 3.2, y, sin(a) * 2.4))

func _palm(parent: Node3D, base: Vector3, lean: float) -> void:
	var top := base
	var segments := 6
	for i in segments:
		var next := top + Vector3(lean * 0.35, 0.62, 0.0)
		_rod(parent, top, next, 0.12 - i * 0.008, Color("a0703e") if i % 2 == 0 else Color("8a5a2b"), 0.01)
		top = next
	for k in 7: # folhas: tiras verdes caindo em volta do topo
		var a := TAU * k / 7.0
		var leaf := Toon.box(parent, Vector3(0.28, 0.04, 1.5), Vector3.ZERO, Color("2b9348") if k % 2 == 0 else Color("55a630"), 0.01)
		leaf.position = top + Vector3(cos(a), -0.25, sin(a)) * 0.6
		leaf.rotation = Vector3(0.45, -a + PI * 0.5, 0)
		leaf.look_at(top + Vector3(cos(a), -0.6, sin(a)) * 1.4, Vector3.UP)
	for k in 3:
		_sphere(parent, 0.1, top + Vector3(cos(k * 2.1), -0.12, sin(k * 2.1)) * 0.16, Color("6b3e1f"))

func _umbrella(parent: Node3D, base: Vector3, color: Color) -> void:
	_rod(parent, base, base + Vector3(0, 2.2, 0), 0.03, Color("fffbea"))
	_cone(parent, 1.2, 0.45, base + Vector3(0, 2.2, 0), color, 0.012, 8)
	_cone(parent, 0.5, 0.22, base + Vector3(0, 2.34, 0), Color("fffbea"), 0.0, 8)

func _chair(parent: Node3D, base: Vector3, color: Color) -> void:
	var seat := Toon.box(parent, Vector3(0.55, 0.05, 0.9), base + Vector3(0, 0.3, 0), color, 0.01)
	seat.rotation.x = -0.12
	var back := Toon.box(parent, Vector3(0.55, 0.7, 0.05), base + Vector3(0, 0.6, 0.48), color, 0.01)
	back.rotation.x = 0.45
	for sx in [-0.26, 0.26]:
		_rod(parent, base + Vector3(sx, 0, -0.4), base + Vector3(sx, 0.3, -0.3), 0.015, Color("adb5bd"))
		_rod(parent, base + Vector3(sx, 0, 0.45), base + Vector3(sx, 0.3, 0.35), 0.015, Color("adb5bd"))

## Quiosque com telhado de palha e placa, virado de frente para a mesa.
func _kiosk(parent: Node3D, base: Vector3, text: String, color: Color) -> void:
	var k := Node3D.new()
	k.position = base
	k.rotation.y = atan2(-base.x, -base.z) # o +Z local aponta para a mesa
	parent.add_child(k)
	for sx in [-0.9, 0.9]:
		for sz in [-0.7, 0.7]:
			_rod(k, Vector3(sx, 0, sz), Vector3(sx, 2.0, sz), 0.06, Color("8a5a2b"))
	Toon.box(k, Vector3(2.0, 1.0, 0.5), Vector3(0, 0.5, 0.5), Color("c9844b"), 0.012) # balcão
	Toon.box(k, Vector3(2.1, 0.08, 0.6), Vector3(0, 1.02, 0.5), Color("8a5a2b"), 0.01)
	_cone(k, 1.7, 1.0, Vector3(0, 2.45, 0), Color("e9c46a"), 0.012, 10)
	_sign(k, text, Vector3(0, 1.55, 0.78), color, 56)

func _windsock(parent: Node3D, base: Vector3) -> void:
	_rod(parent, base, base + Vector3(0, 1.7, 0), 0.025, Color("adb5bd"))
	var sock := Node3D.new()
	sock.position = base + Vector3(0, 1.62, 0)
	parent.add_child(sock)
	for i in 4: # cone listrado laranja e branco, deitado ao longo do X
		var radius := 0.17 - i * 0.03
		var seg := Toon.cyl(sock, radius - 0.03, radius, 0.22, Vector3(0.13 + i * 0.22, 0, 0), Color("ff7b00") if i % 2 == 0 else Color("fffbea"), 0.006)
		seg.rotation.z = -PI * 0.5
	sock.set_meta("anim", "sock")

func _torch(parent: Node3D, base: Vector3) -> void:
	_rod(parent, base, base + Vector3(0, 1.3, 0), 0.04, Color("6b3e1f"))
	Toon.cyl(parent, 0.09, 0.06, 0.18, base + Vector3(0, 1.38, 0), Color("3d2a1e"), 0.008)
	_flame(parent, base + Vector3(0, 1.45, 0), 0.08, 0.9)

# ---------- Arraial ----------

func _build_arraial(root: Node3D, night: Node3D) -> void:
	var y := FLOOR_Y
	_ground(root, Color("8a5a35"))
	for i in 40: # terra batida com umas manchas de capim
		var p := Vector3(randf_range(-12, 12), y + 0.005, randf_range(-12, 12))
		if absf(p.x) < 2.2 and absf(p.z) < 1.6:
			continue
		Toon.cyl(root, randf_range(0.3, 0.9), randf_range(0.3, 0.9), 0.01, p, Color("6f7d2a") if i % 3 == 0 else Color("74482a"), 0.0)
	# Fogueira
	var fire := Vector3(-4.2, y, 2.6)
	for k in 5:
		var a := TAU * k / 5.0
		_rod(root, fire + Vector3(cos(a), 0.05, sin(a)) * 0.55, fire + Vector3(0, 0.75, 0), 0.07, Color("6b3e1f"), 0.008)
	for k in 8:
		var a := TAU * k / 8.0
		_sphere(root, 0.14, fire + Vector3(cos(a), 0.08, sin(a)) * 0.8, Color("6c757d"), 0.008, 6)
	_flame(root, fire + Vector3(0, 0.05, 0), 0.4, 2.6)
	# Barracas da festa
	_stall(root, Vector3(-3.6, y, -4.2), "QUENTÃO", Color("ef233c"))
	_stall(root, Vector3(0.0, y, -4.8), "PESCARIA", Color("1b5fe6"))
	_stall(root, Vector3(3.8, y, -4.2), "CORREIO\nELEGANTE", Color("ff4dd8"))
	_stall(root, Vector3(5.2, y, 2.4), "PAMONHA", Color("70e000"), -PI * 0.5)
	# Mastros com varais de bandeirinhas cruzando por cima da mesa (camada do teto).
	var poles := [Vector3(-3.4, y, -2.6), Vector3(3.4, y, -2.6), Vector3(3.4, y, 2.6), Vector3(-3.4, y, 2.6)]
	for p in poles:
		_rod(root, p, p + Vector3(0, 2.9, 0), 0.06, Color("8a5a2b"))
	var tops: Array = poles.map(func(p): return p + Vector3(0, 2.8, 0))
	var lines := Node3D.new()
	root.add_child(lines)
	for pair in [[0, 2], [1, 3], [0, 1], [3, 2], [0, 3], [1, 2]]:
		_bunting(lines, tops[pair[0]], tops[pair[1]])
	_set_layer(lines, CEILING_LAYER)
	# Fogos (2º andar): o _process solta estouros coloridos no céu.
	Toon.box(night, Vector3(0.6, 0.5, 0.6), Vector3(-1.8, y + 0.25, -3.6), Color("ef233c"), 0.01) # caixa de fogos
	_sign(night, "VIVA SÃO JOÃO!", Vector3(0, 2.6, -5.2), Color("ffd60a"), 110)

func _stall(parent: Node3D, base: Vector3, text: String, color: Color, yaw := 0.0) -> void:
	var stall := Node3D.new()
	stall.position = base
	stall.rotation.y = yaw
	parent.add_child(stall)
	for sx in [-0.9, 0.9]:
		for sz in [-0.5, 0.5]:
			_rod(stall, Vector3(sx, 0, sz), Vector3(sx, 1.9, sz), 0.05, Color("c9844b"))
	Toon.box(stall, Vector3(1.9, 0.9, 0.4), Vector3(0, 0.45, 0.35), Color("e9c46a"), 0.012)
	for i in 6: # toldo listrado
		var stripe := Toon.box(stall, Vector3(0.34, 0.06, 1.3), Vector3(-0.85 + i * 0.34, 2.0, 0), color if i % 2 == 0 else Color("fffbea"), 0.006)
		stripe.rotation.x = -0.25
	_sign(stall, text, Vector3(0, 1.35, 0.6), Color("fff3c4"), 52)

## Varal de bandeirinhas entre dois pontos, com a barriga da corda caindo no meio.
func _bunting(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var colors := [Color("ef233c"), Color("ffd60a"), Color("1b5fe6"), Color("70e000"), Color("ff4dd8"), Color("ff7b00")]
	var n := 16
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3(0, -sin(t * PI) * 0.45, 0)
		_rod(parent, prev, p, 0.008, Color("fff3c4"), 0.0)
		if i < n:
			var flag := MeshInstance3D.new()
			var tri := PrismMesh.new()
			tri.size = Vector3(0.2, 0.26, 0.01)
			flag.mesh = tri
			flag.material_override = Toon.material(colors[i % colors.size()])
			flag.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
			flag.position = p + Vector3(0, -0.14, 0)
			flag.rotation = Vector3(0, atan2(-(b - a).z, (b - a).x), PI) # ponta para baixo
			flag.set_meta("anim", "flag")
			parent.add_child(flag)
			if i % 4 == 2: # lâmpadas no varal
				var bulb := _sphere(parent, 0.05, p + Vector3(0, -0.03, 0), Color.WHITE, 0.0, 8)
				bulb.material_override = Toon.glow(Color("ffe066"), 3.0)
		prev = p

func _set_layer(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		node.layers = 1 << (layer - 1)
	for child in node.get_children():
		_set_layer(child, layer)

# ---------- Lua ----------

func _build_lua(root: Node3D, night: Node3D) -> void:
	var y := FLOOR_Y
	_ground(root, Color("9a9aa8"), Vector2(80, 80))
	# Crateras: anel claro com fundo escuro.
	for c in [[Vector3(-4.5, y, -3.0), 1.4], [Vector3(5.0, y, 3.4), 1.8], [Vector3(3.6, y, -4.6), 0.9],
			[Vector3(-6.0, y, 4.5), 1.1], [Vector3(-1.5, y, 5.5), 0.7], [Vector3(9.0, y, -7.0), 2.5], [Vector3(-10.0, y, -9.0), 3.0]]:
		Toon.cyl(root, c[1], c[1] * 1.1, 0.12, c[0] + Vector3(0, 0.04, 0), Color("b4b4c2"), 0.01)
		Toon.cyl(root, c[1] * 0.8, c[1] * 0.8, 0.13, c[0] + Vector3(0, 0.05, 0), Color("6c6c7a"), 0.0)
	for i in 18: # pedras
		var p := Vector3(randf_range(-9, 9), y, randf_range(-9, 9))
		if absf(p.x) < 2.4 and absf(p.z) < 1.8:
			continue
		var r := randf_range(0.12, 0.4)
		var rock := _sphere(root, r, p + Vector3(0, r * 0.4, 0), Color("7d7d8c"), 0.01, 6)
		rock.scale = Vector3(1.0, randf_range(0.5, 0.8), randf_range(0.8, 1.2))
	# A Terra no céu, com continentes e nuvens, girando devagar.
	_earth = Node3D.new()
	_earth.position = Vector3(-12, 9, -26)
	root.add_child(_earth)
	var ocean := _sphere(_earth, 4.0, Vector3.ZERO, Color("1b5fe6"), 0.06, 24)
	ocean.material_override.emission_enabled = true
	ocean.material_override.emission = Color("1b5fe6")
	ocean.material_override.emission_energy_multiplier = 0.5
	for k in 9:
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.8, 0.8), randf_range(-1, 1)).normalized()
		var land := _sphere(_earth, randf_range(0.9, 1.6), dir * 3.3, Color("38b000") if k % 3 else Color("fffbea"), 0.0, 10)
		land.material_override.emission_enabled = true
		land.material_override.emission = land.material_override.albedo_color
		land.material_override.emission_energy_multiplier = 0.4
	_earth.set_meta("anim", "earth")
	_stars(root)
	# Módulo lunar e a bandeira do Zé
	var lander := Vector3(4.6, y, -2.2)
	Toon.box(root, Vector3(1.0, 0.7, 1.0), lander + Vector3(0, 0.95, 0), Color("ffd60a"), 0.012, 0.3)
	Toon.box(root, Vector3(0.7, 0.5, 0.7), lander + Vector3(0, 1.55, 0), Color("dee2e6"), 0.012)
	_cone(root, 0.35, 0.4, lander + Vector3(0, 0.45, 0), Color("6c757d"), 0.01, 10)
	for sx in [-0.6, 0.6]:
		for sz in [-0.6, 0.6]:
			_rod(root, lander + Vector3(sx * 0.6, 0.8, sz * 0.6), lander + Vector3(sx, 0.02, sz), 0.03, Color("adb5bd"))
			Toon.cyl(root, 0.12, 0.12, 0.03, lander + Vector3(sx, 0.02, sz), Color("adb5bd"), 0.005)
	var flag_base := Vector3(-3.0, y, -2.4)
	_rod(root, flag_base, flag_base + Vector3(0, 1.8, 0), 0.025, Color("dee2e6"))
	Toon.box(root, Vector3(0.9, 0.55, 0.02), flag_base + Vector3(0.47, 1.5, 0), Color("ef233c"), 0.008)
	_sign(root, "ZÉ", flag_base + Vector3(0.47, 1.5, 0.02), Color("ffd60a"), 70)
	# Holofote apontado para a mesa (de onde vem a luz da mesa)
	var tower := Vector3(-3.4, y, 2.4)
	_rod(root, tower, tower + Vector3(0, 2.6, 0), 0.05, Color("6c757d"))
	var head := Toon.box(root, Vector3(0.5, 0.35, 0.3), tower + Vector3(0.2, 2.6, -0.2), Color("343a40"), 0.01)
	head.look_at(Vector3.ZERO, Vector3.UP)
	var glass := MeshInstance3D.new()
	var face := BoxMesh.new()
	face.size = Vector3(0.42, 0.28, 0.02)
	glass.mesh = face
	glass.material_override = Toon.glow(Color("e8eeff"), 3.0)
	glass.position = Vector3(0, 0, -0.16)
	head.add_child(glass)
	# Andar final: o trono de pedra do Rei da Mesa atrás da cabeceira.
	var throne := Vector3(-3.4, y, 0)
	Toon.box(night, Vector3(1.3, 0.6, 1.3), throne + Vector3(0, 0.3, 0), Color("6c6c7a"), 0.012)
	Toon.box(night, Vector3(1.3, 0.25, 1.1), throne + Vector3(0.05, 0.72, 0), Color("8e2de2"), 0.012)
	Toon.box(night, Vector3(0.3, 2.4, 1.4), throne + Vector3(-0.55, 1.4, 0), Color("6c6c7a"), 0.012)
	for sz in [-0.62, 0.62]:
		Toon.box(night, Vector3(1.2, 0.35, 0.18), throne + Vector3(0.05, 0.95, sz), Color("7d7d8c"), 0.01)
	_crown(night, throne + Vector3(-0.55, 2.85, 0))
	_sign(night, "TRONO DO REI DA MESA", throne + Vector3(-0.35, 3.5, 0), Color("ffd60a"), 70, PI * 0.5)

func _crown(parent: Node3D, pos: Vector3) -> void:
	Toon.cyl(parent, 0.4, 0.4, 0.25, pos, Color("ffd60a"), 0.01)
	for k in 5:
		var a := TAU * k / 5.0
		var tip := _cone(parent, 0.12, 0.35, pos + Vector3(cos(a) * 0.32, 0.28, sin(a) * 0.32), Color("ffd60a"), 0.008, 6)
		_sphere(tip, 0.06, Vector3(0, 0.2, 0), Color("ef233c"), 0.005, 8)

## Céu estrelado: centenas de estrelinhas num MultiMesh só (barato no celular).
func _stars(parent: Node3D) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.08
	mesh.height = 0.16
	mesh.radial_segments = 4
	mesh.rings = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = 400
	for i in mm.instance_count:
		var dir := Vector3(randf_range(-1, 1), randf_range(0.05, 1.0), randf_range(-1, 1)).normalized()
		var t := Transform3D(Basis().scaled(Vector3.ONE * randf_range(0.5, 1.8)), dir * 45.0)
		mm.set_instance_transform(i, t)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = Toon.glow(Color("fffbea"), 2.5)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
