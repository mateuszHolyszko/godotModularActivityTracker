extends Resource
class_name ExerciseSetResource

## The session this set belongs to.
var session: Resource  # Remove 'export' so it's not saved, not a problem in godot 4 but in 3 it causes circular reference issues when saving

## The exercise that was performed (mirrors the entry at log time,
## but stored directly so the set is self-contained even if the entry is later swapped).
export var exercise: Resource

## 1-based index within this exercise's sets for this session (1, 2, 3 …).
export var set_number: int = 1

export var weight: float = 0.0
export var reps: int = 0

## Unix timestamp of when this set was logged.
export var timestamp: int = 0
