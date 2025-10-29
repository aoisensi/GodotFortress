@tool
@abstract
class_name GFPawn extends CharacterBody3D

@export var team: Team:
	set(value):
		if team == value:
			return
		team = value
		if is_node_ready():
			_on_changed_material_variant()
	get:
		return team

var base_model: PackedScene:
	set(value):
		if base_model == value:
			return
		base_model = value
		if is_node_ready():
			_on_changed_base_model()
	get:
		return base_model

var _model: GFModel

var input_move: Vector2:
	set(value):
		if input_move == value:
			return
		if value.length_squared() > 1.0:
			value = value.normalized()
		input_move = value
		_on_changed_input_move()
	get:
		return input_move

var input_aim: Vector2:
	set(value):
		if input_aim == value:
			return
		input_aim = Vector2(value.x, clamp(value.y, -PI * 0.5, PI * 0.5))
		_on_changed_input_aim()


func _ready() -> void:
	_on_changed_base_model()
	_on_changed_material_variant()

func _on_changed_input_move() -> void:
	pass

func _on_changed_input_aim() -> void:
	pass

func _on_changed_base_model() -> void:
	if _model:
		remove_child(_model)
		_model.queue_free()

	if base_model:
		_model = base_model.instantiate()
		add_child(_model)
		_model.name = 'Model'
		_model.rotation = Vector3(0.0, PI, 0.0)
		_on_changed_material_variant()

func _on_changed_material_variant() -> void:
	if _model:
		match team:
			Team.RED:
				_model.material_variant = &'red'
			Team.BLUE:
				_model.material_variant = &'blue'
			_:
				_model.material_variant = &''


enum Team { NONE, SPECTATOR, RED, BLUE }
