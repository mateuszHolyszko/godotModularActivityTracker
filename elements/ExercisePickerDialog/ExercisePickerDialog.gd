extends Panel
class_name ExercisePickerPanel

signal exercise_selected(muscle, exercise_name)
signal canceled

enum State {
	SELECT_MUSCLE,
	SELECT_EXERCISE
}

var current_state = State.SELECT_MUSCLE
var selected_muscle = ""

onready var muscle_list = $ContentRoot/MuscleList
onready var exercise_list = $ContentRoot/ExerciseList
onready var back_button = $ContentRoot/BackButton
onready var cancel_button = $ContentRoot/CancelButton 
onready var title_label = $ContentRoot/TitleLabel

# ========================
# INIT
# ========================
func _ready():
	MenuManager.play_refresh_animation()
	
	_setup_connections()
	_setup_muscle_list()
	_set_state(State.SELECT_MUSCLE)
	
	cancel_button.grab_focus()

# ========================
# CONNECTIONS
# ========================
func _setup_connections():
	back_button.connect("pressed", self, "_on_back_pressed")
	cancel_button.connect("pressed", self, "_on_cancel_pressed")  # 👈 NEW

# ========================
# STATE MANAGEMENT
# ========================
func _set_state(state):
	current_state = state

	match state:
		State.SELECT_MUSCLE:
			title_label.text = "Select Muscle"
			muscle_list.show()
			exercise_list.hide()
			
			back_button.hide()      # 👈 no back here
			cancel_button.show()    # 👈 always visible

		State.SELECT_EXERCISE:
			title_label.text = selected_muscle
			muscle_list.hide()
			exercise_list.show()
			
			back_button.show()      # 👈 navigation
			cancel_button.show()    # 👈 still visible

# ========================
# UTILS
# ========================
func _clear_container(container):
	for child in container.get_children():
		child.queue_free()

func _create_item_button(text, color := Color.white):
	var btn = Button.new()
	btn.text = text
	btn.align = Button.ALIGN_LEFT
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_ALL
	btn.modulate = color
	return btn

# ========================
# MUSCLE LIST
# ========================
func _setup_muscle_list():
	_clear_container(muscle_list)

	var muscles = MuscleData.get_all_muscles()

	for m in muscles:
		var btn = _create_item_button(m, MuscleData.get_color(m))
		btn.connect("pressed", self, "_on_muscle_pressed", [m])
		muscle_list.add_child(btn)

# ========================
# EXERCISE LIST
# ========================
func _populate_exercises(muscle):
	_clear_container(exercise_list)

	var exercises = DataManager.get_exercises_names_by_muscle(muscle)

	for ex in exercises:
		var btn = _create_item_button(ex)
		btn.set_text_align(1)
		btn.connect("pressed", self, "_on_exercise_pressed", [ex])
		exercise_list.add_child(btn)

# ========================
# EVENTS
# ========================
func _on_muscle_pressed(muscle_name):
	selected_muscle = muscle_name
	_populate_exercises(muscle_name)
	_set_state(State.SELECT_EXERCISE)
	
	back_button.grab_focus()

func _on_exercise_pressed(exercise_name):
	emit_signal("exercise_selected", selected_muscle, exercise_name)
	# Hide popup panel
	get_parent().visible=0
	
	queue_free()
	MenuManager.play_refresh_animation()

# ========================
# BUTTONS
# ========================
func _on_back_pressed():
	# ONLY navigation now
	_set_state(State.SELECT_MUSCLE)
	cancel_button.grab_focus()

func _on_cancel_pressed():
	emit_signal("canceled")
	# Hide popup panel
	get_parent().visible=0
	
	queue_free()
	MenuManager.play_refresh_animation()

# ========================
# OPTIONAL: ESC SUPPORT
# ========================
func _input(event):
	if event.is_action_pressed("ui_cancel"):
		_on_cancel_pressed()   # 👈 ESC = cancel, not back
