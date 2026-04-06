extends Node
## Manages creation, persistence, and in-memory state of HypertrophySessionResource.
## Mirrors the pattern used by DataManager for programs and exercises.
##
## Add to your autoload list AFTER DataManager so current_user is available.


# ---------------------------------------------------------------------------
# Signals
# ---------------------------------------------------------------------------

signal session_started(session)
signal session_ended(session)
signal sessions_loaded()


# ---------------------------------------------------------------------------
# State
# ---------------------------------------------------------------------------

#const USER_DIR = "res://db/data/"
const USER_DIR = "user://db/data/"

## All sessions for the current user, loaded at startup / user switch.
var sessions: Array = []

## The session currently in progress, or null when idle.
var active_session = null


# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------

func _get_session_dir(user):
	return USER_DIR + user.id + "/sessions/"


# ---------------------------------------------------------------------------
# Load / Save
# ---------------------------------------------------------------------------

## Call this whenever DataManager.current_user changes (or on _ready).
func load_sessions(user):
	sessions.clear()
	active_session = null

	if user == null:
		return

	var dir_path = _get_session_dir(user)
	var dir = Directory.new()
	dir.make_dir_recursive(dir_path)

	if dir.open(dir_path) != OK:
		return

	dir.list_dir_begin()
	var file = dir.get_next()
	while file != "":
		if file.ends_with(".tres"):
			var session = ResourceLoader.load(dir_path + file)
			if session and session is HypertrophySessionResource:
				# Repair the back-reference lost during serialization
				for s in session.sets:
					s.session = session
				sessions.append(session)
				if session.is_active():
					active_session = session
		file = dir.get_next()

	emit_signal("sessions_loaded")


func save_session(session):
	
	if session.program == null or session.program.user == null:
		print("SessionManager: cannot save session — program or user is null.")
		return

	
	var dir_path = _get_session_dir(session.program.user)
	
	var dir = Directory.new()
	dir.make_dir_recursive(dir_path)
	
	var path = dir_path + session.program.id + "_" + str(session.timestamp_start) + ".tres"
	
	# Print details of sets to see if any are problematic
	for i in range(session.sets.size()):
		var s = session.sets[i]
		print("  Set ", i, ": exercise=", s.exercise, " set_number=", s.set_number, " weight=", s.weight, " reps=", s.reps, " timestamp=", s.timestamp)
		if s.exercise == null:
			print("    WARNING: Set has null exercise!")
		#if s.session != null:
			#print("    WARNING: Set has session reference! This might cause issues in Godot 3")
	
	var err = ResourceSaver.save(path, session)
	print("save_session: ResourceSaver.save returned with err = ", err)
	
	if err != OK:
		print("Error saving session: ", err)
	#else:
		#print("save_session: SUCCESS")


# ---------------------------------------------------------------------------
# Session lifecycle
# ---------------------------------------------------------------------------

## Creates a new session from a program, deep-copying its entries so they
## can be edited independently. Starts the timer immediately.
func start_session(program):
	if active_session != null:
		print("SessionManager: a session is already active. End it before starting a new one.")
		return active_session

	var session = HypertrophySessionResource.new()
	session.program = program
	session.timestamp_start = OS.get_unix_time()

	# Deep-copy each ProgramExerciseEntry so changes here never touch the program.
	for source_entry in program.get_sorted_entries():
		var copy = ProgramExerciseEntry.new()
		copy.order = source_entry.order
		copy.exercise_type = source_entry.exercise_type
		copy.exercise = source_entry.exercise   # ExerciseResource itself is shared (read-only data)
		session.entries.append(copy)

	active_session = session
	sessions.append(session)
	save_session(session)

	emit_signal("session_started", session)
	return session


## Marks the active session as finished and persists it.
func end_session():
	if active_session == null:
		print("SessionManager: no active session to end.")
		return

	active_session.timestamp_end = OS.get_unix_time()
	save_session(active_session)

	emit_signal("session_ended", active_session)
	active_session = null


# ---------------------------------------------------------------------------
# Entry editing during a session
# ---------------------------------------------------------------------------

## Swaps the exercise at order_index in the active session.
## Pass a new_type (ProgramExerciseEntry.ExerciseType) to also change the set type,
## or leave it null to keep the original.
func swap_exercise_in_active_session(order_index, new_exercise, new_type = null):
	if active_session == null:
		print("SessionManager: no active session.")
		return false

	var swapped = active_session.swap_exercise(order_index, new_exercise, new_type)
	if swapped:
		save_session(active_session)
	return swapped


# ---------------------------------------------------------------------------
# Set management
# ---------------------------------------------------------------------------

## Logs a new set for the given exercise in the active session.
## set_number defaults to next available — pass it explicitly if you need a specific slot.
## Returns the created ExerciseSetResource.
func log_set(exercise, weight, reps, set_number = -1):
	assert(active_session != null, "SessionManager: no active session to log a set into.")

	var s = ExerciseSetResource.new()
	s.session    = active_session
	s.exercise   = exercise
	s.set_number = set_number if set_number > 0 else active_session.get_set_count_for_exercise(exercise) + 1
	s.weight     = weight
	s.reps       = reps
	s.timestamp  = OS.get_unix_time()

	active_session.sets.append(s)
	save_session(active_session)
	return s


## Edits weight and reps on an already-logged set (identified by exercise + set_number).
## Returns false if the set was not found.
func edit_set(exercise, set_number, new_weight, new_reps):
	assert(active_session != null, "SessionManager: no active session.")

	for s in active_session.sets:
		if s.exercise == exercise and s.set_number == set_number:
			s.weight = new_weight
			s.reps   = new_reps
			save_session(active_session)
			return true
	return false


## Removes a logged set and re-numbers any higher sets for that exercise
## so set_number stays contiguous (1, 2, 3 …).
## Returns false if the set was not found.
func remove_set(exercise, set_number):
	assert(active_session != null, "SessionManager: no active session.")

	var before_size = active_session.sets.size()
	
	# Filter out the set to remove
	var filtered_sets = []
	for s in active_session.sets:
		if not (s.exercise == exercise and s.set_number == set_number):
			filtered_sets.append(s)
	active_session.sets = filtered_sets

	if active_session.sets.size() == before_size:
		return false  # nothing was removed

	# Re-number remaining sets for this exercise to close the gap.
	var remaining = active_session.get_sets_for_exercise(exercise)  # sorted by set_number
	for i in range(remaining.size()):
		remaining[i].set_number = i + 1

	save_session(active_session)
	return true


# ---------------------------------------------------------------------------
# Queries
# ---------------------------------------------------------------------------

## Returns all finished sessions that were built from the given program.
func get_sessions_for_program(program):
	print("\n=== get_sessions_for_program ===")
	var program_path = program.resource_path if program.resource_path else "Unnamed program"
	print("Program: ", program_path.get_file() if program_path != "Unnamed program" else program_path)
	print("Total sessions in storage: ", sessions.size())
	
	var filtered = []
	for s in sessions:
		var matches = s.program == program and not s.is_active()
		var session_path = s.resource_path if s.resource_path else "unsaved"
		print("  Session: ", session_path.get_file() if session_path != "unsaved" else session_path, 
			  " | Program matches: ", s.program == program,
			  " | is_active: ", s.is_active(),
			  " | Included: ", matches)
		if matches:
			filtered.append(s)
	
	print("\nFiltered results: ", filtered.size(), " sessions found")
	for i in range(filtered.size()):
		var session = filtered[i]
		var session_path = session.resource_path if session.resource_path else "unsaved"
		print("  [", i, "] Session: ", session_path.get_file() if session_path != "unsaved" else session_path,
			  " | Timestamp: ", session.timestamp_start,
			  " | Sets: ", session.sets.size())
	
	print("================================\n")
	
	return filtered


## Returns the most recent finished session for a program, or null.
func get_last_session_for_program(program):
	var filtered = get_sessions_for_program(program)
	if filtered.empty():
		return null
	filtered.sort_custom(self, "_sort_by_timestamp_desc")
	return filtered[0]

func _sort_by_timestamp_desc(a, b):
	return a.timestamp_start > b.timestamp_start


## Returns the average duration (in seconds) of the last N finished sessions for a program
## (N capped at 10). Returns -1 if no finished sessions are found.
func get_average_session_duration(program):
	print("\n=== get_average_session_duration ===")
	var program_path = program.resource_path if program.resource_path else "Unnamed program"
	print("Program: ", program_path.get_file() if program_path != "Unnamed program" else program_path)
	
	var finished = get_sessions_for_program(program)
	print("Total finished sessions: ", finished.size())
	
	if finished.empty():
		print("Result: No finished sessions found, returning -1")
		print("================================\n")
		return -1

	# Sort by timestamp_start descending (most recent first)
	finished.sort_custom(self, "_sort_by_timestamp_desc")
	print("Sessions sorted by timestamp (most recent first):")
	for i in range(min(3, finished.size())):
		print("  [", i, "] Timestamp: ", finished[i].timestamp_start, " | Duration: ", finished[i].get_duration(), " seconds")
	
	var sample_size = min(finished.size(), 10)
	var sample = []
	for i in range(sample_size):
		sample.append(finished[i])
	print("Sample size (capped at 10): ", sample_size)
	
	var total_duration = 0
	for i in range(sample.size()):
		var s = sample[i]
		var duration = s.get_duration()
		total_duration += duration
		print("  Session ", i, " duration: ", duration, " seconds")
	
	var average = total_duration / sample_size
	print("Total duration: ", total_duration, " seconds")
	print("Average duration: ", average, " seconds (", average / 60.0, " minutes)")
	print("================================\n")
	
	return average


## Returns every session in the given unix-time range (inclusive).
func get_sessions_in_range(from_ts, to_ts):
	var result = []
	for s in sessions:
		if s.timestamp_start >= from_ts and s.timestamp_start <= to_ts:
			result.append(s)
	return result


## Returns a Dictionary mapping every known muscle (from MuscleData) to its
## total set count within the given unix-time range.
## Keys are muscle name Strings, values are ints (0 if nothing was logged).
func get_volume_summary(from_ts, to_ts):
	var summary = {}
	for muscle in MuscleData.get_all_muscles():
		summary[muscle] = get_volume_for_muscle_in_range(muscle, from_ts, to_ts)
	return summary


## Returns the total number of sets logged for a given target muscle within a
## unix-time range (both bounds inclusive).
## Only finished sessions are counted — active sessions are excluded.
## [param target_muscle] should match ExerciseResource.target_muscle exactly (case-sensitive).
## [param from_ts] / [param to_ts] are unix timestamps (e.g. from OS.get_unix_time()).
func get_volume_for_muscle_in_range(target_muscle, from_ts, to_ts):
	var total_sets = 0
	for session in get_sessions_in_range(from_ts, to_ts):
		if session.is_active():
			continue
		for s in session.sets:
			if s.exercise != null and s.exercise.target_muscle == target_muscle:
				total_sets += 1
	return total_sets


## Returns the sets from the most recent session where the given exercise was logged.
## Matches exercises by id — not by identity — because exercises embedded in saved
## sessions are deserialized as new objects and will never pass an identity (==) check
## against the live program references.
func find_most_recent_sets(exercise):
	print("SessionManager.find_most_recent_sets: looking for exercise id=", exercise.id, " name=", exercise.name)
	print("SessionManager.find_most_recent_sets: scanning ", sessions.size(), " sessions")

	var all_sets = []
	for session in sessions:
		for s in session.sets:
			if s.exercise != null and s.exercise.id == exercise.id:
				all_sets.append(s)
			elif s.exercise == null:
				print("SessionManager.find_most_recent_sets: WARNING — set with null exercise found in session ts=", session.timestamp_start)

	print("SessionManager.find_most_recent_sets: found ", all_sets.size(), " total sets across all sessions")

	if all_sets.empty():
		print("SessionManager.find_most_recent_sets: no history found, returning empty")
		return []

	var latest_ts = 0
	var latest_session = null
	for s in all_sets:
		if s.session != null and s.session.timestamp_start > latest_ts:
			latest_ts = s.session.timestamp_start
			latest_session = s.session
		elif s.session == null:
			print("SessionManager.find_most_recent_sets: WARNING — set has null session back-reference, set_number=", s.set_number, " weight=", s.weight, " reps=", s.reps)

	var result = []
	if latest_session != null:
		print("SessionManager.find_most_recent_sets: latest session found at timestamp_start=", latest_session.timestamp_start)
		for s in all_sets:
			if s.session == latest_session:
				result.append(s)
	else:
		print("SessionManager.find_most_recent_sets: no valid session back-references — falling back to set.timestamp grouping")
		var fallback_ts = 0
		for s in all_sets:
			if s.timestamp > fallback_ts:
				fallback_ts = s.timestamp
		print("SessionManager.find_most_recent_sets: fallback latest set timestamp=", fallback_ts)
		for s in all_sets:
			if s.timestamp == fallback_ts:
				result.append(s)

	result.sort_custom(self, "_sort_by_set_number")
	# Remap set numbers to be contiguous from 1 regardless of what they were
	# in the original session — pre-population always starts fresh from set 1.
	for i in range(result.size()):
		result[i].set_number = i + 1

	print("SessionManager.find_most_recent_sets: returning ", result.size(), " sets")
	return result

func _sort_by_set_number(a, b):
	return a.set_number < b.set_number

## Returns arrays of weight, reps, and timestamps for sets of the given exercise within the last [time_back] seconds.
## Returns a dictionary: {"weights": Array[float], "reps": Array[int], "timestamps": Array[int]}
func find_top_sets_for_exercise_in_time_range(exercise, time_back):
	var now = OS.get_unix_time()
	var min_ts = now - time_back
	var weights = []
	var reps = []
	var timestamps = []
	for session in sessions:
		var top_set_found = false
		for s in session.sets:
			if top_set_found:
				break
			if s.exercise != null and s.exercise.id == exercise.id and s.timestamp >= min_ts:
				weights.append(s.weight)
				reps.append(s.reps)
				timestamps.append(s.timestamp)
				top_set_found = true
	return {"weights": weights, "reps": reps, "timestamps": timestamps}
