extends Node

signal load_progress_changed(progress)
signal load_completed(scenes)
signal load_failed(path)

# ─── Config ─────────────────────────────────────────────
var scene_paths := [
	"res://scenes/3d/scene_whole_body.tscn",
	"res://scenes/3d/scene_arms.tscn",
	"res://scenes/3d/scene_legs.tscn",
]

# ─── State ──────────────────────────────────────────────
var is_loading := false
var is_loaded := false
var load_progress := 0.0

var _scenes: Array = []   # NOW stores INSTANCES (not PackedScene)
var _thread : Thread


# ─── Public API ─────────────────────────────────────────
func get_scenes() -> Array:
	return _scenes


func preload_scenes() -> void:
	if is_loaded:
		emit_signal("load_completed", _scenes)
		return
	if is_loading:
		return

	is_loading = true
	load_progress = 0.0
	_scenes.clear()

	_thread = Thread.new()
	_thread.start(self, "_load_on_thread")


func unload() -> void:
	for s in _scenes:
		if is_instance_valid(s):
			s.queue_free()
	_scenes.clear()

	is_loaded = false
	load_progress = 0.0


# ─── Loading Thread ─────────────────────────────────────
func _load_on_thread() -> void:
	var loaded_scenes: Array = []

	for i in range(scene_paths.size()):
		var path = scene_paths[i]
		var packed = ResourceLoader.load(path, "PackedScene")

		if packed == null:
			call_deferred("_finish_failed", path)
			return

		# 🔥 instantiate here
		var instance = packed.instance()
		instance.visible = false

		loaded_scenes.append(instance)

		var progress = float(i + 1) / scene_paths.size()
		call_deferred("_update_progress", progress)

	_scenes = loaded_scenes

	_thread.call_deferred("wait_to_finish")
	call_deferred("_finish_loaded")


func _update_progress(p: float) -> void:
	load_progress = p
	emit_signal("load_progress_changed", p)


func _finish_loaded() -> void:
	is_loading = false
	is_loaded = true
	load_progress = 1.0

	emit_signal("load_progress_changed", 1.0)
	emit_signal("load_completed", _scenes)


func _finish_failed(path: String) -> void:
	is_loading = false
	push_error("SceneRegistry: failed to load '%s'." % path)
	emit_signal("load_failed", path)
