@tool
class_name GFModel extends Node3D

var material_variant: StringName:
	set(value):
		material_variant = value
		if is_node_ready():
			_on_changed_material_variant()
	get:
		return material_variant

@onready var skeleton: Skeleton3D = $Skeleton3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_on_changed_material_variant()

func _on_changed_material_variant() -> void:
	for child in skeleton.get_children():
		if child is not MeshInstance3D:
			continue
		_apply_material_variant_for_mesh(child)

func _apply_material_variant_for_mesh(instance: MeshInstance3D) -> void:
	for i in range(instance.mesh.get_surface_count()):
		var material := instance.mesh.surface_get_material(i)
		if not material.has_meta(&'material_variants'):
			instance.set_surface_override_material(i, null)
			continue
		var variants := material.get_meta(&'material_variants') as Dictionary
		instance.set_surface_override_material(i, variants.get(material_variant))
