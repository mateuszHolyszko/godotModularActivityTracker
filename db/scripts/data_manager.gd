extends Node
## ==== USER PART =====
signal user_changed(user)
signal ready_emitted

var users : Array = []
var current_user = null setget set_current_user

func set_current_user(value):
	current_user = value
	load_programs()
	emit_signal("user_changed", value)

#const USER_DIR = "res://db/data/"
const USER_DIR = "user://db/data/"

func _ready():
	var dir = Directory.new()
	dir.make_dir_recursive(USER_DIR)
	load_users()
	load_exercises()
	
	emit_signal("ready_emitted")

func load_users():
	users.clear()
	var dir = Directory.new()
	if dir.open(USER_DIR) != OK:
		return

	dir.list_dir_begin()

	var file = dir.get_next()

	while file != "":
		if file.ends_with(".tres"):
			var user = ResourceLoader.load(USER_DIR + file)
			users.append(user)

		file = dir.get_next()
		
func create_user(name):

	var user = UserResource.new()

	user.name = name
	user.id = str(OS.get_unix_time())

	ResourceSaver.save(USER_DIR + user.id + ".tres", user)

	users.append(user)

	return user
	
func save_user(user):

	var path = USER_DIR + user.id + ".tres"

	ResourceSaver.save(path, user)

func get_last_measurement(user):
	if user == null or user.measurements.empty():
		return null

	var last = user.measurements[0]
	for m in user.measurements:
		if m.timestamp > last.timestamp:
			last = m

	return last

func get_measurements_in_range(user, days_back = 0, months_back = 0, years_back = 0):
	var result = []
	if user == null or user.measurements.empty():
		return result

	var now_dict = OS.get_datetime()

	# Roll back the date
	var target_day   = now_dict.day
	var target_month = now_dict.month - months_back
	var target_year  = now_dict.year - years_back

	# Normalize months underflow
	while target_month <= 0:
		target_month += 12
		target_year -= 1

	# Convert to unix then subtract remaining days
	var from_timestamp = OS.get_unix_time_from_datetime({
		"year": target_year, "month": target_month, "day": target_day,
		"hour": 0, "minute": 0, "second": 0
	}) - days_back * 86400

	for m in user.measurements:
		if m.timestamp >= from_timestamp:
			result.append(m)

	return result


func add_measurement(user,
	arms,
	chest,
	waist,
	thigh,
	weight):

	var m = MeasurementResource.new()

	m.timestamp = OS.get_unix_time()
	m.arms = arms
	m.chest = chest
	m.waist = waist
	m.thigh = thigh
	m.weight = weight

	user.measurements.append(m)

	save_user(user)

## ==== Exercise Part
## Exercises are stored globally (not per-user) in a shared .tres file.

#const EXERCISE_PATH = "res://db/data/exercises.tres"
const EXERCISE_PATH = "user://db/data/exercises.tres"
 
## Holds all ExerciseResource objects at runtime.
var exercises: Array = []
 
 
func load_exercises():
	exercises.clear()
	if ResourceLoader.exists(EXERCISE_PATH):
		var container = ResourceLoader.load(EXERCISE_PATH)
		if container and container is ExerciseListResource:
			exercises = container.items.duplicate()
 
 
func save_exercises():
	var container = ExerciseListResource.new()
	container.items = exercises.duplicate()
	var err = ResourceSaver.save(EXERCISE_PATH, container)
	if err != OK:
		print("Error saving exercises: ", err)
 
 
func create_exercise(
	exercise_name,
	target_muscle,
	bodyweight,
	tension_profile,
	intensity,
	isolation,
	rep_min,
	rep_max
):
 
	var ex = ExerciseResource.new()
	ex.id             = str(OS.get_unix_time())
	ex.name           = exercise_name
	ex.target_muscle  = target_muscle
	ex.bodyweight     = bodyweight
	ex.tension_profile = tension_profile
	ex.intensity      = intensity
	ex.isolation      = isolation
	ex.rep_range      = Vector2(rep_min, rep_max)
 
	exercises.append(ex)
	save_exercises()
	return ex
 
 
func delete_exercise(exercise_id):
	var filtered = []
	for e in exercises:
		if e.id != exercise_id:
			filtered.append(e)
	exercises = filtered
	save_exercises()
 

func get_exercises_names_by_muscle(muscle):
	var names = []
	for e in exercises:
		if e.target_muscle == muscle:
			names.append(e.name)
	return names
 
func get_exercise_by_name(name):
	for e in exercises:
		if e.name == name:
			return e
	return null

func get_exercises_by_muscle(muscle):
	var result = []
	for e in exercises:
		if e.target_muscle == muscle:
			result.append(e)
	return result

func get_exercises_filtered(
	targetMuscle = null,
	isIsolation = null,
	curve = null,
	intensity = null,
	isbodyweight = null
):

	var result = []

	for e in exercises:

		if targetMuscle != null and e.target_muscle != targetMuscle:
			continue

		if isIsolation != null and e.isolation != isIsolation:
			continue

		if curve != null and e.tension_profile != curve:
			continue

		if intensity != null and e.intensity != intensity:
			continue

		if isbodyweight != null and e.bodyweight != isbodyweight:
			continue

		result.append(e)

	return result


## ==== Program Part ====
## Programs are stored per-user at res://db/data/{user_id}/programs/

var programs: Array = []


func _get_program_dir(user):
	return USER_DIR + user.id + "/programs/"


func load_programs():
	programs.clear()
	if current_user == null:
		return

	var dir_path = _get_program_dir(current_user)
	var dir = Directory.new()
	dir.make_dir_recursive(dir_path)

	if dir.open(dir_path) != OK:
		return

	dir.list_dir_begin()
	var file = dir.get_next()
	while file != "":
		if file.ends_with(".tres"):
			var program = ResourceLoader.load(dir_path + file)
			if program and program is HypertrophyProgramResource:
				programs.append(program)
		file = dir.get_next()


func save_program(program):
	var dir_path = _get_program_dir(program.user)
	var dir = Directory.new()
	dir.make_dir_recursive(dir_path)
	ResourceSaver.save(dir_path + program.id + ".tres", program)


func create_program(program_name):
	var program = HypertrophyProgramResource.new()
	program.id = str(OS.get_unix_time())
	program.name = program_name
	program.user = current_user

	programs.append(program)
	save_program(program)
	return program


func delete_program(program_id):
	for program in programs:
		if program.id == program_id:
			var path = _get_program_dir(program.user) + program_id + ".tres"
			var dir = Directory.new()
			dir.remove(path)
			break
	
	var filtered = []
	for p in programs:
		if p.id != program_id:
			filtered.append(p)
	programs = filtered


func add_exercise_to_program(
	program,
	exercise,
	exercise_type
):

	var entry = ProgramExerciseEntry.new()
	entry.exercise = exercise
	entry.exercise_type = exercise_type
	entry.order = program.entries.size()

	program.entries.append(entry)
	save_program(program)
	return entry


## Inserts a new exercise at a specific order position, shifting all existing
## entries at or after insert_order up by one to make room.
func add_exercise_at_order(
	program,
	exercise,
	exercise_type,
	insert_order
):

	# Shift all entries at or after insert_order up by one
	for e in program.entries:
		if e.order >= insert_order:
			e.order += 1

	## Update superset references that were shifted # Supersets need rework
	#for s in program.supersets:
	#	if s.order_a >= insert_order:
	#		s.order_a += 1
	#	if s.order_b >= insert_order:
	#		s.order_b += 1

	var entry = ProgramExerciseEntry.new()
	entry.exercise = exercise
	entry.exercise_type = exercise_type
	entry.order = insert_order

	program.entries.append(entry)
	save_program(program)
	return entry


func remove_exercise_from_program(program, order_index):
	# Remove any supersets that referenced this entry # Supersets need rework
	#var filtered_supersets = []
	#for s in program.supersets:
	#	if s.order_a != order_index and s.order_b != order_index:
	#		filtered_supersets.append(s)
	#program.supersets = filtered_supersets

	# Remove the entry
	var filtered_entries = []
	for e in program.entries:
		if e.order != order_index:
			filtered_entries.append(e)
	program.entries = filtered_entries

	# Re-number remaining entries and fix superset references
	var sorted = program.get_sorted_entries()
	for i in range(sorted.size()):
		var old_order = sorted[i].order
		sorted[i].order = i
		## Update any superset that referenced the old order value # Superset rework
		#for s in program.supersets:
		#	if s.order_a == old_order:
		#		s.order_a = i
		#	if s.order_b == old_order:
		#		s.order_b = i

	save_program(program)


func add_superset(
	program,
	order_a,
	order_b
):

	assert(abs(order_a - order_b) == 1, "Superset exercises must be adjacent")
	assert(program.is_valid(), "Program has invalid state before adding superset")

	var pair = ProgramSuperset.new()
	pair.order_a = order_a
	pair.order_b = order_b

	program.supersets.append(pair)
	save_program(program)
	return pair


func remove_superset(program, order_a, order_b):
	var filtered = []
	for s in program.supersets:
		if not (s.order_a == order_a and s.order_b == order_b):
			filtered.append(s)
	program.supersets = filtered
	save_program(program)


func get_programs_for_user(user):
	var result = []
	for p in programs:
		if p.user == user:
			result.append(p)
	return result

func get_program_muscle_overview(program):
	var overview = {}

	# Initialize all muscles with 0
	for muscle in MuscleData.get_all_muscles():
		overview[muscle] = 0

	if program == null:
		return overview

	# Count exercises
	for entry in program.entries:
		if entry.exercise == null:
			continue

		var muscle = entry.exercise.target_muscle

		if overview.has(muscle):
			overview[muscle] += 1
		else:
			# In case an exercise uses a muscle not in MUSCLE_COLORS
			overview[muscle] = 1

	return overview
