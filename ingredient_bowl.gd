extends Control

@export_enum("sauce", "cheese", "olive", "mushroom", "pepperoni", "onion", "pepper", "tomato") var kind := "sauce"

# file = picture in res://art/   mode = how it behaves
# radius = brush size, need = how much is "enough", piece_px = size of one piece
var DATA := {
	"sauce":     {"file": "sauce.png",     "mode": "spread",   "layer": 0, "color": Color("811711"), "radius": 3, "need": 0.5},
	"cheese":    {"file": "chee.png",      "mode": "sprinkle", "layer": 1, "color": Color("f0eda7"), "radius": 4, "need": 0.35},
	"olive":     {"file": "olive.png",     "mode": "place",    "layer": 2, "piece_px": 18, "need": 2},
	"mushroom":  {"file": "mush.png",      "mode": "place",    "layer": 2, "piece_px": 11, "need": 3},
	"pepperoni": {"file": "pepperoni.png", "mode": "place",    "layer": 2, "piece_px": 12, "need": 3},
	"onion":     {"file": "onion.png",     "mode": "place",    "layer": 2, "piece_px": 10, "need": 3},
	"pepper":    {"file": "pepper.png",    "mode": "place",    "layer": 2, "piece_px": 14, "need": 2},
	"tomato":    {"file": "sliced.png",    "mode": "place",    "layer": 2, "piece_px": 12, "need": 3},
}


@onready var pizza = $"../Pizza"

var info: Dictionary
var image: Image
var cursor: TextureRect
var holding := false
var last_pos := Vector2.ZERO

func _ready() -> void:
	info = DATA[kind].duplicate()
	info["id"] = kind
	var tex: Texture2D = load("res://art/" + info["file"])
	image = tex.get_image()
	image.convert(Image.FORMAT_RGBA8)
	image = image.get_region(image.get_used_rect())    # cut away the empty space
	image.fix_alpha_edges()
	info["cursor"] = _fit(image, 18)
	if info["mode"] == "place":
		info["piece"] = _fit(image, info["piece_px"])

func _fit(img: Image, max_px: int) -> Image:
	var copy := img.duplicate() as Image
	var s := float(max_px) / maxi(copy.get_width(), copy.get_height())
	copy.resize(maxi(1, roundi(copy.get_width() * s)),
			maxi(1, roundi(copy.get_height() * s)), Image.INTERPOLATE_NEAREST)
	return copy

# press on the bowl: the ingredient sticks to your mouse
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and pizza.exists and not pizza.baked:
				holding = true
				Sfx.play("button2",-10.0)
				if info["mode"] != "place":
					Sfx.start_loop(kind)        # sauce / cheese mixing sound
					last_pos = get_global_mouse_position()
				cursor = TextureRect.new()
				cursor.texture = ImageTexture.create_from_image(info["cursor"])
				cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
				get_tree().current_scene.add_child(cursor)
				_move_cursor()

func _input(event: InputEvent) -> void:
	if not holding:
		return
	if event is InputEventMouseMotion:
		var now := get_global_mouse_position()
		var steps := maxi(1, ceili(last_pos.distance_to(now) / 1.5))
		for i in range(1, steps + 1):        # no gaps when you move fast
			pizza.paint(info, last_pos.lerp(now, float(i) / steps))
		last_pos = now
		_move_cursor()
	elif event is InputEventMouseButton and not event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		pizza.release(info, get_global_mouse_position())
		holding = false
		Sfx.stop_loop(kind)
		cursor.queue_free()

func _move_cursor() -> void:
	cursor.position = get_global_mouse_position() - cursor.texture.get_size() / 2.0
