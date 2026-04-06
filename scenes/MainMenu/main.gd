# MainControl.gd
extends Control

onready var content = $GUIViewport/VC/CurrentSceneContent
onready var popup_panel = $GUIViewport/PopupPanel
onready var userSelectButton = $GUIViewport/VC/NavBar/HC/ButtonsPanel/MC/HC/VC/UserButton
onready var navBar = $GUIViewport/VC/NavBar

var user_popup_scene = preload("res://scenes/MainMenu/UserPopup.tscn")
var init_menu = Menu.new("init_menu", "res://scenes/InitMenu/InitMenu.tscn")

onready var GUIViewport = $GUIViewport
onready var focus_light = $FocusLight2D
onready var center_light = $CenterLight2D
onready var canvas_modulate = $CanvasModulate
onready var scanlines_text_rect = $GUIViewport/CanvasLayer/ScanLinesTextRect
onready var screen_texture_rect = $Screen
var current_focus: Control = null

func _ready():
	print(OS.get_data_dir())
	# Set the main control references in MenuManager
	MenuManager.set_main_control(content)
	MenuManager.set_nav_bar(navBar)
	MenuManager.set_transition_rect($GUIViewport/MenuTransitionLayer/TransitionRect)

	# =============================================================================OPTIONS START
	# -------------------------
	# VIDEO / VIEWPORT SETTINGS
	# -------------------------
	var resolution = SettingManager.get_value("Resolution")
	#var scale = SettingsGlobal.get_shader_text_scale()
	#scale = max(1, scale) # Ensure minimum scale of 1

	# Resize GUIViewport to match resolution / shader scale
	#GUIViewport.size = resolution / scale

	_change_resolution(resolution)
	Engine.target_fps = SettingManager.get_value("Max FPS")
	scanlines_text_rect.modulate.a = SettingManager.get_value("Scanlines Modulate Alpha")
	OS.window_fullscreen = SettingManager.get_value("Fullscreen")

	# -------------------------
	# LIGHTS & MODULATE
	# -------------------------
	focus_light.enabled = SettingManager.get_value("Focus Light")
	center_light.visible = SettingManager.get_value("Center Light")
	canvas_modulate.visible = SettingManager.get_value("Center Light")
	scanlines_text_rect.visible = SettingManager.get_value("Scanlines")

	# scanlines alpha is adjustable
	scanlines_text_rect.self_modulate.a = SettingManager.get_value("Scanlines Modulate Alpha")
	
	# listen for changes
	SettingManager.connect("setting_changed", self, "_on_setting_changed")
	# =============================================================================OPTIONS end
	

	# After init is loaded set to init menu
	# Godot 3 uses connect() instead of connect signal property
	init_menu.connect("load_completed", self, "_on_init_menu_loaded")
	init_menu.preload_scene()

	MenuManager.register(init_menu)
	
	#run_debug()
	#print("current user: ", DataManager.current_user)
	
	# For tracking current focus
	# Connect to GUIViewport's focus signal instead of root viewport
	GUIViewport.connect("gui_focus_changed", self, "_on_focus_changed")
	
	# Disable nav bar, enable it in init menu after all navbar menus are preloaded
	MenuManager.toggle_nav_buttons_disable(true)

# PASS INPUT TO VIEWPORT
func _input(event):
	if GUIViewport:
		GUIViewport.input(event)

# Separate function for the signal connection
func _on_init_menu_loaded(_scene):
	MenuManager.change_menu("init_menu")

func run_debug():
	var debug_script = load("res://db/scripts/debug.gd")
	var debug_instance = debug_script.new()
	add_child(debug_instance)

func _on_popup_closed():
	for child in popup_panel.get_children():
		child.queue_free()
	popup_panel.visible = false
	userSelectButton.grab_focus() # return focus to button

func _on_user_selected(user):
	DataManager.current_user = user
	userSelectButton.text = user.name
	print("Selected user:", user.name)	
	
func _on_focus_changed(node):
	current_focus = node
	if focus_light:
		focus_light.set_focus(node)
		#print(node)


# -------------------------
# APPLY SETTINGS TO SHADER
# -------------------------
func _update_crt_shader(params: Dictionary):
	if not screen_texture_rect or not screen_texture_rect.material:
		return
	var mat = screen_texture_rect.material
	if mat is ShaderMaterial:
		for key in params:
			mat.set_shader_param(key, params[key])


func _on_UserButton_pressed():
	# Remove existing popup if present
	for child in popup_panel.get_children():
		child.queue_free()

	# Instantiate popup
	var popup = user_popup_scene.instance()  # Godot 3 uses instance() instead of instantiate()
	
	# CONNECT SIGNALS - Godot 3 uses connect() method
	popup.connect("popup_closed", self, "_on_popup_closed")
	popup.connect("user_selected", self, "_on_user_selected")
	
	popup_panel.add_child(popup)

	popup_panel.visible = true	


func _change_resolution(res: Vector2):
	OS.window_size = res
	GUIViewport.size = res
	center_light._on_resolution_changed()
	

func _on_setting_changed(name: String, new_value):
	if name == "Resolution":
		_change_resolution(new_value)
		NotificationManager.notify("Resolution Changed")
	elif name == "Fullscreen":
		OS.window_fullscreen = new_value
	elif name == "Max FPS":
		Engine.target_fps = new_value
		NotificationManager.notify("FPS adjusted")
	elif name == "Center Light":
		center_light.visible = new_value
		canvas_modulate.visible = new_value
		NotificationManager.notify("Center light toggeld")
	elif name == "Focus Light":
		focus_light.visible = new_value
		focus_light.set_process(new_value)  
		NotificationManager.notify("Focus light toggeld")
	elif name == "Scanlines":
		scanlines_text_rect.visible = new_value
		NotificationManager.notify("Scanlines toggeld")
	elif name == "Scanlines Modulate Alpha":
		scanlines_text_rect.modulate.a = new_value
		NotificationManager.notify("Scanlines alpha adjusted")	
