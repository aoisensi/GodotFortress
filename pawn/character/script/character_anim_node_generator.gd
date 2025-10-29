@tool
class_name GFCharacterAnimNodeGenerator

static func generate(rule: GFCharacterRule) -> AnimationRootNode:
	return _generate_pose(rule, &'melee')

static func _generate_pose(rule: GFCharacterRule, posture: StringName) -> AnimationRootNode:
	var root := AnimationNodeStateMachine.new()

	var idle := AnimationNodeAnimation.new()
	root.add_node(&'Idle', idle)
	idle.animation = posture + &'_idle'

	var start_to_idle := AnimationNodeStateMachineTransition.new()
	start_to_idle.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	root.add_transition(&'Start', &'Idle', start_to_idle)

	var run := _generate_locomotion(rule, posture + &'_run')
	root.add_node(&'Run', run)

	var idle_to_run := AnimationNodeStateMachineTransition.new()
	idle_to_run.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	idle_to_run.advance_expression = 'anim_velocity'
	root.add_transition(&'Idle', &'Run', idle_to_run)

	var run_to_idle := AnimationNodeStateMachineTransition.new()
	run_to_idle.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	run_to_idle.advance_expression = 'not anim_velocity'
	root.add_transition(&'Run', &'Idle', run_to_idle)

	root.emit_changed()
	return root

static func _generate_locomotion(rule: GFCharacterRule, prefix: StringName) -> AnimationRootNode:
	var root := AnimationNodeBlendTree.new()

	var move := _generate_move(rule, prefix)
	root.add_node(&'Move', move)

	root.connect_node(&'output', 0, &'Move')

	root.emit_changed()
	return root

static func _generate_move(rule: GFCharacterRule, prefix: StringName) -> AnimationRootNode:
	var root := AnimationNodeBlendSpace2D.new()

	root.auto_triangles = false

	root.max_space = Vector2(rule.move_speed, rule.move_speed)
	root.min_space = -root.max_space

	var anim := AnimationNodeAnimation.new()
	anim.animation = prefix + &'center'
	anim.use_custom_timeline = true
	anim.loop_mode = Animation.LOOP_LINEAR
	root.add_blend_point(anim, Vector2.ZERO)

	const DIRECTIONS: Array[StringName] = [&'n', &'ne', &'e', &'se', &'s', &'sw', &'w', &'nw']

	for i in range(DIRECTIONS.size()):
		var dir := DIRECTIONS[i]
		var angle := -TAU / 8.0 * i
		var pos := Vector2.UP.rotated(angle)
		pos *= rule.move_speed
		anim = AnimationNodeAnimation.new()
		anim.animation = prefix + dir
		anim.use_custom_timeline = true
		anim.loop_mode = Animation.LOOP_LINEAR
		root.add_blend_point(anim, pos)

	for i in range(8):
		root.add_triangle(0, i + 1, 1 if i == 7 else i + 2)

	root.emit_changed()
	return root
