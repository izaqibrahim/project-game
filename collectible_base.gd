class_name CollectibleBase
extends Node3D

signal collected(effect_type: String, value: int)

var _is_collected: bool = false

func _on_pickup(player: Node3D) -> void:
	if _is_collected:
		return
	_is_collected = true
	_apply_effect(player)

func _apply_effect(_player: Node3D) -> void:
	pass
