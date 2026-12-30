extends CharacterBody3D
## Walkable character: WASD / arrows / left stick move, Space / A jumps, follow camera behind.
## The camera turns with the right stick or by dragging with the right (outside fights) or middle mouse button.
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
var arm: SpringArm3D
var thawed_at := 0           # when a dialogue last let go: the press that closed it must not also jump
var looked_at := 0           # when the player last turned the camera
var frozen := false:  # true during dialogue: no input, no sliding
	set(value):
		frozen = value
		thawed_at = Time.get_ticks_msec()
		if value:
			look_home()  # hidden behind the scene camera: every scene starts looking north again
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
	arm = SpringArm3D.new()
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
	elif wants_jump() and can_move() and Time.get_ticks_msec() - thawed_at > 250:
		velocity.y = JUMP_VELOCITY
		Fx.sfx("jump", -9.0, randf_range(0.95, 1.08))

	var dir := move_dir().limit_length(1.0) if can_move() else Vector3.ZERO
	velocity.x = dir.x * SPEED * speed_scale() + push.x
	velocity.z = dir.z * SPEED * speed_scale() + push.z
	push = push.move_toward(Vector3.ZERO, 30.0 * delta)
	if dir:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.z), 0.25)
	move_and_slide()
	if controlled and not frozen:
		var turn := Pad.turned(Pad.look()) * Pad.LOOK_SPEED * delta
		if turn:
			look(turn)


func look(turn: Vector2) -> void:
	looked_at = Time.get_ticks_msec()
	arm.rotation.y = wrapf(arm.rotation.y - turn.x, -PI, PI)
	arm.rotation.x = clampf(arm.rotation.x - turn.y * 0.6, deg_to_rad(-55), deg_to_rad(-6))


func look_home() -> void:
	if arm:
		arm.rotation = Vector3(deg_to_rad(cam_pitch), 0, 0)


func wants_jump() -> bool:
	return controlled and Pad.jump_held()


func move_dir() -> Vector3:
	if not controlled:
		return ai_move
	return from_camera(Pad.walk(), arm)


## Stick or keys -> a direction on the ground, as seen from that camera.
static func from_camera(input: Vector2, view: Node3D) -> Vector3:
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, view.rotation.y)


## Overridden by combat (no walking mid-attack, while latched, knocked out...).
func can_move() -> bool:
	return not frozen


func speed_scale() -> float:
	return 1.0


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m
