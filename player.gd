extends CharacterBody3D
## Walkable character: WASD / arrows move, Space jumps, follow camera behind.
## Set `body` before adding to the tree to use your own visual (it turns to face the way you walk);
## otherwise a pink capsule is built. With `controlled = false` it walks along `ai_move` instead of the keys.

const SPEED := 5.0
const JUMP_VELOCITY := 4.5

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var body: Node3D
var cam: Camera3D
var cam_distance := 8.4  # how far behind the player the camera sits (closer when a wall is in the way)
var cam_pitch := -21.0
var controlled := true       # false: an AI drives it through ai_move
var ai_move := Vector3.ZERO  # direction (length 0..1) the AI wants to walk
var push := Vector3.ZERO     # knockback, lunges, dashes: added to the walk and fades out
var frozen := false:  # true during dialogue: no input, no sliding
	set(value):
		frozen = value
		velocity = Vector3.ZERO
		push = Vector3.ZERO


## Collision layers: 1 = world (houses, walls; the camera dodges these), 2 = characters, 3 = fight-only walls.
const LAYER_WORLD := 1
const LAYER_CHARACTERS := 2
const LAYER_FIGHT_WALLS := 4


func _ready() -> void:
	collision_layer = LAYER_CHARACTERS
	collision_mask = LAYER_WORLD | LAYER_CHARACTERS | LAYER_FIGHT_WALLS
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	shape.shape = capsule
	shape.position.y = 1.0
	add_child(shape)

	if body == null:
		var mesh := MeshInstance3D.new()
		mesh.mesh = CapsuleMesh.new()
		mesh.position.y = 1.0
		mesh.material_override = _mat(Color("ffb3c7"))
		var nose := MeshInstance3D.new()  # so you can see which way you face
		var nose_mesh := SphereMesh.new()
		nose_mesh.radius = 0.15
		nose_mesh.height = 0.3
		nose.mesh = nose_mesh
		nose.position = Vector3(0, 0.4, 0.45)
		nose.material_override = _mat(Color("ff6f91"))
		mesh.add_child(nose)
		body = mesh
	if body.get_parent() == null:
		add_child(body)

	# The CharacterBody itself never rotates (only `body` does), so the camera stays put behind the player.
	# A spring arm pulls the camera in when a wall is between it and the player (e.g. behind the bell tower).
	var arm := SpringArm3D.new()
	arm.position.y = 1.6
	arm.rotation_degrees.x = cam_pitch
	arm.spring_length = cam_distance
	arm.margin = 0.3
	arm.collision_mask = LAYER_WORLD  # not other characters or fight walls: only real walls pull the camera in
	var probe := SphereShape3D.new()
	probe.radius = 0.3
	arm.shape = probe
	arm.add_excluded_object(get_rid())
	add_child(arm)
	cam = Camera3D.new()
	cam.fov = 72
	cam.far = 2000.0
	arm.add_child(cam)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif controlled and can_move() and Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = JUMP_VELOCITY

	var dir := move_dir().limit_length(1.0) if can_move() else Vector3.ZERO
	velocity.x = dir.x * SPEED * speed_scale() + push.x
	velocity.z = dir.z * SPEED * speed_scale() + push.z
	push = push.move_toward(Vector3.ZERO, 30.0 * delta)
	if dir:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.z), 0.25)
	move_and_slide()


func move_dir() -> Vector3:
	if not controlled:
		return ai_move
	# shortcut: keys are read directly, move to InputMap actions when adding gamepad or rebinding.
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	input += Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	return Vector3(input.x, 0, input.y)


## Overridden by combat (no walking mid-attack, while latched, knocked out...).
func can_move() -> bool:
	return not frozen


func speed_scale() -> float:
	return 1.0


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m
