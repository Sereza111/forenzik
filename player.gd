extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.003

@export var sprint_speed_multiplier := 1.72
@export var sprint_bob_freq_mult := 1.18

## Простая «ходьба»: покачивание камеры (пока нет скелета/анимации).
@export var walk_bob_freq_hz := 2.15
@export var walk_bob_amp_y := 0.042
@export var walk_bob_amp_x := 0.016
@export var walk_bob_min_hspeed := 0.28

@onready var camera = $Camera3D

var _cam_pos_rest: Vector3
var _bob_phase := 0.0
var _bob_strength := 0.0

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)  # захват мыши
	_cam_pos_rest = camera.position

func _unhandled_input(event):
	# Вращение камеры мышью
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		camera.rotate_x(-event.relative.y * MOUSE_SENSITIVITY)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)
	
	# Выход из захвата мыши по Escape
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _physics_process(delta):
	# Гравитация
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Прыжок
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Движение (+ спринт: действие sprint в project.godot — по умолчанию Shift)
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint") and is_on_floor()
	var move_speed := SPEED * (sprint_speed_multiplier if sprinting else 1.0)

	if direction:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

	move_and_slide()
	_apply_walk_bob(delta, sprinting, move_speed)

func _apply_walk_bob(delta: float, sprinting: bool, target_speed: float) -> void:
	var hspd := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspd > walk_bob_min_hspeed:
		_bob_strength = minf(1.0, _bob_strength + delta * 7.0)
	else:
		_bob_strength = maxf(0.0, _bob_strength - delta * 5.0)
	if _bob_strength > 0.001:
		var pace := clampf(hspd / maxf(SPEED, target_speed), 0.45, 1.15)
		var bob_hz := walk_bob_freq_hz * (sprint_bob_freq_mult if sprinting else 1.0)
		_bob_phase += TAU * bob_hz * pace * delta
	var s := sin(_bob_phase)
	var c := cos(_bob_phase * 0.5)
	camera.position = _cam_pos_rest + Vector3(c * walk_bob_amp_x, s * walk_bob_amp_y, 0.0) * _bob_strength
