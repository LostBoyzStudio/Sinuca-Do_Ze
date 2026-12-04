extends RefCounted
## Kit visual do jogo: cores, fontes e peças prontas (botão, cartão, ficha, ícones desenhados).
## Toda tela e janela monta a interface com estas peças, então o jogo inteiro fala a mesma "língua":
## cartum de boteco — contorno preto grosso, sombra dura, amarelo-cerveja, vermelho de placa, verde de pano.

const INK := Color("1d1020")
const CREAM := Color("fff1d0")
const PAPER := Color("fffbea")
const LIGHT := Color("fff3c4") ## Texto claro (sobre fundo escuro).
const YELLOW := Color("ffb703")
const ORANGE := Color("fb8500")
const RED := Color("ef233c")
const RED_DARK := Color("9b2226")
const FELT := Color("13a34a")
const FELT_DARK := Color("0b6e31")
const WOOD := Color("7f4f24")
const WOOD_DARK := Color("4a2c14")
const BLUE := Color("1b5fe6")
const PURPLE := Color("8e2de2")
const SKY := Color("4cc9f0")
const GRAY := Color("adb5bd")
const SHADE := Color(0.114, 0.063, 0.125, 0.82) ## INK translúcido: fichas e barras sobre o 3D.
## Cores das bolas (iguais às da mesa em view.gd): índice = número da bola (lisas 1-8; listradas repetem).
const BALL := [Color("fffbea"), Color("ffc300"), Color("1b5fe6"), Color("ef233c"), Color("8e2de2"),
	Color("ff7b00"), Color("13a34a"), Color("9b2226"), Color("161616")]

static var _display: Font

## Fonte de letreiro (Lilita One, licença OFL em fonts/). Se faltar, usa a fonte padrão do Godot.
static func display() -> Font:
	if _display == null:
		var path := "res://fonts/LilitaOne-Regular.ttf"
		if ResourceLoader.exists(path):
			var f: FontFile = load(path)
			f.fallbacks = [ThemeDB.fallback_font] # símbolos que a Lilita não tem (•, ✓) vêm da padrão
			_display = f
		else:
			_display = ThemeDB.fallback_font
	return _display

# ---------- Estilos ----------

## A "bolha" de cartum: cor chapada, contorno preto e sombra dura embaixo.
static func box(color: Color, radius := 16, border := 4, shadow := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_border_width_all(border)
	s.border_color = INK
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, shadow)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

## Pinta um botão inteiro (normal, passando o mouse, apertado, desligado) a partir de uma cor.
## Apertado: a sombra encolhe e o texto desce, parece que o botão afundou.
static func paint(b: Control, color: Color, radius := 16) -> void:
	b.add_theme_stylebox_override("normal", box(color, radius))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.18), radius, 4, 6))
	var pressed := box(color.darkened(0.12), radius, 4, 1)
	pressed.content_margin_top += 3
	pressed.content_margin_bottom -= 3
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("disabled", box(color.lerp(Color("6c757d"), 0.65), radius, 4, 1))
	var dark := color.get_luminance() < 0.45
	var ink := LIGHT if dark else INK
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color(LIGHT if dark else INK, 0.55))
	# Texto claro ganha contorno preto, igual letreiro.
	b.add_theme_color_override("font_outline_color", INK)
	b.add_theme_constant_override("outline_size", 8 if dark else 0)

# ---------- Peças ----------

## Botão de cartum. id vira o nome do nó: com ele a tela sabe devolver o foco do controle
## ao mesmo botão depois de se redesenhar (ex.: apertar "+5" várias vezes seguidas).
static func button(parent: Node, text: String, action: Callable, color := YELLOW, font_size := 26, id := "") -> Button:
	var b := Button.new()
	b.text = text
	b.name = _node_name(id if id != "" else text)
	b.custom_minimum_size = Vector2(64, 58)
	b.add_theme_font_override("font", display())
	b.add_theme_font_size_override("font_size", font_size)
	paint(b, color)
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	return b

## Botão só com ícone (voltar, ±, play...). Quadrado.
static func icon_button(parent: Node, kind: String, action: Callable, color := YELLOW, side := 64, id := "") -> Button:
	var b := button(parent, "", action, color, 20, id if id != "" else "icon_" + kind)
	b.custom_minimum_size = Vector2(side, side)
	var ico := icon(b, kind, side * 0.62)
	ico.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	return b

static func text(parent: Node, value: String, size := 24, color := INK, letreiro := false, outline := 0) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if letreiro:
		l.add_theme_font_override("font", display())
	if outline > 0:
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

## Título de letreiro: amarelo com contorno grosso.
static func headline(parent: Node, value: String, size := 44, color := YELLOW) -> Label:
	return text(parent, value, size, color, true, maxi(8, size / 4))

static func panel(parent: Node, color := CREAM, radius := 20, margin := 18) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(color, radius, 4, 6)
	s.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", s)
	parent.add_child(p)
	return p

static func vbox(parent: Node, gap := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	parent.add_child(v)
	return v

static func hbox(parent: Node, gap := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	parent.add_child(h)
	return h

static func spacer(parent: Node, vertical := true) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if vertical:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c

## Ficha de dinheiro/cerveja/giz: pílula escura com ícone e valor (fica em cima do 3D).
static func chip(parent: Node, kind: String, value: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(SHADE, 30, 3, 0)
	s.content_margin_left = 8
	s.content_margin_right = 18
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	var row := hbox(p, 8)
	icon(row, kind, 34)
	var l := text(row, value, 24, LIGHT, true, 6)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return p

## Cartão clicável (modo de jogo, bot, perk, sala...): o cartão inteiro é um botão
## e o conteúdo vai num VBox por cima que não rouba o toque. Devolve [botão, conteúdo].
static func card(parent: Node, action: Callable, color := CREAM, min_size := Vector2(240, 300), id := "") -> Array:
	var b := Button.new()
	b.name = _node_name(id) if id != "" else "card"
	b.custom_minimum_size = min_size
	b.add_theme_stylebox_override("normal", box(color, 24, 5, 7))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.25), 24, 5, 10))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.08), 24, 5, 2))
	b.add_theme_stylebox_override("hover_pressed", box(color.darkened(0.08), 24, 5, 2))
	b.add_theme_stylebox_override("disabled", box(color.lerp(Color("6c757d"), 0.5), 24, 5, 2))
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	var v := vbox(m, 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Button não é container: sozinho ele não cresce com o conteúdo, e texto grande vazaria do cartão.
	# Então o cartão acompanha o mínimo do conteúdo (sem nunca ficar menor que min_size).
	var fit := func():
		var need := m.get_combined_minimum_size()
		b.custom_minimum_size = Vector2(maxf(min_size.x, need.x), maxf(min_size.y, need.y))
	m.minimum_size_changed.connect(fit)
	fit.call()
	return [b, v]

## Faixa colorida dentro do cartão (cabeçalho com ícone grande).
static func banner(parent: Node, color: Color, height := 120.0) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(color, 16, 4, 0)
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.y = height
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

static func icon(parent: Node, kind: String, side := 48.0, color := Color.TRANSPARENT, num := -1) -> Icon:
	var i := Icon.new()
	i.kind = kind
	i.tint = color
	i.num = num
	i.custom_minimum_size = Vector2(side, side)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(i)
	return i

## Barra deslizante de cartum (volume etc.). on_change recebe 0..1.
static func slider(parent: Node, value: float, on_change: Callable, id := "slider") -> HSlider:
	var s := HSlider.new()
	s.name = _node_name(id)
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(260, 48)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := box(WOOD_DARK, 10, 3, 0)
	track.content_margin_top = 7
	track.content_margin_bottom = 7
	s.add_theme_stylebox_override("slider", track)
	var fill := box(YELLOW, 10, 3, 0)
	fill.content_margin_top = 7
	fill.content_margin_bottom = 7
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	s.add_theme_icon_override("grabber", _knob(Color("fffbea")))
	s.add_theme_icon_override("grabber_highlight", _knob(Color("ffd166")))
	s.value_changed.connect(on_change)
	parent.add_child(s)
	return s

static var _knobs := {}

## Pegador redondo da barra (uma bolinha com contorno), desenhado em pixels uma vez só.
static func _knob(color: Color) -> Texture2D:
	if _knobs.has(color):
		return _knobs[color]
	var n := 40
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var col := Color.TRANSPARENT
			if d <= 19.0:
				col = INK
			if d <= 15.0:
				col = color
			# meio pixel de borda suave
			if d > 19.0 and d < 20.0:
				col = Color(INK, 20.0 - d)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_knobs[color] = tex
	return tex

static func _node_name(raw: String) -> String:
	var clean := raw.validate_node_name().replace(" ", "_").replace("%", "pct")
	return clean if clean != "" else "item"

# ---------- Ícones desenhados ----------

## Ícone vetorial de cartum. Desenha num quadrado de -50..50 (escalado para o tamanho real),
## então cada ícone é só um punhado de formas com contorno preto.
class Icon extends Control:
	var kind := "ball8"
	var tint := Color.TRANSPARENT ## Cor principal (algumas peças usam).
	var num := -1 ## Número da bola (ícone "ball").
	var spin := 0.0 ## Disco girando (ícone "vinyl").

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := minf(size.x, size.y) / 100.0
		draw_set_transform(size * 0.5, 0.0, Vector2(s, s))
		match kind:
			"ball8": _ball(Vector2.ZERO, 40, 8)
			"ball": _ball(Vector2.ZERO, 40, num)
			"crown": _crown(Vector2(0, 6), 1.0)
			"duo":
				_ball(Vector2(-16, 8), 30, 9)
				_ball(Vector2(18, -6), 30, 3)
			"cue": _cue()
			"chalk": _chalk()
			"note": _note()
			"gear": _gear()
			"beer": _beer()
			"exit": _exit()
			"back": _arrow(-1)
			"next": _next()
			"play": _poly([Vector2(-18, -26), Vector2(28, 0), Vector2(-18, 26)], _c(Color("70e000")))
			"pause":
				_rect(Rect2(-24, -26, 16, 52), _c(YELLOW_C))
				_rect(Rect2(8, -26, 16, 52), _c(YELLOW_C))
			"power": _power()
			"cash": _cash()
			"heart": _heart(Vector2.ZERO, 1.0, _c(Color("ef233c")))
			"wifi": _wifi()
			"plus": _plus()
			"key": _key()
			"star": _star(Vector2.ZERO, 40, _c(Color("ffd60a")))
			"star_off": _star(Vector2.ZERO, 40, Color("5c4b51"))
			"lock": _lock()
			"bar": _bar()
			"camera": _camera()
			"screen": _screen()
			"vinyl": _vinyl()
			"wrench": _wrench()
			"sun": _sun()
			"palm": _palm()
			"fire": _fire()
			"moon": _moon()
			"coco": _coco()
			"level": _level()
			"boot": _boot()
		draw_set_transform(Vector2.ZERO)

	func _sun() -> void:
		var col := _c(Color("ffd60a"))
		for i in 8:
			var a := TAU * i / 8.0
			draw_line(Vector2(cos(a), sin(a)) * 26, Vector2(cos(a), sin(a)) * 44, INK_C, 13, true)
			draw_line(Vector2(cos(a), sin(a)) * 27, Vector2(cos(a), sin(a)) * 42, Color("ff9f1c"), 6, true)
		_disc(Vector2.ZERO, 24, col)

	func _palm() -> void:
		draw_line(Vector2(-6, 44), Vector2(4, -14), INK_C, 16, true)
		draw_line(Vector2(-6, 42), Vector2(4, -14), Color("a0703e"), 8, true)
		for a in [-2.6, -1.9, -1.2, -0.5, 0.2]:
			var tip := Vector2(4, -14) + Vector2(cos(a), sin(a) * 0.7) * 40 + Vector2(0, 14)
			draw_line(Vector2(4, -14), tip, INK_C, 14, true)
			draw_line(Vector2(4, -14), tip, _c(Color("38b000")), 7, true)
		_disc(Vector2(-2, -6), 7, Color("6b3e1f"), 3.0)
		_disc(Vector2(10, -6), 7, Color("6b3e1f"), 3.0)

	func _fire() -> void:
		draw_line(Vector2(-30, 38), Vector2(30, 26), INK_C, 14, true)
		draw_line(Vector2(-30, 26), Vector2(30, 38), INK_C, 14, true)
		draw_line(Vector2(-30, 38), Vector2(30, 26), Color("8a5a2b"), 7, true)
		draw_line(Vector2(-30, 26), Vector2(30, 38), Color("8a5a2b"), 7, true)
		_poly([Vector2(-24, 26), Vector2(-20, -6), Vector2(-8, 4), Vector2(0, -40), Vector2(10, 0), Vector2(20, -12), Vector2(24, 26)], _c(Color("ff7b00")))
		_poly([Vector2(-10, 26), Vector2(-6, 6), Vector2(0, -14), Vector2(8, 8), Vector2(10, 26)], Color("ffd60a"), 4.0)

	func _moon() -> void:
		_disc(Vector2.ZERO, 38, _c(Color("dee2e6")))
		for c in [[Vector2(-12, -10), 9.0], [Vector2(14, 8), 12.0], [Vector2(-6, 20), 6.0]]:
			draw_circle(c[0], c[1], Color("adb5bd"), true, -1.0, true)
			draw_arc(c[0], c[1], 0, TAU, 20, INK_C, 3, true)

	func _coco() -> void:
		_disc(Vector2(0, 8), 32, _c(Color("6b3e1f")))
		draw_circle(Vector2(0, -2), 18, Color("fffbea"), true, -1.0, true)
		draw_line(Vector2(6, -6), Vector2(24, -44), INK_C, 11, true)
		draw_line(Vector2(6, -6), Vector2(24, -44), Color("ff4dd8"), 5, true)

	func _level() -> void:
		_rect(Rect2(-44, -14, 88, 28), _c(Color("ffd60a")))
		_rect(Rect2(-18, -8, 36, 16), Color("b9fbc0"), 4.0)
		_disc(Vector2(4, 0), 5, Color("fffbea"), 3.0)

	func _boot() -> void:
		_poly([Vector2(-22, -36), Vector2(10, -36), Vector2(12, 14), Vector2(38, 18), Vector2(38, 36), Vector2(-24, 36)], _c(Color("dee2e6")))
		_rect(Rect2(-24, 26, 62, 10), Color("6c757d"), 4.0)
		_rect(Rect2(-22, -36, 32, 10), Color("1b5fe6"), 4.0)

	const YELLOW_C := Color("ffb703")
	const INK_C := Color("1d1020")

	func _c(fallback: Color) -> Color:
		return tint if tint.a > 0.0 else fallback

	func _disc(c: Vector2, r: float, color: Color, line := 5.0) -> void:
		draw_circle(c, r + line, INK_C, true, -1.0, true)
		draw_circle(c, r, color, true, -1.0, true)

	func _poly(points: Array, color: Color, line := 5.0) -> void:
		var p := PackedVector2Array(points)
		draw_colored_polygon(p, color)
		p.append(p[0])
		draw_polyline(p, INK_C, line, true)

	func _rect(r: Rect2, color: Color, line := 5.0) -> void:
		_poly([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], color, line)

	## Bola de sinuca: listradas (9-15) têm faixa branca em volta da cor.
	func _ball(c: Vector2, r: float, n: int) -> void:
		var striped := n >= 9
		var color: Color = BALL_C[n - 8 if striped else clampi(n, 0, 8)]
		_disc(c, r, Color("fffbea") if striped else color)
		if striped:
			var h := r * 0.55
			var a := asin(h / r)
			var band := PackedVector2Array()
			for i in 13:
				var t := lerpf(-a, a, i / 12.0)
				band.append(c + Vector2(cos(t), sin(t)) * r)
			for i in 13:
				var t := lerpf(PI - a, PI + a, i / 12.0)
				band.append(c + Vector2(cos(t), sin(t)) * r)
			draw_colored_polygon(band, color)
		if n > 0:
			draw_circle(c + Vector2(-2, -2), r * 0.42, Color("fffbea"), true, -1.0, true)
			var font := get_theme_default_font()
			var fs := int(r * 0.62)
			var label := str(n)
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-2 - w * 0.5, -2 + fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK_C)
		draw_circle(c + Vector2(-r * 0.45, -r * 0.5), r * 0.16, Color(1, 1, 1, 0.75), true, -1.0, true)

	const BALL_C := [Color("fffbea"), Color("ffc300"), Color("1b5fe6"), Color("ef233c"), Color("8e2de2"),
		Color("ff7b00"), Color("13a34a"), Color("9b2226"), Color("161616")]

	func _crown(c: Vector2, k: float) -> void:
		var pts := [Vector2(-38, 22), Vector2(-42, -22), Vector2(-18, 0), Vector2(0, -32), Vector2(18, 0),
			Vector2(42, -22), Vector2(38, 22)]
		_poly(pts.map(func(p): return c + p * k), _c(Color("ffd60a")))
		for tip in [Vector2(-42, -22), Vector2(0, -32), Vector2(42, -22)]:
			_disc(c + tip * k, 6 * k, Color("ef233c"), 3.0)
		_rect(Rect2(c + Vector2(-38, 12) * k, Vector2(76, 10) * k), Color("ff9f1c"), 4.0)

	func _cue() -> void:
		var a := Vector2(-40, 40)
		var b := Vector2(36, -36)
		draw_line(a, b, INK_C, 18, true)
		draw_line(a, a.lerp(b, 0.45), _c(Color("7f4f24")), 10, true) # cabo: pega a cor da raridade
		draw_line(a.lerp(b, 0.45), b, Color("e9c46a"), 10, true)
		draw_line(b.lerp(a, 0.08), b, Color("3a86ff"), 10, true)
		_disc(Vector2(26, 26), 14, Color("fffbea"), 4.0)

	func _chalk() -> void:
		var blue := _c(Color("3a86ff"))
		_poly([Vector2(-30, -14), Vector2(0, -30), Vector2(30, -14), Vector2(0, 2)], blue.lightened(0.35))
		_poly([Vector2(-30, -14), Vector2(0, 2), Vector2(0, 34), Vector2(-30, 18)], blue)
		_poly([Vector2(0, 2), Vector2(30, -14), Vector2(30, 18), Vector2(0, 34)], blue.darkened(0.25))
		draw_circle(Vector2(0, -14), 7, blue.darkened(0.4), true, -1.0, true)

	func _note() -> void:
		var col := _c(YELLOW_C)
		_poly([Vector2(-16, -30), Vector2(30, -40), Vector2(30, -26), Vector2(-16, -16)], col, 4.0)
		draw_line(Vector2(-16, -30), Vector2(-16, 24), INK_C, 10, true)
		draw_line(Vector2(30, -40), Vector2(30, 14), INK_C, 10, true)
		_disc(Vector2(-26, 26), 12, col, 4.0)
		_disc(Vector2(20, 16), 12, col, 4.0)

	func _gear() -> void:
		var pts := []
		for i in 32:
			var t := TAU * i / 32.0
			var r := 40.0 if (i / 2) % 2 == 0 else 30.0
			pts.append(Vector2(cos(t), sin(t)) * r)
		_poly(pts, _c(Color("adb5bd")))
		_disc(Vector2.ZERO, 12, Color("4a2c14"), 4.0)

	func _beer() -> void:
		draw_arc(Vector2(24, 4), 15, -PI * 0.5, PI * 0.5, 16, INK_C, 13, true)
		draw_arc(Vector2(24, 4), 15, -PI * 0.5, PI * 0.5, 16, Color("fff3c4"), 5, true)
		_rect(Rect2(-28, -24, 52, 62), _c(Color("ffb703")))
		for x in [-14, 0, 12]:
			draw_line(Vector2(x, -12), Vector2(x, 28), Color(1, 1, 1, 0.45), 4, true)
		for p in [Vector2(-20, -28), Vector2(-4, -32), Vector2(14, -28)]:
			_disc(p, 11, Color("fffbea"), 4.0)
		draw_rect(Rect2(-26, -28, 48, 8), Color("fffbea"))

	func _exit() -> void:
		_rect(Rect2(-34, -40, 44, 80), _c(Color("7f4f24")))
		draw_circle(Vector2(2, 2), 4, YELLOW_C, true, -1.0, true)
		_arrow(1, Vector2(16, 0), 0.6)

	func _arrow(dir: int, at := Vector2.ZERO, k := 1.0) -> void:
		var pts := [Vector2(-34, 0), Vector2(-4, -30), Vector2(-4, -12), Vector2(34, -12),
			Vector2(34, 12), Vector2(-4, 12), Vector2(-4, 30)]
		_poly(pts.map(func(p): return at + Vector2(p.x * -dir, p.y) * k), _c(Color("fffbea")))

	func _next() -> void:
		var col := _c(Color("fffbea"))
		_poly([Vector2(-34, -26), Vector2(4, 0), Vector2(-34, 26)], col)
		_poly([Vector2(-2, -26), Vector2(36, 0), Vector2(-2, 26)], col)

	func _power() -> void:
		var col := _c(Color("ef233c"))
		draw_arc(Vector2(0, 4), 30, -PI * 0.32, PI * 1.32, 32, INK_C, 18, true)
		draw_arc(Vector2(0, 4), 30, -PI * 0.32, PI * 1.32, 32, col, 9, true)
		draw_line(Vector2(0, -38), Vector2(0, 4), INK_C, 18, true)
		draw_line(Vector2(0, -36), Vector2(0, 2), col, 9, true)

	func _cash() -> void:
		_rect(Rect2(-42, -26, 84, 52), _c(Color("70e000")))
		_disc(Vector2.ZERO, 16, Color("38b000"), 4.0)
		var font := get_theme_default_font()
		draw_string(font, Vector2(-8, 10), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK_C)

	func _heart(c: Vector2, k: float, col: Color) -> void:
		var pts := []
		for i in 40:
			var t := TAU * i / 40.0
			# coração paramétrico clássico
			var x := 16.0 * pow(sin(t), 3)
			var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
			pts.append(c + Vector2(x, y) * 2.4 * k)
		_poly(pts, col)

	func _wifi() -> void:
		var col := _c(Color("4cc9f0"))
		for r in [14.0, 30.0, 46.0]:
			draw_arc(Vector2(0, 30), r, -PI * 0.78, -PI * 0.22, 20, INK_C, 14, true)
			draw_arc(Vector2(0, 30), r, -PI * 0.78, -PI * 0.22, 20, col, 6, true)
		_disc(Vector2(0, 30), 6, col, 4.0)

	func _plus() -> void:
		_disc(Vector2.ZERO, 38, _c(Color("70e000")))
		_rect(Rect2(-6, -24, 12, 48), Color("fffbea"), 4.0)
		_rect(Rect2(-24, -6, 48, 12), Color("fffbea"), 4.0)
		draw_rect(Rect2(-4, -4, 8, 8), Color("fffbea"))

	func _key() -> void:
		var col := _c(Color("ffd60a"))
		_rect(Rect2(-6, -6, 46, 12), col)
		_rect(Rect2(24, 4, 8, 14), col, 4.0)
		_rect(Rect2(34, 4, 6, 10), col, 4.0)
		_disc(Vector2(-20, 0), 20, col)
		draw_circle(Vector2(-20, 0), 7, INK_C, true, -1.0, true)

	func _star(c: Vector2, r: float, col: Color) -> void:
		var pts := []
		for i in 10:
			var t := -PI * 0.5 + TAU * i / 10.0
			pts.append(c + Vector2(cos(t), sin(t)) * (r if i % 2 == 0 else r * 0.45))
		_poly(pts, col)

	func _lock() -> void:
		draw_arc(Vector2(0, -8), 18, PI, TAU, 16, INK_C, 16, true)
		draw_arc(Vector2(0, -8), 18, PI, TAU, 16, Color("adb5bd"), 7, true)
		_rect(Rect2(-28, -8, 56, 44), _c(Color("ffb703")))
		draw_circle(Vector2(0, 10), 6, INK_C, true, -1.0, true)

	## Garrafa de cerveja: o ícone do bar.
	func _bar() -> void:
		var glass := Color("7f4f24")
		_rect(Rect2(-18, -8, 36, 52), glass)
		_poly([Vector2(-18, -8), Vector2(-7, -28), Vector2(7, -28), Vector2(18, -8)], glass)
		_rect(Rect2(-7, -42, 14, 16), glass)
		_rect(Rect2(-9, -48, 18, 8), Color("c1121f"), 4.0)
		_rect(Rect2(-18, 6, 36, 20), _c(Color("ffd60a")), 4.0)

	func _camera() -> void:
		_rect(Rect2(-40, -22, 80, 54), _c(Color("adb5bd")))
		_rect(Rect2(-18, -34, 30, 14), Color("6c757d"), 4.0)
		_disc(Vector2(0, 5), 17, Color("1d3557"))
		draw_circle(Vector2(-5, 0), 5, Color(1, 1, 1, 0.8), true, -1.0, true)

	func _screen() -> void:
		_rect(Rect2(-42, -32, 84, 56), Color("1d3557"))
		_rect(Rect2(-14, 28, 28, 10), _c(Color("adb5bd")), 4.0)
		for corner in [Vector2(-30, -20), Vector2(30, -20), Vector2(-30, 12), Vector2(30, 12)]:
			draw_line(corner, corner * 0.6, Color("fff3c4"), 5, true)

	func _wrench() -> void:
		var col := _c(Color("adb5bd"))
		draw_line(Vector2(-30, 30), Vector2(14, -14), INK_C, 22, true)
		draw_line(Vector2(-30, 30), Vector2(14, -14), col, 12, true)
		_disc(Vector2(20, -20), 20, col)
		_rect(Rect2(18, -40, 16, 22), Color("1d1020"), 0.0)

	## Disco de vinil (gira com spin): sulcos, rótulo vermelho e um brilho que gira junto.
	func _vinyl() -> void:
		_disc(Vector2.ZERO, 46, Color("161616"), 4.0)
		for r in [40.0, 34.0, 28.0]:
			draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color("2b2b2b"), 2, true)
		draw_arc(Vector2.ZERO, 38, spin, spin + 0.7, 12, Color(1, 1, 1, 0.25), 6, true)
		draw_arc(Vector2.ZERO, 38, spin + PI, spin + PI + 0.7, 12, Color(1, 1, 1, 0.25), 6, true)
		_disc(Vector2.ZERO, 16, _c(Color("ef233c")), 3.0)
		draw_circle(Vector2(cos(spin), sin(spin)) * 9, 3, Color("ffd60a"), true, -1.0, true)
		draw_circle(Vector2.ZERO, 3, INK_C, true, -1.0, true)

## Disco girando (radiola): só um Icon "vinyl" que gira enquanto toca.
class Vinyl extends Icon:
	var playing := true

	func _init() -> void:
		super()
		kind = "vinyl"

	func _process(delta: float) -> void:
		if playing:
			spin = wrapf(spin + delta * 3.5, 0.0, TAU)
			queue_redraw()

## Bolinhas de nível (melhorias da Oficina): cheias até "value", vazias até "total".
class Pips extends Control:
	var value := 0
	var total := 3
	var color := Color("70e000")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 28)

	func _draw() -> void:
		var r := 10.0
		for i in total:
			var c := Vector2(14 + i * 28, size.y * 0.5)
			draw_circle(c, r + 3, Color("1d1020"), true, -1.0, true)
			draw_circle(c, r, color if i < value else Color("e5d9b6"), true, -1.0, true)

## Letreiro do jogo (tela inicial): placa vermelha inclinada com o nome em amarelo e uma bola 8.
class Sign extends Control:
	var title := "SINUCA DO ZÉ"
	var subtitle := "Sinuca de buteco"
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(360, 260)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var font: Font = load("res://scripts/ui_kit.gd").display()
		var ink := Color("1d1020")
		var c := size * 0.5
		# balança de leve, como placa pendurada
		draw_set_transform(c, deg_to_rad(-4.0 + sin(_t * 1.3) * 0.8), Vector2.ONE)
		var w := minf(size.x - 30.0, 520.0)
		var plate := Rect2(-w * 0.5, -90, w, 140)
		var shadow := plate
		shadow.position += Vector2(0, 10)
		draw_style_box(_plate(Color(0, 0, 0, 0.45), 0), shadow)
		draw_style_box(_plate(Color("ef233c"), 6), plate)
		draw_style_box(_plate(Color("9b2226"), 0), plate.grow(-16))
		# lâmpadas em volta (piscam em sequência, letreiro de bar)
		var bulbs := 14
		for i in bulbs:
			var x := lerpf(plate.position.x + 18, plate.end.x - 18, i / float(bulbs - 1))
			for y in [plate.position.y + 8.0, plate.end.y - 8.0]:
				var on := int(_t * 4.0 + i + (0 if y < 0 else 1)) % 3 != 0
				draw_circle(Vector2(x, y), 5, ink, true, -1.0, true)
				draw_circle(Vector2(x, y), 3.5, Color("fff3b0") if on else Color("9c6644"), true, -1.0, true)
		var fs := int(clampf(w / 7.2, 40.0, 70.0))
		var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pos := Vector2(-tw * 0.5, -20 + fs * 0.35)
		draw_string_outline(font, pos + Vector2(0, 5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, ink)
		draw_string_outline(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 14, ink)
		draw_string(font, pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("ffd60a"))
		# fita creme com o subtítulo
		var ss := 26
		var sw := font.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x + 40
		var ribbon := Rect2(-sw * 0.5, plate.end.y + 4, sw, 44)
		draw_style_box(_plate(Color("fff1d0"), 4, 10), ribbon)
		draw_string(font, Vector2(-sw * 0.5 + 20, ribbon.position.y + 31), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, ss, ink)
		# bola 8 encostada no canto da placa
		var b := Vector2(plate.end.x - 10, plate.position.y + 4)
		draw_circle(b, 34, ink, true, -1.0, true)
		draw_circle(b, 30, Color("161616"), true, -1.0, true)
		draw_circle(b + Vector2(-3, -3), 13, Color("fffbea"), true, -1.0, true)
		draw_string(font, b + Vector2(-9, 7), "8", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
		draw_circle(b + Vector2(-14, -16), 5, Color(1, 1, 1, 0.7), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)

	func _plate(color: Color, border: int, radius := 22) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = color
		s.set_corner_radius_all(radius)
		s.set_border_width_all(border)
		s.border_color = Color("1d1020")
		s.anti_aliasing = true
		return s

## Mapa da corrida do roguelite: os andares ligados por um caminho, agrupados por mundo
## (faixa com a cor e o nome do mundo por trás). Duelos ganham anel vermelho; chefes, coroa.
class FloorPath extends Control:
	var floors: Array = [] ## [{duel, boss, world}] em ordem; world = índice em worlds.
	var worlds: Array = [] ## [{name, color}] na ordem em que aparecem.

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(560, 210)

	func _point(i: int) -> Vector2:
		var x := lerpf(50.0, size.x - 50.0, i / float(maxi(floors.size() - 1, 1)))
		var y := size.y * 0.58 + (-1.0 if i % 2 == 0 else 1.0) * size.y * 0.1
		return Vector2(x, y)

	func _draw() -> void:
		var ink := Color("1d1020")
		var font: Font = load("res://scripts/ui_kit.gd").display()
		# Faixas dos mundos por trás do caminho: do primeiro ao último andar de cada mundo.
		for w in worlds.size():
			var first := -1
			var last := -1
			for i in floors.size():
				if floors[i].world == w:
					last = i
					if first < 0:
						first = i
			if first < 0:
				continue
			var a := _point(first)
			var b := _point(last)
			var band := Rect2(a.x - 44, 4, b.x - a.x + 88, size.y - 8)
			var box := StyleBoxFlat.new()
			box.bg_color = Color(worlds[w].color, 0.28)
			box.border_color = Color(worlds[w].color, 0.8)
			box.set_border_width_all(3)
			box.set_corner_radius_all(16)
			draw_style_box(box, band)
			var name: String = worlds[w].name.to_upper()
			var fs := 17
			var tw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at := Vector2(band.position.x + (band.size.x - tw) * 0.5, 28)
			draw_string_outline(font, at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, ink)
			draw_string(font, at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, worlds[w].color.lightened(0.45))
		var pts := PackedVector2Array()
		for i in floors.size():
			pts.append(_point(i))
		if pts.size() > 1:
			draw_polyline(pts, ink, 14, true)
			draw_polyline(pts, Color("e9c46a"), 6, true)
		for i in floors.size():
			var p := _point(i)
			var boss: bool = floors[i].boss
			var duel: bool = floors[i].duel
			var r := 27.0 if boss else 22.0
			var wi: int = floors[i].world
			var col: Color = worlds[wi].color if wi >= 0 and wi < worlds.size() else Color("13a34a")
			draw_circle(p, r + 5, ink, true, -1.0, true)
			if duel: # anel vermelho = duelo contra alguém do bar
				draw_circle(p, r + 1, Color("ef233c"), true, -1.0, true)
				draw_circle(p, r - 5, col, true, -1.0, true)
			else:
				draw_circle(p, r, col, true, -1.0, true)
			draw_circle(p + Vector2(-r * 0.35, -r * 0.4), r * 0.2, Color(1, 1, 1, 0.5), true, -1.0, true)
			var label := str(i + 1)
			var fs := 28 if boss else 24
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(font, p + Vector2(-w * 0.5, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, ink)
			draw_string(font, p + Vector2(-w * 0.5, fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff3c4"))
			if boss:
				_crown(p + Vector2(0, -r - 16))
			var tag := "CHEFE" if boss else ("DUELO" if duel else "DESAFIO")
			var ts := 15
			var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
			var ty := p.y + r + 22
			draw_string_outline(font, Vector2(p.x - tw * 0.5, ty), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, 6, ink)
			draw_string(font, Vector2(p.x - tw * 0.5, ty), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color("fff3c4"))

	func _crown(c: Vector2) -> void:
		var pts := PackedVector2Array([c + Vector2(-17, 9), c + Vector2(-19, -9), c + Vector2(-8, 0), c + Vector2(0, -14),
			c + Vector2(8, 0), c + Vector2(19, -9), c + Vector2(17, 9)])
		draw_colored_polygon(pts, Color("ffd60a"))
		pts.append(pts[0])
		draw_polyline(pts, Color("1d1020"), 4, true)
