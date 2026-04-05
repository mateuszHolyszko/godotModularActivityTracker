extends ScrollContainer
class_name KeyboardScrollContainer
# ========================
# CONFIG
# ========================
export var scroll_step := 80.0     # how much each input adds
export var damping := 8.0          # how fast velocity slows down
export var max_speed := 800.0      # clamp velocity

# Tween config (tween is seperate system for set_scroll)
export var tween_time := 1.5
export var tween_trans := Tween.TRANS_CUBIC
export var tween_ease := Tween.EASE_OUT


# ========================
# STATE
# ========================
var velocity: float = 0.0

var tween: Tween = null
var tween_active := false
# ========================
# UPDATE
# ========================
func _process(delta):
	var vbar = get_v_scrollbar()
	if vbar == null:
		return

	# If tween is running → skip velocity system
	if tween_active:
		return

	# Apply velocity
	vbar.value += velocity * delta
	vbar.value = clamp(vbar.value, vbar.min_value, vbar.max_value)

	# Damping
	velocity = lerp(velocity, 0.0, damping * delta)

	if abs(velocity) < 1.0:
		velocity = 0.0

# ========================
# INPUT
# ========================
func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.scancode == KEY_COMMA or event.scancode == KEY_PERIOD:
			var focused = get_focus_owner()
			if focused is ValueInput and focused.editing:   ## IF focus is on ValueInput and we are editing it, consider it consumed, in godot 3 we cant just use unhandeld input here unfortunatley
				return
			if event.scancode == KEY_COMMA:
				add_scroll_input(-scroll_step)
			else:
				add_scroll_input(scroll_step)
			get_tree().set_input_as_handled()

# ========================
# BUFFER INPUT
# ========================
func add_scroll_input(amount: float):
	velocity += amount
	velocity = clamp(velocity, -max_speed, max_speed)

# ========================
# API
# ========================
func set_scroll(y, smooth := true):
	var vbar = get_v_scrollbar()
	if vbar == null:
		return
	var target = clamp(y, vbar.min_value, vbar.max_value)
	# Stop velocity
	velocity = 0.0
	# Kill existing tween
	if tween and is_instance_valid(tween):
		tween.stop_all()
		tween.queue_free()
		tween = null
	if not smooth:
		vbar.value = target
		tween_active = false
		return
	# Start tween
	tween_active = true
	tween = Tween.new()
	add_child(tween)
	tween.interpolate_property(vbar, "value", vbar.value, target, tween_time, tween_trans, tween_ease)
	tween.connect("tween_all_completed", self, "_on_tween_completed")
	tween.start()

func _on_tween_completed():
	tween_active = false
	if tween and is_instance_valid(tween):
		tween.queue_free()
