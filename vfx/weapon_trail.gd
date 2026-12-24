class_name WeaponTrail
extends MeshInstance3D
## A ribbon behind a moving blade: remembers where the blade's two ends were and joins them into a strip.
## (The engine's particle trails don't exist in the Compatibility renderer.) Set `active` while swinging.

const LENGTH := 10

var blade: Node3D
var low := Vector3.ZERO   # the ribbon's edges, in the blade's own space
var high := Vector3.UP
var color := Color("e8eef5")
var active := false
var _points: Array = []   # newest first: [low, high]
var _strip := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	mesh = _strip
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = VisualSpec.texture("vfx/trail")  # none: a plain ribbon
	material_override = mat


func _process(_delta: float) -> void:
	global_transform = Transform3D.IDENTITY
	if active:
		_points.push_front([blade.to_global(low), blade.to_global(high)])
		if _points.size() > LENGTH:
			_points.pop_back()
	elif not _points.is_empty():
		_points.pop_back()
	_strip.clear_surfaces()
	if _points.size() < 2:
		return
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _points.size():
		var k := 1.0 - float(i) / (_points.size() - 1)
		_strip.surface_set_color(Color(color, 0.0))
		_strip.surface_set_uv(Vector2(1.0 - k, 0.0))
		_strip.surface_add_vertex(_points[i][0])
		_strip.surface_set_color(Color(color, k * 0.6))
		_strip.surface_set_uv(Vector2(1.0 - k, 1.0))
		_strip.surface_add_vertex(_points[i][1])
	_strip.surface_end()
