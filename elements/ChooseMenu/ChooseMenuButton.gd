tool
extends Button
class_name ChooseMenuButton

signal option_changed(option)

export var choose_menu_scene : PackedScene
#export (NodePath) var gui_root_path  
export var prompt_text : String = "Choose option"
export var options : Array = []

export var placeholder_text : String = "Select..."
export var button_size : Vector2 = Vector2(200, 60)

var current_option : String = ""
var gui_root_path = MenuManager.popup_input_panel

# Store reference to the currently open menu
var current_menu = null


func _ready():
	if Engine.is_editor_hint():
		if current_option == "":
			text = placeholder_text
		return

	connect("pressed", self, "_open_menu")


func _open_menu():
	if choose_menu_scene == null:
		print("Choose menu scene not assigned.")
		return

	var menu = choose_menu_scene.instance()
	#print( get_node(gui_root_path) )
	get_node(gui_root_path).add_child(menu)
	
	
	current_menu = menu  # Store reference to the open menu

	menu.setup(prompt_text, options)
	menu.button_size = button_size

	menu.connect("option_selected", self, "_on_option_selected")
	menu.connect("canceled", self, "_on_menu_cancel")
	menu.connect("tree_exited", self, "_on_menu_closed")


func _on_option_selected(option):
	current_option = option
	text = option

	emit_signal("option_changed", option)
	# Focus will be grabbed when menu closes


func _on_menu_cancel():
	pass  # Focus will be grabbed when menu closes


func _on_menu_closed():
	# Clear reference to the closed menu
	current_menu = null
	# Grab focus when menu is removed from scene
	call_deferred("grab_focus")


# ============ NEW FUNCTIONS ============

func set_options(new_options, update_current = false):
	"""
	Set new options for the button.
	
	Parameters:
		- new_options: Array of strings with the new options
		- update_current: If true, updates current_option to match new options if it exists
	"""
	options = new_options
	
	# Update current option if it still exists in the new options
	if update_current and current_option != "":
		if current_option in options:
			text = current_option
		else:
			# Current option no longer exists, clear it
			clear_selection()
	
	# If menu is currently open, refresh it
	if current_menu and current_menu.is_inside_tree():
		refresh_open_menu()


func add_option(option, select_if_current = false):
	"""
	Add a single option to the options list.
	
	Parameters:
		- option: The option to add
		- select_if_current: If true, automatically select this option if it becomes current
	"""
	if not option in options:
		options.append(option)
		
		# If menu is open, refresh it
		if current_menu and current_menu.is_inside_tree():
			refresh_open_menu()
		
		# Optionally select this option
		if select_if_current:
			set_current_option(option)


func remove_option(option):
	"""
	Remove an option from the options list.
	
	Parameters:
		- option: The option to remove
	"""
	if option in options:
		options.erase(option)
		
		# If the removed option was currently selected, clear selection
		if current_option == option:
			clear_selection()
		
		# If menu is open, refresh it
		if current_menu and current_menu.is_inside_tree():
			refresh_open_menu()


func clear_options():
	"""
	Clear all options from the button.
	"""
	options.clear()
	clear_selection()
	
	# If menu is open, refresh it
	if current_menu and current_menu.is_inside_tree():
		refresh_open_menu()


func set_current_option(option):
	"""
	Set the current selected option.
	
	Parameters:
		- option: The option to set as current
	"""
	if option in options:
		current_option = option
		text = option
		emit_signal("option_changed", option)
	else:
		print("Cannot set current option to '%s' - not in options list" % option)


func clear_selection():
	"""
	Clear the current selection, resetting to placeholder text.
	"""
	current_option = ""
	text = placeholder_text
	emit_signal("option_changed", "")  # Emit empty string to indicate cleared selection


func refresh_open_menu():
	"""
	Refresh the currently open menu with updated options.
	"""
	if current_menu and current_menu.is_inside_tree():
		# Re-setup the menu with updated options
		current_menu.setup(prompt_text, options)


func get_current_option():
	"""
	Get the currently selected option.
	
	Returns:
		The current selected option string, or empty string if none selected.
	"""
	return current_option


func has_option(option):
	"""
	Check if an option exists in the options list.
	
	Parameters:
		- option: The option to check
	
	Returns:
		True if the option exists, false otherwise.
	"""
	return option in options


func get_options_count():
	"""
	Get the number of options.
	
	Returns:
		The number of options in the list.
	"""
	return options.size()
