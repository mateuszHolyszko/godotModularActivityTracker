extends Panel

signal session_started(session)

onready var scroll_content = $VC/HC/MC/VC/ScrollContainer/ScrollContnent
onready var finish_session_button = $VC/HC/LeftPanel/VC/SessionButtonsPanel/HC/FinishSessionButton
onready var abort_session_button = $VC/HC/LeftPanel/VC/SessionButtonsPanel/HC/AbortSessionButton

const EXERCISE_SESSION_ROW_SCENE = preload("res://scenes/SessionMenu/DynamicElements/ExerciseSessionRow.tscn")

var active_program = null
var sessionModel = null

func _ready():
	finish_session_button.connect("pressed", self, "_on_finish_pressed")
	abort_session_button.connect("pressed", self, "_on_abort_pressed")

# ========================
# INIT
# ========================

func initialize(program):
	print("SessionView: initialize with program", program)

	active_program = program
	# Make sure sessions are loaded
	#SessionManager.load_sessions( DataManager.current_user ) <- this is being automaticly changed on user change (in popUpMenu in main, propably should do that in DataManager xd)
	sessionModel = SessionModel.new(active_program)
	# Toggle navBar
	MenuManager.toggle_nav_buttons_disable(true)

	# Set start time
	sessionModel.start_time = OS.get_unix_time()
	emit_signal("session_started", sessionModel)
	
	## DEBUG: Pass session for Debug
	#var debug_panel = $VC/HC/LeftPanel/DebugPanel # Prints live session model fields
	#debug_panel.initialize(sessionModel)
	
	
	
	## CREATE EX_ROWS
	
	# Clear existing content (if any)
	for child in scroll_content.get_children():
		child.queue_free()
	
	# Get sorted entries and instantiate rows in correct order
	var sorted_entries = active_program.get_sorted_entries()
	for entry in sorted_entries:
		print("						Row= ",entry.exercise.name)
		var exercise_row = EXERCISE_SESSION_ROW_SCENE.instance()
		
		# Pass session and order
		exercise_row.initialize(sessionModel, entry.order)  
		# Connect signal
		exercise_row.connect("setOffsetToExercise", self, "offsetScrollToExercise")
		# Add as a child
		scroll_content.add_child(exercise_row)
		
	
		
func _on_finish_pressed():
	print("SessionView: finish pressed")

	var outputSessionResource = sessionModel.finish_session()
	SessionManager.save_session(outputSessionResource)
	
	SessionManager.load_sessions(DataManager.current_user)
	NotificationManager.notify("Session Finished")
	
	# Toggle navBar
	MenuManager.toggle_nav_buttons_disable(false)
	MenuManager.change_menu("session_menu")


func _on_abort_pressed():
	print("SessionView: abort pressed")
	_abort_session()


func _abort_session():
	print("SessionView: aborting session")
	
	sessionModel.abort_session()
	NotificationManager.notify("Session Aborted")
	
	# Toggle navBar
	MenuManager.toggle_nav_buttons_disable(false)
	MenuManager.change_menu("session_menu")
	
# ========================
# SCROLL OFFSET
# ========================

func offsetScrollToExercise(exercise_idx):
	var children = scroll_content.get_children()
	
	# Check if index is valid
	if exercise_idx >= 0 and exercise_idx < children.size():
		# Sum up heights of all children before the target
		var scroll_offset = 0.0
		for i in range(exercise_idx):
			var child = children[i]
			scroll_offset += child.rect_size.y  # Changed from size.y to rect_size.y
		
		# Grab focus to the first value input (should never be null because if no sets we create empty one)
		var child = children[exercise_idx]
		child.set_rows[0].value_input_weight.grab_focus()
		
		# Scroll to the cumulative height
		var scroll_container = scroll_content.get_parent()
		scroll_container.set_scroll(scroll_offset)
		
	else:
		# Invalid index, means it was the skip button of last exercise, grab focus to finish button instead
		finish_session_button.grab_focus()
