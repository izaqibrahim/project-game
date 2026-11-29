extends CanvasLayer

@onready var hp_label: Label = $RootControl/HPPanel/HPLabel
@onready var settings_panel: PanelContainer = $RootControl/SettingsPanel
@onready var sfx_slider: HSlider = $RootControl/SettingsPanel/VBox/SFXSlider
@onready var sfx_value_label: Label = $RootControl/SettingsPanel/VBox/SFXValueLabel
@onready var close_btn: Button = $RootControl/SettingsPanel/VBox/CloseButton

var _sfx_bus_idx: int = -1

func _ready() -> void:
	settings_panel.visible = false

	_sfx_bus_idx = AudioServer.get_bus_index("SFX")
	if _sfx_bus_idx != -1:
		var current_linear := db_to_linear(AudioServer.get_bus_volume_db(_sfx_bus_idx))
		sfx_slider.value = clamp(current_linear, 0.0, 1.0)
		_update_sfx_label(sfx_slider.value)

	sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	close_btn.pressed.connect(_toggle_settings)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_settings") or event.is_action_pressed("ui_cancel"):
		_toggle_settings()

func connect_player(player_node: Node) -> void:
	if player_node.has_signal("hp_changed"):
		if not player_node.hp_changed.is_connected(_on_hp_changed):
			player_node.hp_changed.connect(_on_hp_changed)
	if player_node.has_method("get_hp") and player_node.has_method("get_max_hp"):
		_on_hp_changed(player_node.get_hp(), player_node.get_max_hp())

func _on_hp_changed(current_hp: int, max_hp: int) -> void:
	if hp_label != null:
		hp_label.text = "HP: %d/%d" % [current_hp, max_hp]

func is_settings_open() -> bool:
	return settings_panel != null and settings_panel.visible

func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible
	if settings_panel.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_sfx_slider_changed(value: float) -> void:
	if _sfx_bus_idx != -1:
		if value <= 0.001:
			AudioServer.set_bus_mute(_sfx_bus_idx, true)
		else:
			AudioServer.set_bus_mute(_sfx_bus_idx, false)
			AudioServer.set_bus_volume_db(_sfx_bus_idx, linear_to_db(value))
	_update_sfx_label(value)

func _update_sfx_label(value: float) -> void:
	sfx_value_label.text = "Volume SFX: %d%%" % int(round(value * 100.0))
