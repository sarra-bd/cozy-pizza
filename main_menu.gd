extends Control

@onready var buttons: HBoxContainer = $Buttons
@onready var play_button: TextureButton = $Buttons/PlayButton
@onready var exit_button: TextureButton = $Buttons/ExitButton

func _ready() -> void:
	Sfx.play("opening")
	play_button.pressed.connect(func():
		Sfx.play("button1",-8.0)
		Sfx.stop("opening", 0.3)        # fades the opening sound out
		get_tree().change_scene_to_file("res://kitchen.tscn"))
	exit_button.pressed.connect(func():
		Sfx.play("button1")
		await get_tree().create_timer(0.25).timeout    # lets the click sound finish
		get_tree().quit())

	for b in [play_button, exit_button]:    # brighten on hover, darken on press
		b.mouse_entered.connect(func(): b.self_modulate = Color(1.25, 1.25, 1.25))
		b.mouse_exited.connect(func(): b.self_modulate = Color.WHITE)
		b.button_down.connect(func(): b.self_modulate = Color(0.8, 0.8, 0.8))
		b.button_up.connect(func(): b.self_modulate = Color(1.25, 1.25, 1.25))

	buttons.hide()
	for b in buttons.get_children():
		b.modulate.a = 0.0

	await get_tree().create_timer(1.0).timeout   # the picture sits alone for a second
	buttons.show()
	var tw := create_tween().set_parallel(true)
	for i in buttons.get_child_count():
		tw.tween_property(buttons.get_child(i), "modulate:a", 1.0, 0.4).set_delay(i * 0.15)
