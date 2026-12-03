extends SceneTree
## Diretor do trailer: cartelas de motion design (desenhadas e animadas aqui, no traço do jogo)
## intercaladas com trechos curtos de gameplay real. Cortes sempre escondidos por uma "varrida" de faixas.
## Gravar: godot --write-movie trailer.avi --fixed-fps 30 --resolution 1280x720 -s trailer.gd

const Table := preload("res://scripts/physics.gd")
const Rules := preload("res://scripts/rules.gd")
const LOGO := "/home/kauevictor30/godot-projects/SinucaMaldita-godot/sinuca/build/trailer/lostboys_logo.png" ## LostBoys em branco (gerada do logo.jpeg do site)
const INK := Color("1d1020")
const CREAM := Color("fff3c4")
const YELLOW := Color("ffb703")
const RED := Color("ef233c")
const PURPLE := Color("5a189a")
const DEEP := Color("1c0633")
const END := 55.0
const W := 1280.0
const H := 720.0

## Desenho animado: chama fn(nó, t) a cada mudança de t (t é animado por tween).
class Glyph extends Control:
	var fn: Callable
	var t := 0.0:
		set(v):
			t = v
			queue_redraw()
	func _draw() -> void:
		fn.call(self, t)

var main
var elapsed := 0.0
var stage: Control ## Cartela de motion design (some durante a gameplay).
var tags: Control ## Faixas de texto por cima da gameplay.
var wipes: CanvasLayer
var font: Font

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	font = ThemeDB.fallback_font
	var md := CanvasLayer.new()
	md.layer = 15
	root.add_child(md)
	stage = Control.new()
	md.add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tl := CanvasLayer.new()
	tl.layer = 16
	root.add_child(tl)
	tags = Control.new()
	tl.add_child(tags)
	tags.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wipes = CanvasLayer.new()
	wipes.layer = 30
	root.add_child(wipes)
	_direct()

func _process(delta: float) -> bool:
	elapsed += delta
	return false

func _at(t: float) -> void:
	while elapsed < t:
		await process_frame

func _sfx(sound: String, volume := 0.6) -> void:
	main.view.sfx.play(sound, volume)

# ---------- Roteiro ----------

func _direct() -> void:
	await process_frame
	# Nada das músicas da radiola: para o tocador e ainda silencia o canal.
	main.lobby.music.stop()
	main.lobby._music_off = true
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Musica"), true)
	main.hud.visible = false
	main.wallet.drunk = 0.0

	_scene_logo()
	for cut in [3.0, 6.0, 9.5, 13.0, 16.5, 20.5, 24.0, 28.5, 32.0, 35.0, 38.5, 41.5, 45.0, 48.5]:
		_wipe(cut)

	await _at(3.0) # bar (gameplay)
	_clear()
	_tag("UM BUTECO BRASILEIRO", 3.3, 5.8)

	await _at(6.0)
	_scene_title()

	await _at(9.5) # tacada de saída
	_clear()
	main.wallet.drunk = 0.0
	main.view.cam_mode = 0
	main.start_classic(0)
	main.hud.visible = false
	_tag("BOLA 8 CONTRA O BOT", 9.8, 12.8)
	await _at(11.2)
	main._shoot(1.0)

	await _at(13.0)
	_scene_aim()

	await _at(16.5) # a mesma jogada no jogo
	_clear()
	_gameplay_pot()

	await _at(20.5)
	_scene_roguelite()

	await _at(24.0) # KABOOM e chefe
	_clear()
	main.hud.visible = false
	main.start_run()
	main.run.take("bomba")
	main.run.take("ima")
	main._start_floor()
	main.view.cam_mode = 1
	await _at(24.5)
	main._shoot(1.0)
	await _at(26.2)
	main.run.floor_num = 8
	main._start_floor()
	main.hud.visible = false
	_tag("ENFRENTE OS CHEFES", 26.3, 28.3)

	await _at(28.5)
	_scene_money()

	await _at(32.0) # bêbado
	_clear()
	main.wallet.drunk = 15.0
	main.view.cam_mode = 0
	main.start_classic(1)
	main.hud.visible = false
	_tag("...E A MIRA VAI JUNTO", 32.3, 34.8)
	await _at(33.9)
	main._shoot(0.8)

	await _at(35.0)
	main.wallet.drunk = 0.0
	main.view.set_mood(0)
	main._menu_mode()
	main.hud.visible = false
	_scene_multiplayer()
	await _at(38.5)
	_scene_controller()
	await _at(41.5)
	_scene_radiola()
	await _at(45.0)
	_scene_platforms()
	await _at(48.5)
	_scene_end()
	await _at(END)
	quit()

func _gameplay_pot() -> void:
	main.start_classic(0)
	var t := Table.new()
	t.add_ball(0, Vector2(-0.4, 0.25))
	t.add_ball(5, Vector2(0.55, -0.3))
	t.add_ball(12, Vector2(0.2, 0.32))
	t.add_ball(3, Vector2(-0.75, -0.3))
	t.add_ball(8, Vector2(-0.2, -0.38))
	t.add_ball(14, Vector2(0.9, 0.35))
	t.add_ball(10, Vector2(-0.95, 0.4))
	main.table = t
	main.rules = Rules.new()
	main.view.build_balls(t)
	main.view.cam_mode = 1
	main.hud.cam_button.text = "Aberta"
	main.hud.visible = true
	var obj: Vector2 = t.ball(5).pos
	var pocket := Vector2(Table.HALF_W, -Table.HALF_H)
	var ghost := obj - (pocket - obj).normalized() * 2.0 * Table.R
	var final_aim: Vector2 = (ghost - t.ball(0).pos).normalized()
	main.english = Vector2(0, -0.6)
	main.hud.spin_pad.spin = Vector2(0, 0.6)
	main.hud.spin_pad.queue_redraw()
	main.aim = final_aim.rotated(-0.3)
	main._refresh_aim()
	var aim_tw: Tween = main.create_tween()
	aim_tw.tween_method(func(a: float):
		main.aim = final_aim.rotated(a)
		main._refresh_aim(), -0.3, 0.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _at(18.0)
	var pull: Tween = main.create_tween()
	pull.tween_method(func(p: float):
		main.power = p
		main.hud.power_bar.display(p)
		main._refresh_aim(), 0.0, 0.55, 0.8)
	await _at(18.9)
	main.hud.power_bar.display(0.0)
	main._shoot(0.55)
	await _at(20.3)
	print("encaçapou a 5? ", not t.ball(5).alive)
	main.hud.visible = false

# ---------- Ferramentas de motion ----------

func _clear() -> void:
	for c in stage.get_children():
		c.queue_free()

func _bg(color: Color) -> void:
	_clear()
	var bg := ColorRect.new()
	bg.color = color
	stage.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _glyph(fn: Callable, dur: float, delay := 0.0, loops := false) -> Glyph:
	var g := Glyph.new()
	g.fn = fn
	g.size = Vector2(W, H)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(g)
	var tw := g.create_tween()
	if loops:
		tw.set_loops()
	tw.tween_interval(delay)
	tw.tween_property(g, "t", 1.0, dur).from(0.0)
	return g

## Texto centrado em `center`, entrando com um "pulo" (escala com mola).
func _text(text: String, size: int, color: Color, center: Vector2, delay := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", maxi(8, size / 4))
	l.size = Vector2(W, size * 2.6)
	l.position = center - l.size / 2.0
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2.ZERO
	stage.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(l, "scale", Vector2.ONE, 0.45).from(Vector2(0.2, 0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return l

func _texture(img: Image, center: Vector2, delay := 0.0, slam := false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = ImageTexture.create_from_image(img)
	r.size = Vector2(img.get_width(), img.get_height())
	r.position = center - r.size / 2.0
	r.pivot_offset = r.size / 2.0
	r.scale = Vector2.ZERO
	stage.add_child(r)
	var tw := r.create_tween()
	tw.tween_interval(delay)
	if slam: # cai do "alto" na tela
		tw.tween_property(r, "scale", Vector2.ONE, 0.28).from(Vector2(3.0, 3.0)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(r, "scale", Vector2.ONE, 0.45).from(Vector2(0.2, 0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return r

## Faixas diagonais coloridas que cruzam a tela; no meio da varrida (tempo `cut`) a tela está coberta.
func _wipe(cut: float) -> void:
	await _at(cut - 0.35)
	_sfx("cue", 0.25)
	var colors := [YELLOW, RED, Color("9d4edd"), Color("22b86a")]
	for i in colors.size():
		var bar := Polygon2D.new()
		var x0 := -520.0
		bar.polygon = PackedVector2Array([Vector2(x0, -40), Vector2(x0 + 380, -40), Vector2(x0 + 180, H + 40), Vector2(x0 - 200, H + 40)])
		bar.color = colors[i]
		wipes.add_child(bar)
		bar.position.x = -900.0 - i * 260.0
		var tw := bar.create_tween()
		tw.tween_property(bar, "position:x", W + 1500.0 - i * 260.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(bar.queue_free)
	# Uma tampa sólida garante que o corte nunca aparece entre as faixas.
	var cover := ColorRect.new()
	cover.color = INK
	cover.size = Vector2(W, H)
	cover.modulate.a = 0.0
	wipes.add_child(cover)
	var tw2 := cover.create_tween()
	tw2.tween_property(cover, "modulate:a", 1.0, 0.25).set_delay(0.12)
	tw2.tween_property(cover, "modulate:a", 0.0, 0.25)
	tw2.tween_callback(cover.queue_free)

## Faixa amarela inclinada por cima da gameplay.
func _tag(text: String, start: float, stop: float) -> void:
	await _at(start)
	var box := Control.new()
	tags.add_child(box)
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([Vector2(0, 0), Vector2(760, 0), Vector2(720, 86), Vector2(-40, 86)])
	band.color = YELLOW
	var shadow := Polygon2D.new()
	shadow.polygon = band.polygon
	shadow.color = INK
	shadow.position = Vector2(10, 10)
	box.add_child(shadow)
	box.add_child(band)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 46)
	l.add_theme_color_override("font_color", INK)
	l.position = Vector2(40, 10)
	box.add_child(l)
	box.position = Vector2(-900, H - 170)
	var tw := box.create_tween()
	tw.tween_property(box, "position:x", 60.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(stop - start - 0.8)
	tw.tween_property(box, "position:x", -900.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(box.queue_free)

# Pincéis cartoon: tudo com contorno grosso.
func _disc(g: Control, c: Vector2, r: float, color: Color, ink := 5.0) -> void:
	g.draw_circle(c, r + ink, INK)
	g.draw_circle(c, r, color)

func _box(g: Control, rect: Rect2, color: Color, radius := 18, ink := 6) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_border_width_all(ink)
	s.border_color = INK
	s.set_corner_radius_all(radius)
	g.draw_style_box(s, rect)

func _seg(g: Control, a: Vector2, b: Vector2, k: float, color: Color, width := 6.0) -> void:
	if k > 0.0:
		g.draw_line(a, a.lerp(b, clampf(k, 0.0, 1.0)), color, width, true)

static func _part(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)

# ---------- Cartelas ----------

func _scene_logo() -> void:
	_bg(DEEP)
	_glyph(func(g: Control, t: float):
		for i in 3:
			var r := 220.0 + i * 70.0
			var a := t * TAU * (1.0 if i % 2 == 0 else -1.0) + i
			g.draw_arc(Vector2(W / 2, H / 2), r, a, a + PI * 1.2, 64, Color("3c096c"), 18.0, true), 6.0, 0.0, true)
	var logo := Image.load_from_file(LOGO)
	logo.resize(600, roundi(600.0 * logo.get_height() / logo.get_width()), Image.INTERPOLATE_LANCZOS)
	_texture(logo, Vector2(W / 2, H / 2 - 30), 0.25)
	_text("APRESENTA", 34, Color("e0aaff"), Vector2(W / 2, H / 2 + 150), 1.0)
	await _at(0.25)
	_sfx("clack", 0.8)

func _scene_title() -> void:
	_bg(Color("240046"))
	_glyph(func(g: Control, t: float):
		var c := Vector2(W / 2, H / 2 - 60)
		for i in 16:
			var a := t * TAU / 4.0 + i * TAU / 16.0
			if i % 2 == 0:
				g.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 1500.0,
					c + Vector2.from_angle(a + TAU / 32.0) * 1500.0]), Color("3c096c")), 8.0, 0.0, true)
	var icon := Image.new()
	icon.load_svg_from_string(FileAccess.get_file_as_string("res://icon.svg"), 0.6)
	_texture(icon, Vector2(W / 2, H / 2 - 80), 0.15, true)
	_text("SINUCA DO ZÉ", 104, CREAM, Vector2(W / 2, H / 2 + 200), 0.6)
	await _at(6.43)
	_sfx("boom", 0.7)

func _scene_aim() -> void:
	_bg(Color("0b3d24"))
	_text("MIRA COM PROJEÇÃO", 64, CREAM, Vector2(W / 2, 80), 0.1)
	var cue := Vector2(330, 470)
	var target := Vector2(800, 330)
	var pocket := Vector2(1010, 210)
	var r := 26.0
	var ghost := target - (pocket - target).normalized() * 2.0 * r
	var after := ghost + (ghost - cue).normalized().rotated(-PI / 2.0) * 160.0
	_glyph(func(g: Control, t: float):
		_box(g, Rect2(160, 170, 900, 420), Color("0e7d45"), 28, 8)
		for p in [Vector2(185, 195), Vector2(610, 188), Vector2(1035, 195), Vector2(185, 565), Vector2(610, 572), Vector2(1035, 565)]:
			g.draw_circle(p, 28, INK)
		_seg(g, cue, ghost, _part(t, 0.05, 0.35), Color.WHITE)
		if t > 0.33:
			g.draw_arc(ghost, r, 0, TAU, 40, Color.WHITE, 5.0, true)
		_seg(g, target, pocket, _part(t, 0.4, 0.62), Color("ffd54a"), 7.0)
		_seg(g, ghost, after, _part(t, 0.6, 0.8), Color("8ecae6"))
		var hit := _part(t, 0.62, 0.8)
		_disc(g, target.lerp(pocket, hit), r, Color("ff7b00"))
		_disc(g, cue.lerp(ghost, _part(t, 0.55, 0.62)), r, Color("fffbea"))
		# Bolinha de efeito: o ponto desce (efeito embaixo = a branca volta).
		_disc(g, Vector2(1150, 620), 52, Color("fffbea"), 6.0)
		_disc(g, Vector2(1150, 620) + Vector2(0, 30) * _part(t, 0.3, 0.5), 11, RED, 4.0), 3.2, 0.0)
	_text("+ EFEITO NA BRANCA", 40, YELLOW, Vector2(W / 2 + 230, 660), 1.4)
	await _at(13.0 + 3.2 * 0.62)
	_sfx("pocket", 0.8)

func _scene_roguelite() -> void:
	_bg(Color("3c096c"))
	_text("ROGUELITE", 92, CREAM, Vector2(W / 2, 90), 0.1)
	_text("O REI DA MESA", 40, Color("ff4d4d"), Vector2(W / 2, 170), 0.4)
	var cards := [["GIZ\nEXPLOSIVO", Color("ff7b00")], ["CAÇAPA\nMAGNÉTICA", Color("4cc9f0")], ["OLHO DE\nÁGUIA", Color("70e000")]]
	for i in cards.size():
		var card := Glyph.new()
		var color: Color = cards[i][1]
		var label: String = cards[i][0]
		card.size = Vector2(250, 330)
		card.position = Vector2(W / 2 - 400 + i * 290, 240)
		card.pivot_offset = card.size / 2.0
		card.fn = func(g: Control, _t: float):
			_box(g, Rect2(Vector2.ZERO, g.size), CREAM, 22, 7)
			_box(g, Rect2(18, 18, g.size.x - 36, 150), color, 14, 5)
			_disc(g, Vector2(g.size.x / 2, 93), 42, Color("1b1622"), 5.0)
			g.draw_multiline_string(font, Vector2(0, 225), label, HORIZONTAL_ALIGNMENT_CENTER, g.size.x, 34, -1, INK)
		card.scale = Vector2(0, 1)
		stage.add_child(card)
		var tw := card.create_tween()
		tw.tween_interval(0.6 + i * 0.35)
		tw.tween_callback(_sfx.bind("cue", 0.5))
		tw.tween_property(card, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(card, "rotation", deg_to_rad(-4 + i * 4), 0.2)
	_text("PERKS  •  DUELOS  •  CHEFES", 36, YELLOW, Vector2(W / 2, 650), 1.9)

func _scene_money() -> void:
	_bg(YELLOW)
	var title := _text("APOSTE", 84, CREAM, Vector2(380, 150), 0.1)
	var money := _text("R$ 0", 120, Color("70e000"), Vector2(380, 330), 0.3)
	var count := money.create_tween()
	count.tween_interval(0.5)
	count.tween_method(func(v: int): money.text = "R$ %d" % v, 0, 100, 0.9)
	count.tween_callback(_sfx.bind("clink", 0.7))
	_glyph(func(g: Control, t: float):
		# Garrafa balançando como quem já tomou umas.
		g.draw_set_transform(Vector2(940, 400), sin(t * TAU * 2.0) * 0.18, Vector2.ONE)
		_box(g, Rect2(-55, -60, 110, 220), Color("7f4f24"), 26, 7)
		_box(g, Rect2(-22, -170, 44, 120), Color("7f4f24"), 12, 7)
		_box(g, Rect2(-58, 0, 116, 80), Color("ffd60a"), 8, 6)
		_box(g, Rect2(-26, -190, 52, 26), RED, 8, 5)
		g.draw_set_transform(Vector2.ZERO), 1.6, 0.0, true)
	_text("BEBA (R$ 10)", 44, CREAM, Vector2(940, 640), 0.9)
	var drunk := _text("QUANTO MAIS BEBE,\nPIOR A MIRA", 54, RED, Vector2(380, 540), 1.6)
	var wobble := drunk.create_tween().set_loops()
	wobble.tween_property(drunk, "rotation", 0.06, 0.4).set_trans(Tween.TRANS_SINE)
	wobble.tween_property(drunk, "rotation", -0.06, 0.4).set_trans(Tween.TRANS_SINE)
	title.rotation = -0.05

func _scene_multiplayer() -> void:
	_bg(Color("3a86ff"))
	_text("MULTIJOGADOR", 84, CREAM, Vector2(W / 2, 90), 0.1)
	_glyph(func(g: Control, t: float):
		for x in [300.0, 980.0]:
			_box(g, Rect2(x - 80, 230, 160, 290), Color("1b1622"), 24, 7)
			_box(g, Rect2(x - 62, 258, 124, 220), Color("0e7d45"), 8, 4)
			_disc(g, Vector2(x, 360), 16, Color("fffbea"), 3.0)
		# Ondas de Wi-Fi indo de um celular ao outro.
		for i in 3:
			var k := fposmod(t * 2.0 - i * 0.33, 1.0)
			var c := Color(1, 1, 1, 1.0 - k)
			g.draw_arc(Vector2(640, 470), 60 + k * 160.0, PI * 1.15, PI * 1.85, 40, c, 12.0, true), 1.7, 0.0, true)
	_text("MESMA WI-FI OU CÓDIGO DE SALA", 40, YELLOW, Vector2(W / 2, 600), 0.5)
	var code := _text("", 64, CREAM, Vector2(W / 2, 330), 0.3)
	var typing := code.create_tween()
	typing.tween_interval(0.8)
	for i in range(1, 9):
		typing.tween_callback(func():
			code.text = "4YL-7L2K".substr(0, i)
			_sfx("clack", 0.2))
		typing.tween_interval(0.12)

func _scene_controller() -> void:
	_bg(RED)
	_text("SUPORTE A CONTROLE", 84, CREAM, Vector2(W / 2, 100), 0.1)
	_glyph(func(g: Control, t: float):
		var c := Vector2(W / 2, 400)
		_disc(g, c + Vector2(-190, 40), 110, Color("2b2d42"), 8.0)
		_disc(g, c + Vector2(190, 40), 110, Color("2b2d42"), 8.0)
		_box(g, Rect2(c.x - 230, c.y - 110, 460, 200), Color("2b2d42"), 70, 8)
		g.draw_rect(Rect2(c.x - 200, c.y - 60, 400, 150), Color("2b2d42"))
		var wiggle := Vector2(cos(t * TAU * 2.0), sin(t * TAU * 2.0)) * 12.0
		_disc(g, c + Vector2(-95, 60) + wiggle, 34, Color("8d99ae"), 6.0)
		_disc(g, c + Vector2(95, 60) - wiggle, 34, Color("8d99ae"), 6.0)
		var buttons := [[Vector2(180, -60), YELLOW], [Vector2(230, -10), RED], [Vector2(130, -10), Color("4cc9f0")], [Vector2(180, 40), Color("70e000")]]
		for i in buttons.size():
			var pulse := 1.0 + 0.25 * maxf(0.0, sin(t * TAU * 2.0 - i * 1.4))
			_disc(g, c + buttons[i][0], 20 * pulse, buttons[i][1], 4.0)
		for d in [Vector2(-180, -60), Vector2(-180, 40), Vector2(-230, -10), Vector2(-130, -10)]:
			_box(g, Rect2(c + d - Vector2(18, 18), Vector2(36, 36)), Color("8d99ae"), 6, 4), 1.4, 0.0, true)
	_text("JOGUE DO SOFÁ", 40, YELLOW, Vector2(W / 2, 640), 0.6)

func _scene_radiola() -> void:
	_bg(PURPLE)
	_text("EM BREVE", 52, YELLOW, Vector2(W / 2, 80), 0.1)
	_text("SUA PLAYLIST DO SPOTIFY\nNA RADIOLA DO BAR", 58, CREAM, Vector2(W / 2, 560), 0.5)
	_glyph(func(g: Control, t: float):
		var c := Vector2(W / 2, 300)
		_box(g, Rect2(c.x - 230, c.y - 110, 460, 220), Color("9c5a2b"), 26, 8)
		var beat := 1.0 + 0.12 * pow(1.0 - fmod(t * 4.0, 1.0), 3.0)
		for x in [-130.0, 130.0]:
			_disc(g, c + Vector2(x, 10), 70 * beat, Color("2b1a10"), 6.0)
			_disc(g, c + Vector2(x, 10), 26 * beat, Color("6f3b18"), 4.0)
		_box(g, Rect2(c.x - 40, c.y - 70, 80, 120), Color("ffd60a"), 10, 5)
		# Notas musicais subindo.
		for i in 4:
			var k := fposmod(t * 1.5 + i * 0.25, 1.0)
			var p := c + Vector2(-260 + i * 170, -140 - k * 120)
			var a := 1.0 - k
			g.draw_circle(p, 14, Color(CREAM, a))
			g.draw_line(p + Vector2(12, 0), p + Vector2(12, -46), Color(CREAM, a), 5.0), 2.0, 0.0, true)
	_text("integração em desenvolvimento", 26, Color("e0aaff"), Vector2(W / 2, 680), 1.0)

func _scene_platforms() -> void:
	_bg(Color("fb8500"))
	_text("PARA PC E MOBILE", 84, CREAM, Vector2(W / 2, 100), 0.1)
	var pc := Glyph.new()
	pc.size = Vector2(W, H)
	pc.fn = func(g: Control, _t: float):
		_box(g, Rect2(300, 230, 400, 260), Color("1b1622"), 18, 8)
		_box(g, Rect2(322, 252, 356, 200), Color("0e7d45"), 6, 4)
		_box(g, Rect2(470, 490, 60, 50), Color("1b1622"), 4, 6)
		_box(g, Rect2(400, 535, 200, 24), Color("1b1622"), 10, 6)
		_box(g, Rect2(820, 250, 160, 300), Color("1b1622"), 26, 8)
		_box(g, Rect2(838, 280, 124, 230), Color("0e7d45"), 8, 4)
		_disc(g, Vector2(500, 352), 22, Color("1b1622"), 3.0)
		_disc(g, Vector2(900, 395), 16, Color("1b1622"), 3.0)
	pc.pivot_offset = Vector2(W / 2, H / 2)
	pc.scale = Vector2.ZERO
	stage.add_child(pc)
	pc.create_tween().tween_property(pc, "scale", Vector2.ONE, 0.45).set_delay(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_text("PC", 52, CREAM, Vector2(500, 630), 0.7)
	_text("MOBILE", 52, CREAM, Vector2(900, 630), 0.9)

func _scene_end() -> void:
	_bg(DEEP)
	var center := CenterContainer.new()
	stage.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)
	var icon_img := Image.new()
	icon_img.load_svg_from_string(FileAccess.get_file_as_string("res://icon.svg"), 0.42)
	var icon := TextureRect.new()
	icon.texture = ImageTexture.create_from_image(icon_img)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	var logo_img := Image.load_from_file(LOGO)
	logo_img.resize(330, roundi(330.0 * logo_img.get_height() / logo_img.get_width()), Image.INTERPOLATE_LANCZOS)
	var logo := TextureRect.new()
	logo.texture = ImageTexture.create_from_image(logo_img)
	logo.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	var items := [[icon, 0.3], [_end_label("SINUCA DO ZÉ", 96, CREAM), 0.8],
		[_end_label("EM DESENVOLVIMENTO", 34, Color("e0aaff")), 1.8], [logo, 2.4],
		[_end_label("2027", 92, Color("ffd60a")), 3.6]]
	for item in items:
		var node: Control = item[0]
		node.modulate.a = 0.0
		box.add_child(node)
		var tw := node.create_tween()
		tw.tween_interval(item[1])
		tw.tween_property(node, "modulate:a", 1.0, 0.45)
	_sfx("rack", 0.6)
	await _at(48.5 + 3.6)
	_sfx("pocket", 1.0) # "2027" entra com a bola caindo na caçapa

func _end_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", maxi(8, size / 4))
	l.add_theme_color_override("font_outline_color", INK)
	return l
