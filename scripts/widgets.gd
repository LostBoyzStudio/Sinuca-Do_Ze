extends RefCounted
## Controles de toque estilo mesa de sinuca de celular. Funcionam igual com mouse.
## Cada um desenha a si mesmo em _draw() e conversa com o jogo só por sinais.

const INK := Color("1d1020")

## Barra de força: puxe o taco para baixo e solte para tacar. Voltar ao topo cancela.
class PowerBar extends Control:
	signal changed(power: float)
	signal released(power: float)
	var power := 0.0
	var _pulling := false

	func _init() -> void:
		custom_minimum_size = Vector2(84, 360)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pulling = true
				_set_from(event.position.y)
			elif _pulling:
				_pulling = false
				if power > 0.03:
					released.emit(power)
				power = 0.0
				changed.emit(power)
				queue_redraw()
			accept_event()
		elif event is InputEventMouseMotion and _pulling:
			_set_from(event.position.y)
			accept_event()

	## Só desenha (força vinda do gatilho do controle; quem taca é o main).
	func display(value: float) -> void:
		power = value
		queue_redraw()

	func _set_from(y: float) -> void:
		power = clampf((y - 30.0) / (size.y - 60.0), 0.0, 1.0)
		changed.emit(power)
		queue_redraw()

	func _draw() -> void:
		var slot := Rect2(Vector2(18, 10), Vector2(size.x - 36, size.y - 20))
		draw_style_box(_box(Color("3d2a1e")), slot)
		var fill := Rect2(slot.position + Vector2(6, 6), Vector2(slot.size.x - 12, (slot.size.y - 12) * power))
		draw_rect(fill, Color("70e000").lerp(Color("ef233c"), power))
		# O taco desce junto com a força (a ponta fica embaixo do dedo).
		var tip := slot.position.y + 40.0 + (slot.size.y - 56.0) * power
		var x := size.x * 0.5
		draw_line(Vector2(x, slot.position.y + 8.0), Vector2(x, tip), Color("e9c46a"), 10.0)
		draw_line(Vector2(x, tip - 6), Vector2(x, tip), Color("3a86ff"), 10.0)
		var font := get_theme_default_font()
		draw_string(font, Vector2(0, size.y + 4), "%d%%" % roundi(power * 100) if power > 0.0 else "PUXE",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color("fff3c4"))

	func _box(color: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = color
		s.set_border_width_all(4)
		s.border_color = INK
		s.set_corner_radius_all(14)
		return s

## Bola branca de efeito: um toque abre a bola grande para escolher onde o taco bate.
class SpinPad extends Control:
	signal changed(spin: Vector2)
	var spin := Vector2.ZERO
	var big := false
	var _corner: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(110, 110)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _ball() -> Array:
		var r := minf(size.x, size.y) * (0.3 if big else 0.45)
		return [size * 0.5, r]

	func _gui_input(event: InputEvent) -> void:
		var pressed: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
		var drag: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if not pressed and not drag:
			return
		accept_event()
		if not big:
			if pressed:
				open(true)
			return
		var ball := _ball()
		var rel: Vector2 = (event.position - ball[0]) / ball[1]
		if pressed and rel.length() > 1.25:
			open(false) # toque fora da bola fecha
			return
		spin = rel.limit_length(0.85)
		if spin.length() < 0.1:
			spin = Vector2.ZERO # perto do centro gruda no meio
		# Na tela o "+y" é para baixo; no jogo +y é bater em cima da bola.
		changed.emit(Vector2(spin.x, -spin.y))
		queue_redraw()

	func reset() -> void:
		spin = Vector2.ZERO
		queue_redraw()

	## Analógico do controle: empurra o ponto de batida (mesmo sentido da tela).
	func move_by(amount: Vector2) -> void:
		spin = (spin + amount).limit_length(0.85)
		changed.emit(Vector2(spin.x, -spin.y))
		queue_redraw()

	## Aberta, ocupa a tela toda; fechada, volta às âncoras do canto (que acompanham o tamanho da tela).
	func open(on: bool) -> void:
		if on == big:
			return
		big = on
		var sides := [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
		if on:
			_corner = []
			for side in sides:
				_corner.append([get_anchor(side), get_offset(side)])
			set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			move_to_front()
		else:
			for i in 4:
				set_anchor(sides[i], _corner[i][0])
				set_offset(sides[i], _corner[i][1])
		queue_redraw()

	func _draw() -> void:
		var ball := _ball()
		var c: Vector2 = ball[0]
		var r: float = ball[1]
		if big:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
			var font := get_theme_default_font()
			draw_string(font, Vector2(0, c.y - r - 40), "ONDE O TACO BATE NA BRANCA?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color("fff3c4"))
			draw_multiline_string(font, Vector2(0, c.y + r + 40), "em cima: segue  •  embaixo: volta  •  lados: muda a tabela\ntoque fora para fechar",
				HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, -1, Color("fff3c4"))
		draw_circle(c, r + 4.0, INK)
		draw_circle(c, r, Color("fffbea"))
		draw_arc(c, r * 0.85, 0, TAU, 48, Color(0, 0, 0, 0.12), 2.0)
		draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(0, 0, 0, 0.12), 2.0)
		draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(0, 0, 0, 0.12), 2.0)
		draw_circle(c + spin * r, r * 0.16 + 2.0, INK)
		draw_circle(c + spin * r, r * 0.16, Color("ef233c"))

## Roda de ajuste fino: arrastar para cima/baixo gira a mira bem devagar.
class FineWheel extends Control:
	signal turned(angle: float)
	var _offset := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(64, 300)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_offset = fposmod(_offset + event.relative.y, 24.0)
			turned.emit(event.relative.y * 0.0012)
			queue_redraw()
			accept_event()
		elif event is InputEventMouseButton:
			accept_event()

	func _draw() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("6f3b18")
		box.set_border_width_all(4)
		box.border_color = INK
		box.set_corner_radius_all(14)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var y := 10.0 + _offset
		while y < size.y - 8.0:
			draw_line(Vector2(10, y), Vector2(size.x - 10, y), Color("2b1a10"), 4.0)
			y += 24.0

## Olho do adversário (trapaça): mostra se ele está vendo a mesa.
## state: 0 = olhando (vermelho: não mexa!), 1 = distraído (verde: agora!), 2 = virando (amarelo: solte!).
class Eye extends Control:
	const COLORS := [Color("ef233c"), Color("70e000"), Color("ffd60a")]
	const WORDS := ["OLHANDO", "DISTRAÍDO", "VIRANDO!"]
	var state := 0:
		set(value):
			state = value
			queue_redraw()
	var who := "" ## Nome do adversário, embaixo do olho.
	var _time := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(130, 130)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		if state == 2:
			queue_redraw() # o amarelo pisca

	func _draw() -> void:
		var font: Font = load("res://scripts/ui_kit.gd").display()
		var c := Vector2(size.x * 0.5, 50)
		var col: Color = COLORS[state]
		if state == 2 and fmod(_time, 0.3) < 0.15:
			col = col.lightened(0.5)
		draw_circle(c, 46, INK, true, -1.0, true)
		draw_circle(c, 41, col, true, -1.0, true)
		# Olho em amêndoa: branco, íris e pupila. Distraído = olhando para o lado.
		var almond := PackedVector2Array()
		for i in 24:
			var t := TAU * i / 24.0
			almond.append(c + Vector2(cos(t) * 30, sin(t) * 17 * (1.0 - 0.15 * absf(cos(t)))))
		draw_colored_polygon(almond, Color("fffbea"))
		almond.append(almond[0])
		draw_polyline(almond, INK, 4, true)
		var look := Vector2.ZERO
		match state:
			1: look = Vector2(17, -3)
			2: look = Vector2(8 + sin(_time * 20.0) * 3.0, 0)
		draw_circle(c + look, 12, Color("3a86ff") if state != 0 else Color("1d1020"), true, -1.0, true)
		draw_circle(c + look, 6, INK, true, -1.0, true)
		draw_circle(c + look + Vector2(-4, -4), 2.5, Color.WHITE, true, -1.0, true)
		var word: String = WORDS[state]
		for line in [[word, 100.0, 20], [who, 122.0, 15]]:
			if line[0] == "":
				continue
			var w := font.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2]).x
			var at := Vector2((size.x - w) * 0.5, line[1])
			draw_string_outline(font, at, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2], 7, INK)
			draw_string(font, at, line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[2], Color("fff3c4") if line[0] == who else col.lightened(0.2))
