class_name GFCharacterHead extends Node3D

const THIRDPERSON_CAMERA_FAR = 3.0

var is_thirdperson: bool:
	set(value):
		is_thirdperson = value
	get:
		return is_thirdperson

var _camera: Camera3D


func _init() -> void:
	_camera = Camera3D.new()
	_camera.name = &'@Camera'
	add_child(_camera)

func _ready() -> void:
	_on_changed_is_thirdperson()

func _on_changed_is_thirdperson() -> void:
	_camera.position = Vector3(0.0, 0.0, THIRDPERSON_CAMERA_FAR if is_thirdperson else 0.0)
