extends Resource
class_name HypertrophySessionResource

## The program this session was created from.
export var program: Resource

## Unix timestamps — end is 0 until the session is finished.
export var timestamp_start: int = 0
export var timestamp_end: int = 0

## Working copy of the program's exercise slots for this session.
## Each entry's .exercise can be swapped without touching the source program.
export var entries: Array = []

## All sets logged during this session across every exercise.
export var sets: Array = []


# ---------------------------------------------------------------------------
# Helpers — session state
# ---------------------------------------------------------------------------

## Duration in seconds. Returns 0 if the session has not ended yet.
func get_duration() -> int:
	if timestamp_end == 0:
		return 0
	return timestamp_end - timestamp_start


## Returns true while the session is still in progress.
func is_active() -> bool:
	return timestamp_start > 0 and timestamp_end == 0


# ---------------------------------------------------------------------------
# Helpers — entries (exercise slots)
# ---------------------------------------------------------------------------

## Returns entries sorted by their .order field.
func get_sorted_entries():
	var sorted = entries.duplicate()
	sorted.sort_custom(self, "_sort_by_order")
	return sorted

func _sort_by_order(a, b):
	return a.order < b.order

## Replaces the exercise at the given order slot with a new ExerciseResource.
## Preserves exercise_type unless new_type is supplied.
## Returns false if no entry with that order exists.
func swap_exercise(order_index, new_exercise, new_type = null):
	for entry in entries:
		if entry.order == order_index:
			entry.exercise = new_exercise
			if new_type != null:
				entry.exercise_type = new_type
			return true
	return false


# ---------------------------------------------------------------------------
# Helpers — sets
# ---------------------------------------------------------------------------

## Returns all logged sets for a specific exercise, sorted by set_number.
## If no sets exist yet, returns an array with one empty placeholder set
## (set_number = 1, weight = 0, reps = 0) so the UI always has a row to display.
func get_sets_for_exercise(exercise):
	var result = []
	for s in sets:
		if s.exercise == exercise:
			result.append(s)

	if result.empty():
		var placeholder = ExerciseSetResource.new()
		placeholder.session = self
		placeholder.exercise = exercise
		placeholder.set_number = 1
		return [placeholder]

	result.sort_custom(self, "_sort_by_set_number")
	return result

func _sort_by_set_number(a, b):
	return a.set_number < b.set_number

## Returns how many sets have been logged for a given exercise so far.
func get_set_count_for_exercise(exercise):
	var count = 0
	for s in sets:
		if s.exercise == exercise:
			count += 1
	return count
