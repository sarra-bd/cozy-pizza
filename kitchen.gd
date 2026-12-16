extends Control

func _ready() -> void:
	Sfx.start_loop("music", -6.0)      # -6 makes it quieter than the sound effects

func _exit_tree() -> void:
	Sfx.stop_loop("music")
