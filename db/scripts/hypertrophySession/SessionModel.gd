extends Object
class_name SessionModel

# ========================
# SIGNALS
# ========================

signal set_added(exercise_idx, set_res)
signal set_removed(exercise_idx, set_number)
signal set_edited(exercise_idx, set_number, set_res)

signal exercise_changed(exercise_idx)
signal exercise_added()

signal session_started(timestamp)
signal session_ended(timestamp)

signal model_reset()


# ========================
# DATA
# ========================

var session_resource
var program_template

var exercises: Array = []
var sets: Array = [] # Array[Array[ExerciseSetResource]] export so that its visible in the inspector for debugging

var start_time: int = 0
var end_time: int = 0

# Used so that exercises that are bodyweight can access this instead of quering the last measurement every time
var lastWeight = 0.0


# ========================
# INIT
# ========================

func _init(program):
	program_template = program
	session_resource = HypertrophySessionResource.new()

	exercises.clear()
	sets.clear()
	
	# Get last measurement safely
	var last_measurement = DataManager.get_last_measurement(DataManager.current_user)
	if last_measurement != null:
		lastWeight = last_measurement.weight
	else:
		lastWeight = 0.0

	for entry in program.get_sorted_entries():
		var exercise = entry.exercise
		exercises.append(exercise)
		sets.append([]) # Initialize empty sets for this exercise

		var history = SessionManager.find_most_recent_sets(exercise)

		for historic_set in history:
			var s = ExerciseSetResource.new()
			s.session = session_resource
			s.exercise = exercise
			s.set_number = historic_set.set_number
			s.weight = historic_set.weight
			s.reps = historic_set.reps
			s.timestamp = 0

			sets[-1].append(s)

		# If no history, append an extra set with timestamp = now, weight = 0, reps = 0
		if history.empty():
			var now = OS.get_unix_time()
			var extra_set = ExerciseSetResource.new()
			extra_set.session = session_resource
			extra_set.exercise = exercise
			extra_set.set_number = 1
			extra_set.weight = 0.0
			extra_set.reps = 0
			extra_set.timestamp = now
			sets[-1].append(extra_set)

	emit_signal("model_reset")


# ========================
# SESSION CONTROL
# ========================

func start_session(timestamp):
	start_time = timestamp
	emit_signal("session_started", timestamp)


func end_session(timestamp):
	end_time = timestamp
	emit_signal("session_ended", timestamp)


func finish_session():
	var now = OS.get_unix_time()
	end_time = now

	session_resource.timestamp_start = start_time
	session_resource.timestamp_end = now

	session_resource.sets.clear()

	for exercise_sets in sets:
		for s in exercise_sets:
			var keep = not ((s.weight == 0.0 and s.reps == 0) or s.timestamp == 0)
			if keep:
				session_resource.sets.append(s)

	session_resource.program = program_template

	emit_signal("session_ended", now)

	return session_resource


func abort_session():
	sets.clear()
	exercises.clear()
	start_time = 0
	end_time = 0

	session_resource = HypertrophySessionResource.new()

	emit_signal("model_reset")


# ========================
# SET OPERATIONS
# ========================

func add_set(exercise_idx, weight, reps, timestamp):
	var set_res = ExerciseSetResource.new()
	set_res.session = session_resource
	set_res.exercise = exercises[exercise_idx]
	set_res.set_number = sets[exercise_idx].size() + 1  
	set_res.weight = weight
	set_res.reps = reps
	set_res.timestamp = timestamp

	sets[exercise_idx].append(set_res)

	emit_signal("set_added", exercise_idx, set_res)


func remove_set(exercise_idx, set_number):
	var exercise_sets = sets[exercise_idx]

	var new_array = []
	var removed = false

	for s in exercise_sets:
		if s.set_number == set_number:
			removed = true
		else:
			new_array.append(s)

	sets[exercise_idx] = new_array

	if removed:
		emit_signal("set_removed", exercise_idx, set_number)


func edit_set(exercise_idx, set_number, new_weight, new_reps):
	sets[exercise_idx][set_number].weight = new_weight
	sets[exercise_idx][set_number].reps = new_reps
	sets[exercise_idx][set_number].timestamp = OS.get_unix_time()
	#print("ex id-",exercise_idx,"  set num:",set_number, "sets-",sets[exercise_idx][set_number])
	emit_signal("set_edited", exercise_idx, set_number, sets[exercise_idx][set_number])

func insert_exercise_at(idx: int, exercise):
	exercises.insert(idx, exercise)
	
	# Find most recent sets for the new exercise
	var history = SessionManager.find_most_recent_sets(exercise)
	var new_sets = []
	for historic_set in history:
		var s = ExerciseSetResource.new()
		s.session = session_resource
		s.exercise = exercise
		s.set_number = historic_set.set_number
		s.weight = historic_set.weight
		s.reps = historic_set.reps
		s.timestamp = 0
		new_sets.append(s)
	
	# If no history, append an extra set with timestamp = now, weight = 0, reps = 0
	if history.empty():
		var now = OS.get_unix_time()
		var extra_set = ExerciseSetResource.new()
		extra_set.session = session_resource
		extra_set.exercise = exercise
		extra_set.set_number = 1
		extra_set.weight = 0.0
		extra_set.reps = 0
		extra_set.timestamp = now
		new_sets.append(extra_set)
	
	sets.insert(idx, new_sets)
	emit_signal("exercise_added")

# ========================
# HELPERS
# ========================


func get_sets_for_exercise(exercise_idx):
	if sets[exercise_idx].empty():
		var exercise = exercises[exercise_idx]
		
		var empty_set = ExerciseSetResource.new()
		empty_set.session = session_resource
		empty_set.exercise = exercise
		empty_set.set_number = 1  # Since size is 0, size+1 = 1
		empty_set.weight = 0.0
		empty_set.reps = 0
		empty_set.timestamp = 0
		
		sets[exercise_idx].append(empty_set)
		emit_signal("set_added", exercise_idx, empty_set)
	
	return sets[exercise_idx]

func print_model():
	print("SessionModel: Current Exercises and Sets")
	for i in range(exercises.size()):
		var ex = exercises[i]
		print("  Exercise [", i, "]: ", ex.name if ex.has_method("name") else str(ex))
		for j in range(sets[i].size()):
			var s = sets[i][j]
			print("    Set [", j, "]: weight=", s.weight, ", reps=", s.reps, ", timestamp=", s.timestamp)

# ========================
# OPTIONAL
# ========================

func change_exercise(exercise_idx, new_exercise):
	exercises[exercise_idx] = new_exercise

	# Find most recent sets for the new exercise, similar to _init
	var history = SessionManager.find_most_recent_sets(new_exercise)
	var new_sets = []
	for historic_set in history:
		var s = ExerciseSetResource.new()
		s.session = session_resource
		s.exercise = new_exercise
		s.set_number = historic_set.set_number
		s.weight = historic_set.weight
		s.reps = historic_set.reps
		s.timestamp = 0
		new_sets.append(s)

	# If no history, append an extra set with timestamp = now, weight = 0, reps = 0
	if history.empty():
		var now = OS.get_unix_time()
		var extra_set = ExerciseSetResource.new()
		extra_set.session = session_resource
		extra_set.exercise = new_exercise
		extra_set.set_number = 1
		extra_set.weight = 0.0
		extra_set.reps = 0
		extra_set.timestamp = now
		new_sets.append(extra_set)

	sets[exercise_idx] = new_sets

	emit_signal("exercise_changed", exercise_idx)


# ========================
# EXPORT
# ========================

func to_resource_sets():
	var flat = []
	for exercise_sets in sets:
		for s in exercise_sets:
			flat.append(s)
	return flat
