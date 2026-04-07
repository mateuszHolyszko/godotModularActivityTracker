extends Button
class_name ChooseExerciseButton

signal exercise_selected(muscle, exercise_name)

export (PackedScene) var picker_scene
#export (NodePath) var gui_root_path  

var gui_root_path = MenuManager.popup_input_panel  
var selected_muscle = ""
var selected_exercise = ""

func _ready():
	connect("pressed", self, "_on_pressed")

# ========================
# OPEN PICKER
# ========================
func _on_pressed():
	if picker_scene == null:
		push_error("Picker scene not assigned")
		return

	if gui_root_path == null or gui_root_path == NodePath(""):
		push_error("GUI root path not assigned")
		return

	var gui_root = get_node(gui_root_path)
	if gui_root == null:
		push_error("GUI root node not found")
		return

	var picker = picker_scene.instance()
	gui_root.add_child(picker)

	# fullscreen inside GUI
	picker.rect_position = Vector2.ZERO
	picker.rect_size = gui_root.rect_size

	# connect signals
	if picker.has_signal("exercise_selected"):
		picker.connect("exercise_selected", self, "_on_picker_selected")
	else:
		push_error("Picker missing signal: exercise_selected")

	if picker.has_signal("canceled"):
		picker.connect("canceled", self, "_on_picker_canceled")
	else:
		push_error("Picker missing signal: canceled")

	picker.connect("tree_exited", self, "_on_picker_closed")

# ========================
# SIGNAL HANDLING
# ========================
func _on_picker_selected(muscle, exercise_name):
	selected_muscle = muscle
	selected_exercise = exercise_name

	text = exercise_name
	emit_signal("exercise_selected", muscle, exercise_name)

func _on_picker_canceled():
	pass

func _on_picker_closed():
	call_deferred("grab_focus")

# ========================
# OPTIONAL HELPERS
# ========================
func get_selected_exercise():
	return DataManager.get_exercise_by_name( selected_exercise ) #returns entry 

func get_selected_target():
	return selected_muscle

func clear_selection():
	selected_muscle = ""
	selected_exercise = ""
	text = "Select exercise..."
