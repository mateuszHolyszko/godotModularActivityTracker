extends Node

signal notification_requested(text, duration)

func notify(text: String, duration: float = 3.0):
	emit_signal("notification_requested", text, duration)
