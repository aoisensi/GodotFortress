class_name GFPlayerController extends GFController


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if event.is_action(&'esc'):
		get_tree().quit()

	if event is InputEventMouseMotion:
		pawn.input_aim += event.relative * TAU / (-360.0 * 6.0)

	if pawn is GFCharacter:
		_input_character(pawn, event)

func _input_character(_character: GFCharacter, _event: InputEvent) -> void:
	pass

func _physics_process(_delta: float) -> void:
	pawn.input_move = Input.get_vector(&'moveleft', &'moveright', &'forward', &'back')
