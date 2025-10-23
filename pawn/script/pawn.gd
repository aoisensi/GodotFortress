@tool
@abstract
class_name GFPawn extends CharacterBody3D

@export var team: Team:
	set(value):
		if team == value:
			return
		team = value
		_on_changed_material_variant()
	get:
		return team

var base_model: PackedScene:
	set(value):
		if base_model == value:
			return
		base_model = value
		_on_changed_base_model()
	get:
		return base_model

var _model: GFModel


func _on_changed_base_model() -> void:
	if _model:
		remove_child(_model)
		_model.queue_free()

	if base_model:
		_model = base_model.instantiate()
		add_child(_model)
		_on_changed_material_variant()

func _on_changed_material_variant() -> void:
	match team:
		Team.RED:
			_model.material_variant = &'red'
		Team.BLUE:
			_model.material_variant = &'blue'
		_:
			_model.material_variant = &''


enum Team { NONE, SPECTATOR, RED, BLUE }
