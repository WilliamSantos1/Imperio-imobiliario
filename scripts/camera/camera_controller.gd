class_name CameraController
extends Camera2D
## Controla movimentação suave (WASD, setas e arraste), zoom com limites
## e restrição estrita aos limites da área desbloqueada do mapa.

signal zoom_changed(new_zoom: float)
signal map_clicked(world_pixel: Vector2)
signal map_hovered(world_pixel: Vector2)

var move_speed: float = 460.0
var smoothing_speed: float = 10.0
var zoom_min: float = 0.55
var zoom_max: float = 2.4
var zoom_step: float = 0.16
var bounds_margin: float = 48.0

var _target_position: Vector2 = Vector2.ZERO
var _target_zoom: float = 1.45
var _unlocked_bounds: Rect2 = Rect2(0, 0, 320, 256)

var _pointer_down: bool = false
var _is_dragging: bool = false
var _press_screen_pos: Vector2 = Vector2.ZERO
var _last_drag_screen_pos: Vector2 = Vector2.ZERO
var _drag_button: int = MOUSE_BUTTON_LEFT
const DRAG_THRESHOLD_PX: float = 8.0


func _ready() -> void:
	enabled = true
	position_smoothing_enabled = false # Suavização manual para clamp exato


func configure(cfg: GameConfig) -> void:
	move_speed = cfg.camera_move_speed
	smoothing_speed = cfg.camera_smoothing_speed
	zoom_min = cfg.camera_zoom_min
	zoom_max = cfg.camera_zoom_max
	zoom_step = cfg.camera_zoom_step
	bounds_margin = cfg.camera_bounds_margin
	_target_zoom = clampf(cfg.camera_zoom_initial, zoom_min, zoom_max)
	zoom = Vector2(_target_zoom, _target_zoom)
	zoom_changed.emit(_target_zoom)


func set_unlocked_bounds(rect: Rect2, snap_center: bool = false) -> void:
	_unlocked_bounds = rect
	if snap_center:
		_target_position = rect.get_center()
		position = _clamp_position_to_bounds(_target_position, _target_zoom)
		_target_position = position
	else:
		_target_position = _clamp_position_to_bounds(_target_position, _target_zoom)


func focus_on_world_pixel(world_pixel: Vector2) -> void:
	_target_position = _clamp_position_to_bounds(world_pixel, _target_zoom)


func set_camera_state(pos: Vector2, z: float) -> void:
	_target_zoom = clampf(z, zoom_min, zoom_max)
	zoom = Vector2(_target_zoom, _target_zoom)
	_target_position = _clamp_position_to_bounds(pos, _target_zoom)
	position = _target_position
	zoom_changed.emit(_target_zoom)


func get_zoom_level() -> float:
	return _target_zoom


func zoom_in() -> void:
	_set_target_zoom(_target_zoom + zoom_step)


func zoom_out() -> void:
	_set_target_zoom(_target_zoom - zoom_step)


func _set_target_zoom(value: float) -> void:
	var clamped: float = clampf(value, zoom_min, zoom_max)
	if not is_equal_approx(clamped, _target_zoom):
		_target_zoom = clamped
		_target_position = _clamp_position_to_bounds(_target_position, _target_zoom)
		zoom_changed.emit(_target_zoom)


func _process(delta: float) -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir.length_squared() > 0.001:
		# Velocidade ajustada pelo zoom para sensação constante em tela
		var effective_speed: float = move_speed / maxf(0.45, _target_zoom)
		_target_position += input_dir * effective_speed * delta

	_target_position = _clamp_position_to_bounds(_target_position, _target_zoom)

	var t: float = clampf(1.0 - exp(-smoothing_speed * delta), 0.0, 1.0)
	position = position.lerp(_target_position, t)
	var next_zoom: float = lerpf(zoom.x, _target_zoom, t)
	zoom = Vector2(next_zoom, next_zoom)
	position = _clamp_position_to_bounds(position, zoom.x)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_in()
			get_viewport().set_input_as_handled()
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_out()
			get_viewport().set_input_as_handled()
			return

		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_pointer_down = true
				_is_dragging = false
				_drag_button = mb.button_index
				_press_screen_pos = mb.position
				_last_drag_screen_pos = mb.position
			else:
				if _pointer_down and mb.button_index == _drag_button:
					if not _is_dragging and mb.button_index == MOUSE_BUTTON_LEFT:
						map_clicked.emit(get_global_mouse_position())
					_pointer_down = false
					_is_dragging = false

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if _pointer_down:
			var total_dist: float = mm.position.distance_to(_press_screen_pos)
			if total_dist >= DRAG_THRESHOLD_PX:
				_is_dragging = true
			if _is_dragging:
				var delta_screen: Vector2 = mm.position - _last_drag_screen_pos
				_target_position -= delta_screen / maxf(0.2, zoom.x)
				_target_position = _clamp_position_to_bounds(_target_position, _target_zoom)
				_last_drag_screen_pos = mm.position
		map_hovered.emit(get_global_mouse_position())


func _clamp_position_to_bounds(pos: Vector2, _current_zoom: float) -> Vector2:
	# Mantém o centro da câmera estritamente dentro do retângulo desbloqueado (+ pequena margem)
	var min_x: float = _unlocked_bounds.position.x - bounds_margin * 0.25
	var max_x: float = _unlocked_bounds.end.x + bounds_margin * 0.25
	var min_y: float = _unlocked_bounds.position.y - bounds_margin * 0.25
	var max_y: float = _unlocked_bounds.end.y + bounds_margin * 0.25

	var cx: float = clampf(pos.x, min_x, max_x) if min_x <= max_x else _unlocked_bounds.get_center().x
	var cy: float = clampf(pos.y, min_y, max_y) if min_y <= max_y else _unlocked_bounds.get_center().y
	return Vector2(cx, cy)
