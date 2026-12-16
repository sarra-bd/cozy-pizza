class_name Pizza
extends Control

@onready var visual: Control = $Visual
@onready var dough: TextureRect = $Visual/Dough
@onready var toppings: Control = $Visual/Toppings

var exists := false
var baked := false
var quality := "raw"       # "raw", "good" or "burnt"
var bake_time := 0.0       # seconds spent in the oven so far
var flying := false        # true while it slides into the oven or the carton
var in_box := false        # true while the pizza sits in the carton
var ids: Array = []        # ingredients with enough on the pizza (used for orders later)

var home := Vector2.ZERO
var dough_mask: Image
var dough_pixels := 0
var layers := {}           # one painted layer per ingredient

func _ready() -> void:
	home = position
	pivot_offset = size / 2.0
	dough_mask = dough.texture.get_image()
	dough_mask.convert(Image.FORMAT_RGBA8)
	for y in dough_mask.get_height():
		for x in dough_mask.get_width():
			if dough_mask.get_pixel(x, y).a > 0.5:
				dough_pixels += 1
	visible = false

func new_dough() -> void:
	clear()
	exists = true
	visible = true

func reset_pose() -> void:
	position = home
	scale = Vector2.ONE
	modulate.a = 1.0

func put_back() -> void:          # the oven gives the pizza back (on the board)
	reset_pose()
	visual.modulate.a = 1.0
	visible = true

func clear() -> void:
	in_box= false
	for l in layers.values():
		l["rect"].queue_free()
	layers.clear()
	ids.clear()
	baked = false
	quality = "raw"
	bake_time = 0.0
	exists = false
	visual.modulate.a = 1.0
	dough.modulate = Color.WHITE
	reset_pose()
	visible = false

func set_baked(q: String) -> void:
	baked = true
	quality = q
	var tint := Color.WHITE
	if q == "good":
		tint = Color(1, 0.85, 0.6)
	elif q == "burnt":
		tint = Color(0.4, 0.3, 0.25)
	dough.modulate = tint
	for l in layers.values():
		l["rect"].modulate = tint

# slide to a spot while shrinking and fading (into the oven, into the carton)
# slide to a spot while shrinking and fading (belt, oven, carton, trash)
const CIRCLE_OFFSET := Vector2(0, -4)   # the plate's centre is 4px above the middle of the picture

func fly_to(center: Vector2, end_scale: float, end_alpha: float, time: float, linear := false) -> Tween:
	flying = true
	var tw := create_tween().set_parallel(true)
	var target := center - size / 2.0 - CIRCLE_OFFSET * end_scale
	var move := tw.tween_property(self, "position", target, time)
	if linear:
		move.set_trans(Tween.TRANS_LINEAR)
	else:
		move.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "scale", Vector2.ONE * end_scale, time)
	tw.tween_property(self, "modulate:a", end_alpha, time)
	tw.finished.connect(func(): flying = false)
	return tw

# ---------- painting ----------

func _to_pixel(global_pos: Vector2) -> Vector2i:
	var local := visual.get_global_transform().affine_inverse() * global_pos
	return Vector2i(local.floor())

func _on_dough(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < dough_mask.get_width() \
		and p.y < dough_mask.get_height() and dough_mask.get_pixelv(p).a > 0.5

func _get_layer(info: Dictionary) -> Dictionary:
	var id = info["id"]
	if layers.has(id):
		return layers[id]
	var img := Image.create_empty(dough_mask.get_width(), dough_mask.get_height(), false, Image.FORMAT_RGBA8)
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(img)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_meta("layer", info["layer"])
	toppings.add_child(rect)
	var kids := toppings.get_children()      # sauce under cheese under toppings
	kids.sort_custom(func(a, b): return a.get_meta("layer") < b.get_meta("layer"))
	for i in kids.size():
		toppings.move_child(kids[i], i)
	layers[id] = {"image": img, "rect": rect, "count": 0}
	return layers[id]

# sauce and cheese: called while you move the mouse with the button held
func paint(info: Dictionary, global_pos: Vector2) -> void:
	if not exists or baked or info["mode"] == "place":
		return
	var center := _to_pixel(global_pos)
	if not _on_dough(center):
		return
	var layer := _get_layer(info)
	var img: Image = layer["image"]
	var r: int = info["radius"]
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r * r:
				continue
			if info["mode"] == "sprinkle" and randf() > 0.3:
				continue
			var p := center + Vector2i(dx, dy)
			if not _on_dough(p):
				continue
			if img.get_pixelv(p).a == 0.0:
				layer["count"] += 1
			var col: Color = info["color"]
			if randf() < 0.12:
				col = col.lightened(0.15)      # a few lighter pixels for texture
			img.set_pixelv(p, col)
	layer["rect"].texture.update(img)
	_check_done(info)

# olives, mushrooms...: called when you let go of the mouse
func release(info: Dictionary, global_pos: Vector2) -> void:
	if not exists or baked or info["mode"] != "place":
		return
	var p := _to_pixel(global_pos)
	if not _on_dough(p):
		return
	var layer := _get_layer(info)
	var piece: Image = info["piece"]
	var img: Image = layer["image"]
	img.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), p - piece.get_size() / 2)
	for y in img.get_height():             # nothing hangs over the crust
		for x in img.get_width():
			if dough_mask.get_pixel(x, y).a <= 0.5:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	layer["count"] += 1
	layer["rect"].texture.update(img)
	_check_done(info)

func _check_done(info: Dictionary) -> void:
	var layer: Dictionary = layers[info["id"]]
	var done := false
	if info["mode"] == "place":
		done = layer["count"] >= info["need"]
	else:
		done = float(layer["count"]) / dough_pixels >= info["need"]
	if done and not ids.has(info["id"]):
		ids.append(info["id"])

# ---------- dragging the whole pizza (to the oven or the trash) ----------

func _get_drag_data(_at: Vector2) -> Variant:
	if not exists or flying:
		return null
	var copy: Control = visual.duplicate()
	copy.position = -copy.size / 2.0
	var holder := Control.new()
	holder.add_child(copy)
	set_drag_preview(holder)
	visual.modulate.a = 0.35
	return {"type": "pizza"}

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and exists:
		visual.modulate.a = 1.0
