extends Control

const EXERCISE_ROW_SCENE = preload("res://scenes/DataMenu/ExerciseRow.tscn")
const ROW_HEIGHT = 100

onready var scroll_content = $CurrentSceneContent/MC/VC/ScrollPanelContainer/ScrollContainer/ScrollContent
onready var addExButton = $CurrentSceneContent/MC/VC/HC/AddExButton

#Filters ====
onready var optionButtonTarget = $CurrentSceneContent/MC/VC/HC/InputPanelTarget/VC/InputTarget
onready var optionButtonIsolation = $CurrentSceneContent/MC/VC/HC/InputPanelIsolation/VC/InputIsolation
onready var optionButtonIntensity = $CurrentSceneContent/MC/VC/HC/InputPanelIntensity/VC/InputIntensity
onready var optionButtonCurve = $CurrentSceneContent/MC/VC/HC/InputPanelCurve/VC/InputCurve
onready var optionButtonBodyweight = $CurrentSceneContent/MC/VC/HC/InputPanelBodyweight2/VC/InputBodyWeight

func _ready():
	#optionButtonTarget.grab_focus()
	
	addExButton.connect("pressed", self, "_on_add_exercise_pressed")
	optionButtonTarget.connect("item_selected", self, "_on_filter_changed")
	optionButtonIsolation.connect("item_selected", self, "_on_filter_changed")
	optionButtonIntensity.connect("item_selected", self, "_on_filter_changed")
	optionButtonCurve.connect("item_selected", self, "_on_filter_changed")
	optionButtonBodyweight.connect("item_selected", self, "_on_filter_changed")

	_populate()

func _populate():
	for child in scroll_content.get_children():
		child.queue_free()

	var target = _option_to_value_string(optionButtonTarget)
	var isolation = _option_to_bool(optionButtonIsolation)
	var curve = _option_to_value_enum(optionButtonCurve)
	var intensity = _option_to_value_enum(optionButtonIntensity)
	var bodyweight = _option_to_bool(optionButtonBodyweight)

	var exercises = DataManager.get_exercises_filtered(
		target,
		isolation,
		curve,
		intensity,
		bodyweight
	)

	var count = exercises.size()
	scroll_content.rect_min_size.y = max(count, 1) * ROW_HEIGHT

	for exercise in exercises:
		var row = EXERCISE_ROW_SCENE.instance()
		scroll_content.add_child(row)
		row.load_exercise_resource(exercise)

func _on_add_exercise_pressed():
	scroll_content.rect_min_size.y += ROW_HEIGHT

	var row = EXERCISE_ROW_SCENE.instance()
	scroll_content.add_child(row)

	# Wait one frame for the row's _ready() to run before grabbing focus
	yield(get_tree(), "idle_frame")
	row.name_input.grab_focus()

func _option_to_bool(option):
	if option.get_selected_id() == -1:
		return null

	var text = option.get_item_text(option.get_selected_id())

	if text == "True":
		return true
	if text == "False":
		return false

	return null


func _option_to_value_enum(option):
	if option.get_selected_id() == -1:
		return null

	if option.get_item_text(option.get_selected_id()) == "All":
		return null

	return option.get_item_id(option.get_selected_id())


func _option_to_value_string(option):
	if option.get_selected_id() == -1:
		return null

	if option.get_item_text(option.get_selected_id()) == "All":
		return null

	return option.get_item_text(option.get_selected_id())
	
func _on_filter_changed(_index):
	_populate()
