extends Node3D
class_name CameraRig

@export var min_zoom: float = 6.0
@export var max_zoom: float = 16.0
@export var default_zoom: float = 10.0
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = -12.0

var spring_arm: SpringArm3D
var camera: Camera3D
var _yaw: float = 0.0
var _pitch: float = -30.0
var _orbiting: bool = false
var _sensitivity: float = 1.0
var _invert_y: bool = false


func _ready() -> void:
	spring_arm = SpringArm3D.new()
	spring_arm.name = "SpringArm3D"
	spring_arm.spring_length = default_zoom
	spring_arm.collision_mask = 1 # Layer 1 = World
	spring_arm.position = Vector3(0.0, 1.35, 0.0)
	add_child(spring_arm)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 50.0
	camera.current = true
	spring_arm.add_child(camera)

	_apply_settings(SaveManager.current_settings)
	EventBus.settings_changed.connect(_apply_settings)
	_update_rot()


func _apply_settings(settings: Dictionary) -> void:
	var ctrl: Dictionary = settings.get("controls", {})
	_sensitivity = float(ctrl.get("camera_sensitivity", 1.0))
	_invert_y = bool(ctrl.get("invert_y", false))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbiting = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			spring_arm.spring_length = clampf(spring_arm.spring_length - 1.0, min_zoom, max_zoom)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			spring_arm.spring_length = clampf(spring_arm.spring_length + 1.0, min_zoom, max_zoom)
	elif event is InputEventMouseMotion and _orbiting:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.28 * _sensitivity
		var y_dir: float = 1.0 if _invert_y else -1.0
		_pitch = clampf(_pitch + mm.relative.y * 0.22 * _sensitivity * y_dir, min_pitch_deg, max_pitch_deg)
		_update_rot()


func _update_rot() -> void:
	rotation_degrees.y = _yaw
	if spring_arm != null:
		spring_arm.rotation_degrees.x = _pitch


func get_yaw_rad() -> float:
	return deg_to_rad(_yaw)
