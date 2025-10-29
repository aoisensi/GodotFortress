
@tool
class_name GFCharacterRule extends Resource

@export var id: StringName
@export var name: String

@export_category('Status')
@export var max_health: int = 150
@export var move_speed: float = 6.00 # mph

@export_category('Model')
@export var model: PackedScene
@export_tool_button('Generate Animation Node') var generate_animation_node_action = generate_animation_node
@export var animation_node: AnimationNode

@export_category('Firstperson')
@export var view_height: float = 1.36

func generate_animation_node() -> void:
	animation_node = GFCharacterAnimNodeGenerator.generate(self)
	emit_changed()
