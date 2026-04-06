extends Node
class_name SettingsManager

signal setting_changed(name, new_value)  # name -> String with changed setting name

const SAVE_PATH := "user://settings.save"

var settings := {}              # name -> Setting
var settings_by_category := {}  # category -> [Setting]
var defaults := {}  			# name -> value


# Stored nodes for access in setting menu
var screen: TextureRect # (for shader material access)
var center_light: Light2D # (for center light toggle)
var canvas_modulate: CanvasModulate # (for center light toggle)
var focus_light: Light2D # (for focus light toggle)
var scanlines_text_rect: TextureRect # (for scanlines overlay)

# ========================
# INIT
# ========================
func _ready():
	#print("Settings path:", OS.get_user_data_dir())
	_create_all_settings()
	
	var existed = load_settings()
	
	# If file didn't exist OR something changed → save
	if not existed:
		save_settings()

# ========================
# DEFINE SETTINGS HERE
# ========================
func _create_all_settings():
	# GENERAL
	_add_bool("General", "Fullscreen", true)
	_add_vector2("General", "Resolution", Vector2(800, 480))	
	_add_int("General", "Max FPS", 24, Vector2(10, 120))
	# SCANLINES
	_add_bool("Scanlines", "Scanlines", true)
	_add_float("Scanlines", "Scanlines Modulate Alpha",0.18, Vector2(0.02,0.8))
	# LIGHTING
	_add_bool("Lighting","Center Light",true)
	_add_bool("Lighting","Focus Light",true)
	# SHADER
	_add_bool("Shader crt", "Shader toggle", true)
	_add_float("Shader crt", "Intensity",0.2, Vector2(0.05,1))
	_add_float("Shader crt", "Render resolution scale", 1,  Vector2(0.2, 1))
	_add_bool("Shader bleed", "Bleed toggle", true)
	_add_float("Shader bleed", "Bleed strenght",0.45, Vector2(0.1,1))
	_add_float("Shader bleed", "Bleed brightness threshold",0.1, Vector2(0.05,0.8))
	_add_int("Shader bleed", "Shift multiplier", 6, Vector2(2, 10))
	

# ========================
# INTERNAL HELPERS
# ========================
func _register(setting: Setting):
	settings[setting.name] = setting
	
	if not settings_by_category.has(setting.category):
		settings_by_category[setting.category] = []
	
	settings_by_category[setting.category].append(setting)

# ========================
# BUILDERS
# ========================
func _add_bool(category: String, name: String, default_value: bool):
	var s = Setting.new()
	s.category = category
	s.name = name
	s.value_type = Setting.ValueType.BOOL
	s.bool_value = default_value

	defaults[name] = default_value
	
	_register(s)

func _add_int(category: String, name: String, default_value: int, value_range: Vector2):
	var s = Setting.new()
	s.category = category
	s.name = name
	s.value_type = Setting.ValueType.INT
	s.int_value = default_value
	s.value_range = value_range
	defaults[name] = default_value
	
	_register(s)

func _add_float(category: String, name: String, default_value: float, value_range: Vector2):
	var s = Setting.new()
	s.category = category
	s.name = name
	s.value_type = Setting.ValueType.FLOAT
	s.float_value = default_value
	s.value_range = value_range

	defaults[name] = default_value
	
	_register(s)

func _add_vector2(category: String, name: String, default_value: Vector2):
	var s = Setting.new()
	s.category = category
	s.name = name
	s.value_type = Setting.ValueType.VECTOR2
	s.vector2_value = default_value

	defaults[name] = default_value
	
	_register(s)

# ========================
# PUBLIC API
# ========================
func get_setting(name: String) -> Setting:
	return settings.get(name, null)

func get_value(name: String):
	var s = get_setting(name)
	return s.get_value() if s else null

func set_value(name: String, value):
	var s = get_setting(name)
	if s:
		s.set_value(value)
		emit_signal("setting_changed", name, value)
		save_settings()  # auto-save

func get_by_category(category: String) -> Array:
	return settings_by_category.get(category, [])

# ========================
# SAVE / LOAD
# ========================
func save_settings():
	var data := {}
	
	for name in settings.keys():
		data[name] = settings[name].get_value()
	
	var file = File.new()
	if file.open(SAVE_PATH, File.WRITE) != OK:
		push_error("Failed to save settings")
		return
	
	file.store_var(data)
	file.close()

func load_settings() -> bool:
	var file = File.new()
	
	if not file.file_exists(SAVE_PATH):
		return false  # file missing
	
	if file.open(SAVE_PATH, File.READ) != OK:
		push_error("Failed to load settings")
		return false
	
	var data = file.get_var()
	file.close()
	
	var needs_resave := false
	
	for name in settings.keys():
		if data.has(name):
			settings[name].set_value(data[name])
		else:
			# New setting added → not in save file
			needs_resave = true
	
	# If save file had extra keys, we ignore them (fine)
	
	if needs_resave:
		save_settings()
	
	return true
