class_name MeshKit
extends RefCounted
## Merges many coloured primitives into ONE mesh (one draw call), with the colours in the vertices.
## Everything we build by hand (characters, houses, props) goes through this: it keeps the web build fast.
## Use with shaders/toon.gdshader: vertex alpha below 1 means "this part glows".

var at := Transform3D.IDENTITY  # applied to everything added after it's set (e.g. a house's position)
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func is_empty() -> bool:
	return _verts.is_empty()


## glow: 0 = normal, 1 = full light source.
func add(mesh: PrimitiveMesh, xf: Transform3D, color: Color, glow := 0.0) -> void:
	var a := mesh.get_mesh_arrays()
	var full := at * xf
	var offset := _verts.size()
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	_verts.append_array(full * verts)
	_normals.append_array(Transform3D(full.basis.inverse().transposed(), Vector3.ZERO) * normals)
	var c := color
	c.a = 1.0 - clampf(glow, 0.0, 1.0)
	var colors := PackedColorArray()
	colors.resize(verts.size())
	colors.fill(c)
	_colors.append_array(colors)
	for i in a[Mesh.ARRAY_INDEX]:
		_indices.append(i + offset)


func box(size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO, glow := 0.0) -> void:
	var m := BoxMesh.new()
	m.size = size
	add(m, _xf(pos, rot), color, glow)


## A sphere squashed to the given radii.
func ball(radii: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO, glow := 0.0, sides := 14) -> void:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = sides
	m.rings = maxi(sides / 2, 3)
	add(m, _xf(pos, rot) * Transform3D(Basis.from_scale(radii), Vector3.ZERO), color, glow)


func tube(top: float, bottom: float, height: float, pos: Vector3, color: Color, rot := Vector3.ZERO, glow := 0.0,
		sides := 12) -> void:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 0
	add(m, _xf(pos, rot), color, glow)


## A round bar from a to b, thickness ra -> rb, with rounded ends.
func limb(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, glow := 0.0, sides := 9) -> void:
	var d := b - a
	var y := d.normalized()
	var side := Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT
	var x := y.cross(side).normalized()
	var m := CylinderMesh.new()
	m.top_radius = rb
	m.bottom_radius = ra
	m.height = d.length()
	m.radial_segments = sides
	m.rings = 0
	m.cap_top = false
	m.cap_bottom = false
	add(m, Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), color, glow)
	ball(Vector3.ONE * ra, a, color, Vector3.ZERO, glow, sides)
	ball(Vector3.ONE * rb, b, color, Vector3.ZERO, glow, sides)


func torus(inner: float, outer: float, pos: Vector3, color: Color, rot := Vector3.ZERO, glow := 0.0) -> void:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 18
	m.ring_segments = 8
	add(m, _xf(pos, rot), color, glow)


func prism(size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO, glow := 0.0) -> void:
	var m := PrismMesh.new()
	m.size = size
	add(m, _xf(pos, rot), color, glow)


func to_mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func build(material: Material, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = to_mesh()
	mi.material_override = material
	parent.add_child(mi)
	return mi


## The shared look: soft toon light + rim. Make one per thing that flashes, glows or greys by itself.
static func toon(rim := 0.35) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/toon.gdshader")
	mat.set_shader_parameter("rim", rim)
	return mat


func _xf(pos: Vector3, rot_deg: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(rot_deg * PI / 180.0), pos)


## A cone from root to tip: hair spikes, claws, flames.
func cone(root: Vector3, tip: Vector3, width: float, color: Color, glow := 0.0) -> void:
	var y := (tip - root).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = width
	m.height = root.distance_to(tip)
	m.radial_segments = 6
	m.rings = 0
	add(m, Transform3D(Basis(x, y, x.cross(y)), (root + tip) / 2.0), color, glow)


## A flat four-sided leaf or petal (corners in order). Needs a material that draws both sides.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var n := (at.basis * (b - a).cross(d - a)).normalized()
	var offset := _verts.size()
	for p in [a, b, c, d]:
		_verts.append(at * p)
		_normals.append(n)
		_colors.append(color)
	for i in [0, 1, 2, 0, 2, 3]:
		_indices.append(offset + i)
