extends Panel

signal program_selected(program)

onready var program_list_container = $MC/HC/VC/PanelProgramList/ProgramListContainer
onready var panel_program_list = $MC/HC/VC/PanelProgramList
onready var targer_volume_panel = $MC/HC/LastSessionsSummary/VC/TargetVolumePanel
onready var session_history_panel = $MC/HC/LastSessionsSummary/VC/SessionHistoryPanel

# References to noData panels 
onready var program_list_no_data = $MC/HC/VC/PanelProgramList/noData
onready var target_volume_no_data = $MC/HC/LastSessionsSummary/VC/TargetVolumePanel/noData
onready var session_history_no_data = $MC/HC/LastSessionsSummary/VC/SessionHistoryPanel/noData

const PROGRAM_ROW_SCENE = preload("res://scenes/SessionMenu/State1Elements/PlayProgramListRow.tscn")
const FREESTYLE_ROW_SCENE = preload("res://scenes/SessionMenu/State1Elements/PlayFreestyleListRow.tscn")

func _ready():
	# Connect to user_changed signal
	DataManager.connect("user_changed", self, "_on_user_changed")
	reload_programs()

func reload_programs():
	# Clear old rows
	for child in program_list_container.get_children():
		child.queue_free()
	
	# Update program list visibility based on current user
	_update_program_list_visibility()
	
	# Only rebuild list if there's a current user
	if DataManager.current_user != null:
		for program in DataManager.programs:
			var row = PROGRAM_ROW_SCENE.instance()
			# Skip adding any program named "Freestyle" since its internal and temporary (overvritten every time freestyle is played )
			if program.name == "Freestyle":
				continue
			program_list_container.add_child(row)
			row.set_program(program)
			row.connect("program_pressed", self, "_on_program_pressed")
		# At the end add freestyle button
		var btn = FREESTYLE_ROW_SCENE.instance()
		program_list_container.add_child(btn)
		btn.connect("free_style_pressed", self, "_on_free_style_pressed")
		
	
	# Update target volume and session history panels
	_update_target_volume_panel()
	_update_session_history_panel()

func _update_program_list_visibility():
	# Show/hide program list container and noData panel based on user
	if DataManager.current_user == null:
		# No user selected - show noData panel, hide program list
		program_list_container.hide()
		if program_list_no_data:
			program_list_no_data.show()
	else:
		# User selected - show program list, hide noData panel
		program_list_container.show()
		if program_list_no_data:
			program_list_no_data.hide()

func _update_target_volume_panel():
	# Check if target volume panel has any child nodes besides the noData panel
	var has_content = false
	for child in targer_volume_panel.get_children():
		if child != target_volume_no_data:
			has_content = true
			break
	
	# Show/hide noData panel based on whether there's content
	if target_volume_no_data:
		target_volume_no_data.visible = not has_content

func _update_session_history_panel():
	# Check if session history panel has any child nodes besides the noData panel
	var has_content = false
	for child in session_history_panel.get_children():
		if child != session_history_no_data:
			has_content = true
			break
	
	# Show/hide noData panel based on whether there's content
	if session_history_no_data:
		session_history_no_data.visible = not has_content

func _on_program_pressed(program):
	emit_signal("program_selected", program)
	NotificationManager.notify("Session started for program:\n%s" % program.name)

func _on_free_style_pressed(exercise_name):
	var exercise = DataManager.get_exercise_by_name(exercise_name)
	
	# Check if "Freestyle" program already exists and delete it
	var existing_program = null
	for program in DataManager.programs:
		if program.name == "Freestyle":
			existing_program = program
			break
	
	if existing_program != null:
		DataManager.delete_program(existing_program.id)
	
	# Create a new program
	var program = DataManager.create_program("Freestyle")
	
	# Add the exercise to the program
	var entry = DataManager.add_exercise_to_program(program, exercise, ProgramExerciseEntry.ExerciseType.STRAIGHT_SET)
	
	emit_signal("program_selected", program)

func _on_user_changed(user):
	# When user changes, reload programs and update visibility
	reload_programs()
	
	# You might also want to update target volume and session history panels
	# with data for the new user here
	_update_target_volume_panel()
	_update_session_history_panel()

# Optional: Call this when adding content to target volume or session history panels
func on_target_volume_content_added():
	_update_target_volume_panel()

# Optional: Call this when adding content to session history panel
func on_session_history_content_added():
	_update_session_history_panel()
