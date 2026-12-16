extends Control

@onready var pizza = $"../Pizza"
var busy := false

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return not busy and data is Dictionary and data.get("type") == "pizza" \
		and pizza.exists and not pizza.flying

func _drop_data(_at: Vector2, _data: Variant) -> void:
	busy = true
	await pizza.fly_to(position + size / 2.0, 0.4, 0.0, 0.35).finished   # slides into the trash
	pizza.clear()
	busy = false
