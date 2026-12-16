extends Control

@onready var pizza = $"../Pizza"

const BOX_CENTER := Vector2(178, 38)   # middle of the inside of the carton
const BOX_SCALE := 1.0                 # try 0.9 if you want it a bit smaller

var busy := false

# only a well-cooked pizza fits in the carton, and only one at a time
func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return not busy and data is Dictionary and data.get("type") == "pizza" \
		and pizza.baked and pizza.quality == "good" and not pizza.in_box and not pizza.flying

func _drop_data(_at: Vector2, _data: Variant) -> void:
	busy = true
	await pizza.fly_to(BOX_CENTER, BOX_SCALE, 1.0, 0.5).finished   # slides in and stays there
	pizza.in_box = true
	busy = false
