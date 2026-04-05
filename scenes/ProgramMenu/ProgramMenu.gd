extends Control

signal active_program_changed(program)

func _ready():
	DataManager.connect("user_changed", self, "_on_user_changed")

var active_program = null setget set_active_program

func set_active_program(value):
	active_program = value
	emit_signal("active_program_changed", value)
		
func _on_user_changed(_user):
	# Reset active program to null when user changes
	active_program = null
