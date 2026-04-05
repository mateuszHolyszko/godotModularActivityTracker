extends Panel

onready var label = $HC/Label

func show_notification(text: String, duration: float):
	label.text = text
	modulate.a = 1.0  # fully visible

	# Wait for duration
	yield(get_tree().create_timer(duration), "timeout")

	# Fade out
	var tween = Tween.new()
	add_child(tween)
	tween.interpolate_property(self, "modulate:a", modulate.a, 0.0, 0.5, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
	tween.connect("tween_all_completed", self, "_on_fade_out_completed")
	tween.start()

func _on_fade_out_completed():
	queue_free()
