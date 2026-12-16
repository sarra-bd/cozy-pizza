extends Node

var cache := {}
var loops := {}     # sounds that repeat while they are on

func _find(sound: String) -> AudioStream:
	if cache.has(sound):
		return cache[sound]
	var stream: AudioStream = null
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://sounds/%s.%s" % [sound, ext]
		if ResourceLoader.exists(path):
			stream = load(path)
			break
	if stream == null:
		print("Sound not found: ", sound)
	cache[sound] = stream
	return stream

# play a sound once
func play(sound: String, volume_db := 0.0) -> void:
	var stream := _find(sound)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.set_meta("sound", sound)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

# play a sound again and again until stop_loop is called
func start_loop(sound: String, volume_db := 0.0) -> void:
	if loops.has(sound):
		return
	var stream := _find(sound)
	if stream == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.set_meta("sound", sound)
	add_child(p)
	p.finished.connect(p.play)
	p.play()
	loops[sound] = p

func stop_loop(sound: String) -> void:
	if loops.has(sound):
		loops[sound].queue_free()
		loops.erase(sound)

# stop any sound by name; fade = seconds to fade it out (0 = cut it right away)
func stop(sound: String, fade := 0.0) -> void:
	for c in get_children():
		if c.has_meta("sound") and c.get_meta("sound") == sound:
			if fade > 0.0:
				var tw := create_tween()
				tw.tween_property(c, "volume_db", -40.0, fade)
				tw.tween_callback(c.queue_free)
			else:
				c.queue_free()
	loops.erase(sound)
