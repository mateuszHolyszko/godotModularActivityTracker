extends Panel

var overview_menu = Menu.new("overview_menu", "res://scenes/OverviewMenu/overview.tscn", true)
var user_mesurment_menu = Menu.new("user_mesurment_menu", "res://scenes/OverviewMenu/MesurmentInput/MesurmentInput.tscn") # this one doesnt get bar since its submenu
var session_menu = Menu.new("session_menu", "res://scenes/SessionMenu/SessionMenu.tscn")
var program_menu = Menu.new("program_menu", "res://scenes/ProgramMenu/ProgramMenu.tscn", true)
var data_menu = Menu.new("data_menu", "res://scenes/DataMenu/DataMenu.tscn")
var settings_menu = Menu.new("settings_menu", "res://scenes/SettingsMenu/SettingsMenu.tscn")

onready var overview_bar: ProgressBar = $MC/VC/OverviewPanel/HC/OverviewBar
onready var model_3d_bar: ProgressBar = $MC/VC/Models3dPanel/HC/Models3dBar
onready var session_bar: ProgressBar = $MC/VC/SessionPanel/HC/SessionBar
onready var program_bar: ProgressBar = $MC/VC/ProgramPanel/HC/ProgramBar
onready var data_bar: ProgressBar = $MC/VC/DataPanel/HC/DataBar
onready var settings_bar: ProgressBar = $MC/VC/SettingsPanel/HC/SettingsBar

func _ready():
	# Wait for DataManager's ready signal
	#yield(DataManager, "ready_emitted")
	
	_setup_menu(overview_menu, overview_bar)
	overview_menu.connect("load_completed", self, "_on_overview_menu_loaded")
	user_mesurment_menu.connect("load_completed", self, "_on_user_measurement_menu_loaded")
	SceneRegistry3d.connect("load_completed", self, "_on_3d_registry_loaded")
	session_menu.connect("load_completed", self, "_on_session_menu_loaded")
	program_menu.connect("load_completed", self, "_on_program_menu_loaded")
	data_menu.connect("load_completed", self, "_on_data_menu_loaded")
	settings_menu.connect("load_completed", self, "_on_settings_menu_loaded")

func _on_overview_menu_loaded(_scene):
	_setup_menu(user_mesurment_menu, session_bar)

func _on_user_measurement_menu_loaded(_scene):
	_setup_3d_registry()

func _on_3d_registry_loaded(_scenes):
	_setup_menu_barless(session_menu)

func _on_session_menu_loaded(_scene):
	_setup_menu(program_menu, program_bar)

func _on_program_menu_loaded(_scene):
	_setup_menu(data_menu, data_bar)

func _on_data_menu_loaded(_scene):
	_setup_menu(settings_menu, settings_bar)

func _on_settings_menu_loaded(_scene):
	_after_all_loaded()

func _setup_menu(menu, bar):
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = 0.0
	menu.connect("load_progress_changed", self, "_on_menu_progress_changed", [menu, bar])
	menu.connect("load_completed", self, "_on_menu_loaded", [menu, bar])
	MenuManager.register(menu)
	menu.preload_scene()

func _on_menu_progress_changed(progress, menu, bar):
	bar.value = progress

func _on_menu_loaded(_scene, menu, bar):
	bar.value = 1.0
	
func _setup_menu_barless(menu):
	MenuManager.register(menu)
	menu.preload_scene()
	
func _setup_3d_registry():
	model_3d_bar.min_value = 0.0
	model_3d_bar.max_value = 1.0
	model_3d_bar.value = 0.0

	SceneRegistry3d.connect("load_progress_changed", self, "_on_3d_progress_changed")
	SceneRegistry3d.connect("load_completed", self, "_on_3d_completed")
	SceneRegistry3d.connect("load_failed", self, "_on_3d_failed")

	SceneRegistry3d.preload_scenes()

func _on_3d_progress_changed(progress):
	model_3d_bar.value = progress

func _on_3d_completed(_scenes):
	model_3d_bar.value = 1.0

func _on_3d_failed(path):
	print("3D scene failed: ", path)
	
func _after_all_loaded():
	# Enable nav bar
	MenuManager.toggle_nav_buttons_disable(false)
