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

## Мягкие «грязевые» следы на земле (Decal). Отключите, если не нужно.
@export var footprints_enabled := true
@export var footprint_interval_m := 0.18
@export var max_footprints := 200
## Следы: ниже порог, чем walk_bob — чтобы отпечатки шли и при медленной ходьбе.
@export var footprint_min_hspeed := 0.12
## Локальная Y стопы относительно центра капсулы (капсула по умолчанию height=2).
@export var footprint_foot_y := -0.92
@export var footprint_side_offset := 0.11
## Сдвиг вдоль хода (м): лев/право по-разному — без этого две параллельные «колеи» как у трактора.
@export var footprint_stagger_forward := 0.11

@onready var camera = $Camera3D

var _cam_pos_rest: Vector3
var _bob_phase := 0.0
var _bob_strength := 0.0

var _fp_dist := 0.0
var _fp_left_foot := false
var _decals: Array[Decal] = []
var _fp_tex: ImageTexture
var _fp_rng := RandomNumberGenerator.new()

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)  # захват мыши
	_cam_pos_rest = camera.position
	_fp_rng.randomize()
	_fp_tex = _make_footprint_texture()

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
	_try_footprints(delta)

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


func _fp_soft_blob(p: Vector2, c: Vector2, rx: float, ry: float) -> float:
	var dx := (p.x - c.x) / rx
	var dy := (p.y - c.y) / ry
	var d2 := dx * dx + dy * dy
	return clampf(1.0 - smoothstep(0.14, 1.02, d2), 0.0, 1.0)


func _make_footprint_texture() -> ImageTexture:
	var sz := 80
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := float(sz) * 0.5
	# Текстура: короткая ступня (не вытянутая «шина»), пятка ближе к центру.
	var heel_c := Vector2(cx + 0.8, sz * 0.62)
	var ball_c := Vector2(cx - 0.6, sz * 0.45)
	var toes_c := Vector2(cx + 0.4, sz * 0.32)
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x), float(y))
			var h := _fp_soft_blob(p, heel_c, 9.0, 8.0)
			var b := _fp_soft_blob(p, ball_c, 12.0, 10.0)
			var t := _fp_soft_blob(p, toes_c, 11.0, 9.0)
			var m := maxf(h, maxf(b, t))
			if m <= 0.001:
				continue
			var hashed: float = sin(p.dot(Vector2(12.9898, 78.233))) * 43758.5453
			var hn: float = hashed - floor(hashed)
			# Контраст на тёмной земле: почти непрозрачное ядро, чуть теплее цвет (не «дыра в чёрном»).
			var a := pow(m, 0.62) * (0.9 + hn * 0.1)
			a = clampf(a, 0.0, 0.995)
			img.set_pixel(x, y, Color(0.11, 0.075, 0.055, a))
	return ImageTexture.create_from_image(img)


## Точка на земле под стопой: сначала slide-контакты кадра, иначе луч с перебором (стволы не в группе ground_footprint).
func _resolve_ground_under_foot(foot: Vector3) -> Vector3:
	for i in range(get_slide_collision_count()):
		var c := get_slide_collision(i)
		if c.get_normal().y >= 0.22:
			return Vector3(foot.x, c.get_position().y + 0.07, foot.z)
	var w3d := get_world_3d()
	if w3d == null:
		return Vector3(foot.x, global_position.y - 0.95, foot.z)
	var space := w3d.direct_space_state
	var from := Vector3(foot.x, global_position.y + 2.2, foot.z)
	var to := Vector3(foot.x, global_position.y - 8.0, foot.z)
	var exclude: Array = [self]
	for _retry in range(24):
		var q := PhysicsRayQueryParameters3D.create(from, to)
		q.collision_mask = 4294967295
		q.exclude = exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		var col = hit["collider"]
		if col is Node and col.is_in_group("ground_footprint"):
			var hp: Vector3 = hit["position"]
			return Vector3(foot.x, hp.y + 0.07, foot.z)
		exclude.append(col)
	return Vector3(foot.x, global_position.y - 0.95, foot.z)


func _try_footprints(delta: float) -> void:
	if not footprints_enabled or _fp_tex == null:
		return
	var hspd := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or hspd < footprint_min_hspeed:
		_fp_dist = 0.0
		return
	_fp_dist += hspd * delta
	if _fp_dist < footprint_interval_m:
		return
	_fp_dist = 0.0
	_spawn_footprint()


func _spawn_footprint() -> void:
	var left := _fp_left_foot
	_fp_left_foot = not _fp_left_foot

	var hdir := Vector3(velocity.x, 0.0, velocity.z)
	if hdir.length_squared() < 1e-6:
		hdir = -global_transform.basis.z
	else:
		hdir = hdir.normalized()

	var side := footprint_side_offset * (1.0 if left else -1.0) * _fp_rng.randf_range(0.82, 1.18)
	var along := footprint_stagger_forward * (-1.0 if left else 0.92)
	along += _fp_rng.randf_range(-0.05, 0.05)
	var foot := global_position + global_transform.basis.x * side + hdir * along
	foot.y = global_position.y + footprint_foot_y
	foot += global_transform.basis * Vector3(_fp_rng.randf_range(-0.02, 0.02), 0.0, _fp_rng.randf_range(-0.03, 0.03))
	var pos := _resolve_ground_under_foot(foot)

	var d := Decal.new()
	d.texture_albedo = _fp_tex
	d.modulate = Color(0.62, 0.48, 0.4, 1)
	d.albedo_mix = 1.0
	var wob := _fp_rng.randf_range(0.98, 1.12)
	# Крупнее и глубже — лучше читается в ночи с камеры сверху.
	d.size = Vector3(0.64 * wob, 0.58 * wob, 1.55 + _fp_rng.randf_range(-0.04, 0.1))
	d.normal_fade = 0.12
	d.upper_fade = 0.02
	d.lower_fade = 0.05
	d.cull_mask = 1048575

	var holder := get_parent()
	holder.add_child(d)
	d.global_position = pos + Vector3(0, 0.4, 0)
	# В Godot проекция декаля по -local Z; yaw как у тела — иначе atan2 от скорости часто «ломает» попадание на землю.
	var face_y := rotation.y + _fp_rng.randf_range(-0.22, 0.22)
	d.global_rotation = Vector3(
			-PI * 0.5 + _fp_rng.randf_range(-0.03, 0.03),
			face_y,
			_fp_rng.randf_range(-0.14, 0.14)
	)

	_decals.append(d)
	while _decals.size() > max_footprints:
		var old: Decal = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()
