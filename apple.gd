class_name CollectibleApple
extends CollectibleBase

@export var heal_amount: int = 1
@export var rotate_speed: float = 2.0
@export var bob_amplitude: float = 0.14
@export var bob_speed: float = 2.8

@onready var area: Area3D = $Area3D
@onready var visual: Node3D = $AppleVisual
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer

var _base_y: float = 0.0
var _time_passed: float = 0.0

func _ready() -> void:
	_base_y = visual.position.y
	area.monitoring = true
	area.monitorable = true
	if not area.body_entered.is_connected(_on_body_entered):
		area.body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if _is_collected:
		return
	_time_passed += delta
	visual.rotate_y(rotate_speed * delta)
	visual.position.y = _base_y + sin(_time_passed * bob_speed) * bob_amplitude

func _on_body_entered(body: Node3D) -> void:
	if _is_collected:
		return
	if (body.is_in_group("player") or body is CharacterBody3D) and body.has_method("heal"):
		_on_pickup(body)

func _apply_effect(player: Node3D) -> void:
	player.heal(heal_amount)
	collected.emit("heal", heal_amount)

	# Sembunyikan visual dan matikan kolisi seketika agar tidak terambil dua kali
	visual.visible = false
	area.set_deferred("monitoring", false)
	area.set_deferred("monitorable", false)

	# Putar audio SFX lalu hapus objek dari scene tree (sesuai Soal 5)
	if sfx_player != null and sfx_player.stream != null:
		sfx_player.play()
		await sfx_player.finished
	queue_free()
