@tool
class_name GFCharacter extends GFPawn

# https://developer.valvesoftware.com/wiki/Team_Fortress_2/Mapper%27s_Reference#Model_Sizes
const CHARACTER_CAPSULE_STAND_HEIGHT := 1.66
const CHARACTER_CAPSULE_DUCK_HEIGHT := 1.26
const CHARACTER_CAPSULE_RADIUS := 0.98
const CHARACTER_SPEED_BASE := 6.0

@export var rule: GFCharacterRule:
	set(value):
		if rule == value:
			return
		rule = value
		if is_node_ready():
			_on_changed_rule()
	get:
		return rule

var _animation_tree: AnimationTree
var _collision: CollisionShape3D
var _collision_shape: CapsuleShape3D
var _head: GFCharacterHead

var anim_velocity: Vector2:
	set(value):
		if anim_velocity != value:
			anim_velocity = value
			_on_changed_anim_velocity()
	get:
		return anim_velocity


func _init() -> void:
	_collision = CollisionShape3D.new()
	_collision.name = &'Collision'
	add_child(_collision)
	_collision_shape = CapsuleShape3D.new()
	_collision_shape.resource_local_to_scene = true
	_collision_shape.radius = CHARACTER_CAPSULE_RADIUS
	_collision.shape = _collision_shape
	_resize_collision(CHARACTER_CAPSULE_STAND_HEIGHT)

	_head = GFCharacterHead.new()
	_head.name = &'Head'
	add_child(_head)
	_head.is_thirdperson = true # tempolary

	_animation_tree = AnimationTree.new()
	_animation_tree.name = &'AnimationTree'
	add_child(_animation_tree)

func _ready() -> void:
	super._ready()
	_on_changed_rule()

func _physics_process(delta: float) -> void:
	var v := input_move * rule.move_speed
	anim_velocity = v
	anim_velocity.x = - anim_velocity.x
	v = v.rotated(-input_aim.x) * delta
	var motion := Vector3.ZERO
	motion.x = v.x
	motion.z = v.y
	move_and_collide(motion)

func _setup_animation() -> void:
	_animation_tree.root_node = '../Model'
	_animation_tree.anim_player = '../Model/AnimationPlayer'
	_animation_tree.advance_expression_base_node = '..'
	_animation_tree.tree_root = rule.animation_node.duplicate(true)

func _on_changed_input_aim() -> void:
	_model.rotation.y = input_aim.x + PI
	_head.rotation.x = input_aim.y
	_head.rotation.y = input_aim.x

func _resize_collision(height: float) -> void:
	_collision.position.y = height * 0.5
	_collision_shape.height = height

func _on_changed_rule() -> void:
	if not rule:
		return
	base_model = rule.model
	_head.position.y = rule.view_height
	_setup_animation()

func _on_changed_anim_velocity() -> void:
	const KEYS: Array[StringName] = [
		&'parameters/Run/Move/blend_position'
	]
	for key in KEYS:
		_animation_tree.set(key, anim_velocity)
