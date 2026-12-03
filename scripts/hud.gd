extends Control
## Interface na tela: texto de status, janelas de menu e os controles da partida.
## Não decide nada do jogo: mostra o que o main manda e repassa os toques por sinais.

const Widgets := preload("res://scripts/widgets.gd")
const INK := Color("1d1020")

signal shot(power: float)
signal power_changed(power: float)
signal spin_changed(spin: Vector2)
signal fine(angle: float)
signal pause_pressed
signal camera_pressed

var info: Label
var hint: Label ## Dica de botões (do controle ou do toque) no rodapé.
var pad_mode := false ## Último toque veio do controle: menus ganham foco para o D-pad.
var power_bar: Widgets.PowerBar
var spin_pad: Widgets.SpinPad
var wheel: Widgets.FineWheel
var cam_button: Button
var _pause_button: Button
var _panel: PanelContainer
var _center: CenterContainer
var _box: VBoxContainer

func _ready() -> void:
	# "and_offsets": só ancorar manteria o tamanho atual (0x0) e tudo ficaria espremido num canto.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = _cartoon_theme()

	info = Label.new()
	info.set_anchors_preset(Control.PRESET_TOP_WIDE)
	info.offset_top = 12
	info.offset_left = 100
	info.offset_right = -180
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_color_override("font_color", Color("fff3c4"))
	info.add_theme_color_override("font_outline_color", INK)
	info.add_theme_constant_override("outline_size", 10)
	add_child(info)

	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20)
	hint.add_theme_color_override("font_color", Color("fff3c4"))
	hint.add_theme_color_override("font_outline_color", INK)
	hint.add_theme_constant_override("outline_size", 8)
	_place(hint, Vector4(0, 1, 1, 1), Vector4(160, -44, -160, -12))

	_pause_button = button(self, "II", pause_pressed.emit)
	_place(_pause_button, Vector4(0, 0, 0, 0), Vector4(16, 16, 84, 84))
	cam_button = button(self, "Câmera", camera_pressed.emit)
	_place(cam_button, Vector4(1, 0, 1, 0), Vector4(-176, 16, -16, 84))

	power_bar = Widgets.PowerBar.new()
	_place(power_bar, Vector4(0, 0.5, 0, 0.5), Vector4(16, -190, 100, 170))
	power_bar.changed.connect(power_changed.emit)
	power_bar.released.connect(shot.emit)
	wheel = Widgets.FineWheel.new()
	_place(wheel, Vector4(1, 0.5, 1, 0.5), Vector4(-84, -150, -16, 150))
	wheel.turned.connect(fine.emit)
	spin_pad = Widgets.SpinPad.new()
	_place(spin_pad, Vector4(1, 1, 1, 1), Vector4(-140, -140, -20, -20))
	spin_pad.changed.connect(spin_changed.emit)

	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center)
	_panel = PanelContainer.new()
	_center.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	_panel.add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	margin.add_child(_box)
	show_match(false)
	close()

## anchors e offsets em ordem esquerda, topo, direita, baixo.
func _place(node: Control, anchors: Vector4, offsets: Vector4) -> void:
	if node.get_parent() == null:
		add_child(node)
	node.anchor_left = anchors.x
	node.anchor_top = anchors.y
	node.anchor_right = anchors.z
	node.anchor_bottom = anchors.w
	node.offset_left = offsets.x
	node.offset_top = offsets.y
	node.offset_right = offsets.z
	node.offset_bottom = offsets.w

## Pausa e câmera aparecem durante toda a partida.
func show_match(on: bool) -> void:
	_pause_button.visible = on
	cam_button.visible = on
	if not on:
		show_aim_controls(false)

## Força, efeito e ajuste fino só quando é a sua vez de mirar.
func show_aim_controls(on: bool) -> void:
	power_bar.visible = on
	wheel.visible = on
	spin_pad.visible = on
	if not on:
		spin_pad.open(false)

# ---------- Janelas ----------

## Abre uma janela com título e uma lista de [texto, ação].
## Uma opção que seja lista de [texto, ação] vira uma linha de botões lado a lado (ex.: -5 / +5).
## side = janela na metade direita (a esquerda fica para a vitrine da loja).
## Uma opção [texto, ação, cor] pinta o botão (ex.: raridade na loja de tacos).
func dialog(title: String, options: Array, side := false) -> void:
	_center.anchor_left = 0.45 if side else 0.0
	var head := _clear(title)
	if side: # na metade da tela o texto precisa quebrar linha
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.custom_minimum_size.x = 520
	for option in options:
		if option[0] is Array:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			_box.add_child(row)
			for pair in option:
				var b := button(row, pair[0], pair[1])
				b.custom_minimum_size.y = 54
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			var b := button(_box, option[0], option[1])
			b.custom_minimum_size.y = 54
			if option.size() > 2:
				var color: Color = option[2]
				b.add_theme_stylebox_override("normal", _bubble(color))
				b.add_theme_stylebox_override("hover", _bubble(color.lightened(0.2)))
				b.add_theme_stylebox_override("pressed", _bubble(color.darkened(0.15)))
	_panel.visible = true
	if pad_mode:
		focus_first()

## Dá foco ao primeiro botão da janela (o D-pad anda a partir dele e o X aperta).
func focus_first() -> void:
	for node in _box.find_children("*", "Button", true, false):
		if not node.is_queued_for_deletion():
			node.grab_focus.call_deferred()
			return

## O do controle: aperta o botão de "voltar" da janela, se ela tiver um.
func press_back() -> bool:
	var words := ["Voltar", "Cancelar", "Agora não", "Continuar", "Sair da sala"]
	var buttons := _box.find_children("*", "Button", true, false)
	buttons.reverse()
	for b in buttons:
		if not b.is_queued_for_deletion() and words.any(func(w): return b.text.begins_with(w)):
			b.pressed.emit()
			return true
	return false

## Janela com campo de texto (ex.: código da sala).
func ask(title: String, hint: String, ok_text: String, on_ok: Callable, on_back: Callable) -> void:
	_clear(title)
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.custom_minimum_size = Vector2(380, 64)
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size", 34)
	field.text_submitted.connect(func(text): on_ok.call(text))
	_box.add_child(field)
	button(_box, ok_text, func(): on_ok.call(field.text))
	button(_box, "Voltar", on_back)
	_panel.visible = true
	field.grab_focus()

func close() -> void:
	_panel.visible = false

func is_open() -> bool:
	return _panel.visible

func _clear(title: String) -> Label:
	for child in _box.get_children():
		child.queue_free()
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 34)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(label)
	return label

func button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(68, 64)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

## Botões amarelos de boteco com borda grossa e sombra dura: cara de desenho animado.
func _cartoon_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 26
	t.set_stylebox("normal", "Button", _bubble(Color("ffb703")))
	t.set_stylebox("hover", "Button", _bubble(Color("ffd166")))
	t.set_stylebox("pressed", "Button", _bubble(Color("fb8500")))
	# Com o D-pad é o foco que mostra onde você está: moldura vermelha grossa por cima do botão.
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(6)
	focus.border_color = Color("ef233c")
	focus.set_corner_radius_all(16)
	focus.set_expand_margin_all(3)
	t.set_stylebox("focus", "Button", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "Button", INK)
	t.set_stylebox("panel", "PanelContainer", _bubble(Color("fff1d0"), 22))
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("normal", "LineEdit", _bubble(Color("fffbea"), 12))
	t.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", INK)
	return t

func _bubble(color: Color, radius := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_border_width_all(4)
	s.border_color = INK
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 1
	s.shadow_offset = Vector2(0, 5)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s
