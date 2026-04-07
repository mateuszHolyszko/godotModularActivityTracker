tool
extends Button
class_name KeyboardInputButton

signal text_changed(text)

export var keyboard_scene: PackedScene
#export (NodePath) var gui_root_path
export var placeholder_text: String = "Click to enter text"

var gui_root_path = MenuManager.popup_input_panel
var current_text: String = ""

func _ready():
	if Engine.is_editor_hint():
		if current_text == "":
			text = placeholder_text
	else:
		connect("pressed", self, "_open_keyboard")


func _open_keyboard():
	if keyboard_scene == null:
		print("Keyboard scene not assigned.")
		return

	var keyboard = keyboard_scene.instance()
	get_node( gui_root_path ).add_child( keyboard )

	keyboard.connect("text_entered", self, "_on_keyboard_text")
	keyboard.connect("canceled", self, "_on_keyboard_cancel")
	keyboard.connect("tree_exited", self, "_on_keyboard_closed")  # Add this line


func _on_keyboard_text(value):
	current_text = value
	text = current_text
	emit_signal("text_changed", current_text)
	# Focus will be grabbed when keyboard closes


func _on_keyboard_cancel():
	pass  # Focus will be grabbed when keyboard closes


func _on_keyboard_closed():
	# Grab focus when keyboard is removed from scene
	call_deferred("grab_focus")
