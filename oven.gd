extends Control

@onready var pizza = $"../Pizza"
@onready var fill: ColorRect = $"../TimerBar/Fill"

# ----- timing (seconds) -----
var ready_at := 5.0      # grey -> green (cooked)
var warn_at := 10.0      # green -> yellow  (green lasts 10 seconds)
var burnt_at := 12.0     # yellow -> red (burnt), and the bar is full
var belt_time := 4   # how long the pizza rides the belt

# ----- where things are (game pixels) -----
const BELT_START := Vector2(94, 35)   # right end of the belt
const BELT_END := Vector2(20, 35)     # left end of the belt
const IN_OVEN := Vector2(6, 36)       # inside the big block on the left
const BELT_SCALE := 0.7               # the pizza is smaller on the belt

var baking := false
var busy := false        # true while the pizza rides the belt
var t := 0.0

func _ready() -> void:
	_set_fill(0.0)

func _process(delta: float) -> void:
	if not baking:
		return
	t += delta
	_set_fill(t / burnt_at)
	if t < ready_at:
		fill.color = Color("c9ccd6")      # raw (light grey)
	elif t < warn_at:
		fill.color = Color("4cc84c")      # green
	elif t < burnt_at:
		fill.color = Color("f2cc33")      # yellow
	else:
		fill.color = Color("d93333")      # red

func _set_fill(f: float) -> void:
	var h := roundf(22.0 * clampf(f, 0.0, 1.0))
	fill.position = Vector2(28, 39 - h)
	fill.size = Vector2(2, h)

# the pizza is dropped on the oven
func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return not baking and not busy and data is Dictionary and data.get("type") == "pizza" \
		and pizza.exists and not pizza.baked and not pizza.flying

func _drop_data(_at: Vector2, _data: Variant) -> void:
	Sfx.play("oven")
	busy = true
	await pizza.fly_to(BELT_START, BELT_SCALE, 1.0, 0.45).finished            # hops onto the belt
	await pizza.fly_to(BELT_END, BELT_SCALE, 1.0, belt_time, true).finished   # rides the belt slowly
	await pizza.fly_to(IN_OVEN, 0.4, 0.0, 0.35).finished                      # slips into the oven
	pizza.visible = false
	pizza.reset_pose()
	t = pizza.bake_time          # continues where it left off if it went back in raw
	busy = false
	baking = true                # now the timer starts

# press and drag on the oven to grab the pizza out
func _get_drag_data(_at: Vector2) -> Variant:
	if not baking:
		return null
	baking = false
	_set_fill(0.0)
	pizza.bake_time = t
	pizza.put_back()
	if t >= burnt_at:
		pizza.set_baked("burnt")
	elif t >= ready_at:
		pizza.set_baked("good")
	var copy: Control = pizza.visual.duplicate()
	copy.position = -copy.size / 2.0
	var holder := Control.new()
	holder.add_child(copy)
	set_drag_preview(holder)
	pizza.visual.modulate.a = 0.35
	return {"type": "pizza"}
