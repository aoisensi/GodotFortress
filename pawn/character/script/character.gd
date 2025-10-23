@tool
class_name GFCharacter extends GFPawn

# https://developer.valvesoftware.com/wiki/Team_Fortress_2/Mapper%27s_Reference#Model_Sizes
const CHARACTER_COLLISION_SIZE_STAND = Vector3(0.98, 1.66, 0.98)
const CHARACTER_COLLISION_SIZE_DUCK = Vector3(0.98, 1.26, 0.98)

@export var rule: GFCharacterRule:
	set(value):
		if rule == value:
			return
		rule = value
		_on_changed_rule()
	get:
		return rule

var _collision: CollisionShape3D
var _collision_shape: BoxShape3D


func _init() -> void:
	_collision = CollisionShape3D.new()
	_collision.name = &'Collision'
	add_child(_collision)
	_collision_shape = BoxShape3D.new()
	_collision_shape.resource_local_to_scene = true
	_collision_shape.size = CHARACTER_COLLISION_SIZE_STAND
	_collision.shape = _collision_shape

func _resize_collision(size: Vector3) -> void:
	_collision.position = Vector3(0.0, size.y * 0.5, 0.0)
	_collision_shape.size = size

func _on_changed_rule() -> void:
	_update_base_model()

func _update_base_model() -> void:
	base_model = rule.model if rule else null
