extends Node
## Controle (pensado no DualShock 4, vale para qualquer um): cria as ações no InputMap e lembra
## se o último toque veio do controle, para trocar as dicas na tela e dar foco aos menus.
## No Godot os botões têm nome de Xbox: A = X do PS, B = O, X = quadrado, Y = triângulo.

signal device_changed(using_pad: bool)

const DEADZONE := 0.2
var using := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_button("pad_confirm", JOY_BUTTON_A)
	_button("pad_back", JOY_BUTTON_B)
	_button("pad_spin", JOY_BUTTON_X)
	_button("pad_camera", JOY_BUTTON_Y)
	_button("pad_pause", JOY_BUTTON_START)
	_axis("pad_power", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_axis("aim_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("aim_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("aim_up", JOY_AXIS_LEFT_Y, -1.0)
	_axis("aim_down", JOY_AXIS_LEFT_Y, 1.0)
	_axis("fine_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis("fine_right", JOY_AXIS_RIGHT_X, 1.0)
	_axis("fine_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis("fine_down", JOY_AXIS_RIGHT_Y, 1.0)
	# Menus: X aperta o botão em foco e o D-pad anda entre eles (garante mesmo se o projeto mudar).
	_button("ui_accept", JOY_BUTTON_A)
	_button("ui_up", JOY_BUTTON_DPAD_UP)
	_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_button("ui_right", JOY_BUTTON_DPAD_RIGHT)

func _button(action: String, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	_add(action, e)

func _axis(action: String, axis: JoyAxis, direction: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = direction
	_add(action, e)

func _add(action: String, e: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONE)
	if not InputMap.action_has_event(action, e):
		InputMap.action_add_event(action, e)

func _input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4)
	var other: bool = event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch \
		or (event is InputEventMouseMotion and event.relative.length() > 3.0)
	if (pad or other) and pad != using:
		using = pad
		device_changed.emit(pad)

## Analógico esquerdo (mirar / olhar / mover a branca).
func stick() -> Vector2:
	return Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")

## Analógico direito (mira fina / olhar).
func fine() -> Vector2:
	return Input.get_vector("fine_left", "fine_right", "fine_up", "fine_down")

## R2 de 0 a 1 (sem zona morta: o começo do gatilho já é força).
func trigger() -> float:
	return Input.get_action_raw_strength("pad_power")
