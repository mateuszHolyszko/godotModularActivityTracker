extends Control

onready var exitButton = $CurrentSceneContent/MC/HC/LeftPanel/MC/VC_Mesurments/ExitButton
onready var saveButton = $CurrentSceneContent/MC/HC/LeftPanel/MC/VC_Mesurments/SaveButton
onready var armsInput = $CurrentSceneContent/MC/HC/LeftPanel/MC/VC_Mesurments/HC_Arms/Arms
onready var chestInput = $CurrentSceneContent/MC/HC/LeftPanel/MC/VC_Mesurments/HC_Chest/Chest
onready var waistInput = $CurrentSceneContent/MC/HC/LeftPanel/MC/VC_Mesurments/HC_Waist/Waist
onready var thighInput = $CurrentSceneContent/MC/HC/LeftPanel/MC/VC_Mesurments/HC_Thigh/Thigh
onready var weightInput = $CurrentSceneContent/MC/HC/LeftPanel/MC/VC_Mesurments/HC_Weight/Weight
onready var rootContainter = $CurrentSceneContent

# Plot Elements
onready var optionButtonMesurmentQuery = $CurrentSceneContent/MC/HC/RightPanel/VC/PlotterInputsPanel/MC/HC/OptionButton
onready var plotter = $CurrentSceneContent/MC/HC/RightPanel/VC/PlotterPanel/MarginContainer/plot
onready var dayInput = $CurrentSceneContent/MC/HC/RightPanel/VC/PlotterInputsPanel/MC/HC/DayInputPanel/VBoxContainer/DayInput
onready var monthInput = $CurrentSceneContent/MC/HC/RightPanel/VC/PlotterInputsPanel/MC/HC/MonthInputPanel2/VBoxContainer/MonthInput
onready var yearInput = $CurrentSceneContent/MC/HC/RightPanel/VC/PlotterInputsPanel/MC/HC/YearInputPanel3/VBoxContainer/YearInput

# Maps option button index to measurement field name and color
const PLOT_OPTIONS = [
	{ "label": "Weight", "field": "weight", "color": Color(1, 1, 1, 1) },  # WHITE
	{ "label": "Arms",   "field": "arms",   "color": Color(0.68, 0.85, 0.90, 1) },  # LIGHT BLUE
	{ "label": "Chest",  "field": "chest",  "color": Color(0.80, 0.36, 0.36, 1) },  # INDIAN RED
	{ "label": "Waist",  "field": "waist",  "color": Color(1.0, 0.41, 0.71, 1) },  # HOT PINK
	{ "label": "Thigh",  "field": "thigh",  "color": Color(0.68, 0.80, 0.20, 1) },  # GREEN YELLOW
]

var overview = MenuManager.menus["overview_menu"]._instance

func _ready():
	#print(overview)
	exitButton.grab_focus()
	saveButton.connect("pressed", self, "_on_save_button_pressed")
	DataManager.connect("user_changed", self, "_on_user_changed")
	_set_inputs_enabled(DataManager.current_user != null)
	_load_last_measurement()

	# Populate option button from PLOT_OPTIONS
	optionButtonMesurmentQuery.clear()
	for opt in PLOT_OPTIONS:
		optionButtonMesurmentQuery.add_item(opt["label"])

	# Connect plot controls
	optionButtonMesurmentQuery.connect("item_selected", self, "_on_plot_inputs_changed")
	dayInput.connect("value_confirmed", self, "_on_plot_inputs_changed")
	monthInput.connect("value_confirmed", self, "_on_plot_inputs_changed")
	yearInput.connect("value_confirmed", self, "_on_plot_inputs_changed")

	_update_plot()


func _on_user_changed(user):
	_set_inputs_enabled(user != null)
	_load_last_measurement()
	_update_plot()


func _on_plot_inputs_changed(_val = null):
	_update_plot()


func _update_plot():
	plotter.clear()
 
	var user = DataManager.current_user
	if user == null:
		return
 
	var measurements = DataManager.get_measurements_in_range(
		user,
		int(dayInput.value),
		int(monthInput.value),
		int(yearInput.value)
	)
 
	if measurements.size() < 2:
		return
 
	# Sort by timestamp ascending - Godot 3 needs separate sort function
	measurements.sort_custom(self, "_sort_by_timestamp")
 
	var opt = PLOT_OPTIONS[optionButtonMesurmentQuery.get_selected_id()]
	var field = opt["field"]
 
	# Build shared timestamps array
	var timestamps = []
	for m in measurements:
		timestamps.append(float(m.timestamp))
 
	# Always plot the selected metric
	var values = []
	for m in measurements:
		values.append(float(m.get(field)))
	plotter.add_plot_line(timestamps, values, opt["color"], opt["label"])
 
	# If selected metric is not weight, also plot weight as reference
	if field != "weight":
		var weight_values = []
		for m in measurements:
			weight_values.append(float(m.weight))
		plotter.add_plot_line(timestamps, weight_values, Color(1, 1, 1, 1), "Weight")

func _sort_by_timestamp(a, b):
	return a.timestamp < b.timestamp

func _set_inputs_enabled(enabled):
	saveButton.disabled = !enabled
	armsInput.disabled  = !enabled
	chestInput.disabled = !enabled
	waistInput.disabled = !enabled
	thighInput.disabled = !enabled
	weightInput.disabled = !enabled


func _load_last_measurement():
	var last = DataManager.get_last_measurement(DataManager.current_user)
	if last == null:
		return

	armsInput.value   = last.arms
	armsInput.update_text()
	chestInput.value  = last.chest
	chestInput.update_text()
	waistInput.value  = last.waist
	waistInput.update_text()
	thighInput.value  = last.thigh
	thighInput.update_text()
	weightInput.value = last.weight
	weightInput.update_text()


func _on_SaveButton_pressed():
	var user = DataManager.current_user
	if user == null:
		print("mesurmentInput: No current_user set on DataManager.")
		return

	DataManager.add_measurement(
		user,
		armsInput.value,
		chestInput.value,
		waistInput.value,
		thighInput.value,
		weightInput.value
	)
	_on_plot_inputs_changed()
	overview._update_weight_label()
	NotificationManager.notify("Data Saved")


func _on_ExitButton_pressed():
	MenuManager.change_menu("overview_menu")
