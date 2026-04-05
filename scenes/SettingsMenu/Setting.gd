extends Resource
class_name Setting

enum ValueType {
	BOOL,
	INT,
	FLOAT,
	VECTOR2
}

var category: String
var name: String
var value_type: int

var bool_value := false
var int_value := 0
var float_value := 0.0
var vector2_value := Vector2()

var value_range := Vector2(0, 100)

signal value_changed(new_value)

func get_value():
	match value_type:
		ValueType.BOOL: return bool_value
		ValueType.INT: return int_value
		ValueType.FLOAT: return float_value
		ValueType.VECTOR2: return vector2_value

func set_value(v):
	match value_type:
		ValueType.BOOL:
			bool_value = v
		ValueType.INT:
			int_value = clamp(v, value_range.x, value_range.y)
		ValueType.FLOAT:
			float_value = clamp(v, value_range.x, value_range.y)
		ValueType.VECTOR2:
			vector2_value = v
	
	emit_signal("value_changed", get_value())
