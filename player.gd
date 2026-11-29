extends CharacterBody3D

# Signals untuk komunikasi ke HUD tanpa coupling langsung (Soal 6)
signal hp_changed(current_hp: int, max_hp: int)
signal player_fell

const WALK_SPEED: float = 5.6
const SPRINT_SPEED: float = 8.4
const JUMP_VELOCITY: float = 5.8
const ACCELERATION: float = 34.0
const FRICTION: float = 38.0
const ROTATION_SPEED: float = 12.0
const MAX_HP: int = 5

@export var mouse_sensitivity: float = 0.0028
@export var key_camera_speed: float = 2.2
@export var camera_follow_speed: float = 2.8
@export var fall_threshold_y: float = -4.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

# Variabel status terenkapsulasi (konvensi private dengan awalan _)
# Dimulai dari 2/5 agar pemain dapat merasakan penambahan HP (+1 hingga maks 5) saat mengambil apel
var _hp: int = 2:
	set(value):
		var clamped_value: int = clampi(value, 0, MAX_HP)
		if _hp != clamped_value:
			_hp = clamped_value
			hp_changed.emit(_hp, MAX_HP)

var _has_fallen: bool = false
var _manual_camera_timer: float = 0.0

@onready var camera_pivot: Node3D = get_node_or_null("CameraPivot")
@onready var spring_arm: SpringArm3D = get_node_or_null("CameraPivot/SpringArm3D")
@onready var model: Node3D = _find_model_node()
@onready var anim_player: AnimationPlayer = _find_animation_player()

func _ready() -> void:
	add_to_group("player")
	_ensure_input_actions()
	if camera_pivot != null:
		camera_pivot.top_level = true
		camera_pivot.global_position = global_position + Vector3(0.0, 1.55, 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_play_anim(["idle", "Idle"])
	call_deferred("_emit_initial_hp")

func _emit_initial_hp() -> void:
	hp_changed.emit(_hp, MAX_HP)

func _unhandled_input(event: InputEvent) -> void:
	if camera_pivot == null:
		return
	# Klik kiri pada layar mengunci kursor kembali jika sedang bebas
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _is_settings_open():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotation.x = clamp(
			camera_pivot.rotation.x - event.relative.y * mouse_sensitivity,
			deg_to_rad(-60.0),
			deg_to_rad(30.0)
		)
		_manual_camera_timer = 1.6
	elif event is InputEventMouseButton and spring_arm != null:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			spring_arm.spring_length = clamp(spring_arm.spring_length - 0.45, 2.4, 8.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			spring_arm.spring_length = clamp(spring_arm.spring_length + 0.45, 2.4, 8.0)

func _physics_process(delta: float) -> void:
	# Otomatis reload scene jika karakter terjatuh keluar arena
	if not _has_fallen and global_position.y < fall_threshold_y:
		_has_fallen = true
		player_fell.emit()
		get_tree().call_deferred("reload_current_scene")
		return

	if _manual_camera_timer > 0.0:
		_manual_camera_timer -= delta

	# Kontrol kamera alternatif menggunakan tombol Q dan E agar tetap fleksibel tanpa mouse
	var cam_turn := 0.0
	if Input.is_key_pressed(KEY_Q):
		cam_turn += 1.0
	if Input.is_key_pressed(KEY_E):
		cam_turn -= 1.0
	if cam_turn != 0.0 and camera_pivot != null:
		camera_pivot.rotate_y(cam_turn * key_camera_speed * delta)
		_manual_camera_timer = 1.4

	# Gravitasi
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Lompat
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Pergerakan jalan relatif terhadap sudut pandang kamera saat ini
	var input_dir := Input.get_vector("left", "right", "forward", "back")
	var cam_yaw := camera_pivot.rotation.y if camera_pivot != null else rotation.y
	var cam_basis := Basis(Vector3.UP, cam_yaw)
	var direction := (cam_basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var is_sprinting := Input.is_key_pressed(KEY_SHIFT)
	var target_speed := SPRINT_SPEED if is_sprinting else WALK_SPEED

	if direction != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, direction.x * target_speed, ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, direction.z * target_speed, ACCELERATION * delta)

		# Rotasi model karakter menghadap arah jalan secara mulus
		if model != null:
			var target_angle := atan2(direction.x, direction.z)
			model.rotation.y = lerp_angle(model.rotation.y, target_angle, ROTATION_SPEED * delta)

		# Kamera fleksibel menyelaraskan sudut secara lembut saat berjalan menyamping/maju
		if camera_pivot != null and _manual_camera_timer <= 0.0 and (abs(input_dir.x) > 0.15 or input_dir.y < -0.5):
			var follow_yaw := atan2(-direction.x, -direction.z)
			camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, follow_yaw, camera_follow_speed * delta * 0.42)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
		velocity.z = move_toward(velocity.z, 0.0, FRICTION * delta)

	move_and_slide()
	_update_camera_position(delta)
	_update_animation(direction, is_sprinting)

func _update_camera_position(delta: float) -> void:
	if camera_pivot == null:
		return
	var target_pos := global_position + Vector3(0.0, 1.55, 0.0)
	camera_pivot.global_position = camera_pivot.global_position.lerp(target_pos, 18.0 * delta)

# Fungsi/setter publik untuk mengubah status HP yang dienkapsulasi (Soal 6)
func heal(amount: int = 1) -> void:
	_hp += amount

func take_damage(amount: int = 1) -> void:
	_hp -= amount

func get_hp() -> int:
	return _hp

func get_max_hp() -> int:
	return MAX_HP

func _is_settings_open() -> bool:
	var hud := get_tree().current_scene.get_node_or_null("HUD")
	if hud != null and hud.has_method("is_settings_open"):
		return hud.is_settings_open()
	return false

func _update_animation(direction: Vector3, is_sprinting: bool) -> void:
	if anim_player == null:
		return
	if not is_on_floor():
		_play_anim(["air_jump", "jump", "Jump", "fall"])
	elif direction != Vector3.ZERO:
		if is_sprinting:
			_play_anim(["run", "Run", "walk", "Walk"])
		else:
			_play_anim(["walk", "Walk", "run", "Run"])
	else:
		_play_anim(["idle", "Idle"])

func _play_anim(candidates: Array[String]) -> void:
	if anim_player == null:
		return
	for anim_name in candidates:
		if anim_player.has_animation(anim_name):
			if anim_player.current_animation != anim_name:
				anim_player.play(anim_name, 0.15)
			return

func _ensure_input_actions() -> void:
	var key_bindings := {
		"left": [KEY_A, KEY_LEFT],
		"right": [KEY_D, KEY_RIGHT],
		"forward": [KEY_W, KEY_UP],
		"back": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE]
	}
	for action_name in key_bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for keycode in key_bindings[action_name]:
			if not _action_has_key(action_name, keycode):
				var ev := InputEventKey.new()
				ev.physical_keycode = keycode
				InputMap.action_add_event(action_name, ev)

func _action_has_key(action_name: String, keycode: Key) -> bool:
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey and (ev.physical_keycode == keycode or ev.keycode == keycode):
			return true
	return false

func _find_model_node() -> Node3D:
	if has_node("body"):
		return get_node("body") as Node3D
	if has_node("mannequiny-0_3_0"):
		return get_node("mannequiny-0_3_0") as Node3D
	return null

func _find_animation_player() -> AnimationPlayer:
	if model != null and model.has_node("AnimationPlayer"):
		return model.get_node("AnimationPlayer") as AnimationPlayer
	return find_child("AnimationPlayer", true, false) as AnimationPlayer
