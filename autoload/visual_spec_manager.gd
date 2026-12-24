class_name VisualSpec
extends Node
## Gemini's design tokens and pictures (format: docs/VISUAL_SPEC.md). Both files are optional. Every lookup takes the
## game's own value as its fallback, so with no files nothing changes, and a bad value is warned about and ignored.
## All static: the UI, mesh and effect classes are static too. Uses no other autoload.

const SPEC_FILE := "data/visual_spec.json"
const MANIFEST_FILE := "assets/gemini_manifest.json"
const EXTENSIONS := ["png", "webp", "jpg", "jpeg"]

static var area := "default"  # the set being built or played (PrologueScene sets it)
static var _data := {}
static var _manifest := {}
static var _textures := {}
static var _loaded := false


## Debug builds can point VISUAL_SPEC_DIR at a folder holding test copies of data/ and assets/.
static func _root() -> String:
	var dir := OS.get_environment("VISUAL_SPEC_DIR") if OS.is_debug_build() else ""
	return "res://" if dir == "" else dir.path_join("")


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_data = _normalise(_read(_root() + SPEC_FILE))
	_manifest = _section(_read(_root() + MANIFEST_FILE), "assets")


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("VisualSpec: %s is not a JSON object, ignored" % path)
		return {}
	return json.data


## "The Porcelain Queen", "porcelain_queen" and "Porcelain Queen" are the same key.
static func _key(name: String) -> String:
	return name.to_lower().replace(" ", "_").replace("-", "_").trim_prefix("the_")


## Every key in the spec through _key, so display names work anywhere in the file.
static func _normalise(from: Dictionary) -> Dictionary:
	var out := {}
	for k in from:
		out[_key(str(k))] = _normalise(from[k]) if from[k] is Dictionary else from[k]
	return out


static func _section(from: Dictionary, name: String) -> Dictionary:
	var v: Variant = from.get(_key(name))
	if v is Dictionary:
		return v
	if v != null:
		push_warning("VisualSpec: \"%s\" should be an object, ignored" % name)
	return {}


static func area_spec(name: String) -> Dictionary:
	_load()
	var areas := _section(_data, "areas")
	return _section(areas, "default").merged(_section(areas, name), true)


static func character_spec(name: String) -> Dictionary:
	_load()
	return _section(_section(_data, "characters"), name)


static func ui_spec() -> Dictionary:
	_load()
	return _section(_data, "ui")


static func shader_spec() -> Dictionary:
	_load()
	return _section(_data, "shaders")


## A colour by dotted path, such as "combat.telegraph_red" or "ui.speakers.amoras". "#rrggbb" or "#rrggbbaa".
static func color(key: String, fallback: Color) -> Color:
	_load()
	var parts := key.split(".")
	var at := _data
	for i in parts.size() - 1:
		at = _section(at, parts[i])
	return pick(at, parts[-1], fallback)


## The same, from a dictionary one of the *_spec() calls returned.
static func pick(from: Dictionary, key: String, fallback: Color) -> Color:
	var v: Variant = from.get(key)
	if v == null:
		return fallback
	if v is String and Color.html_is_valid(v):
		return Color.html(v)
	push_warning("VisualSpec: \"%s\" is not a hex colour, ignored: %s" % [key, v])
	return fallback


static func flag(from: Dictionary, key: String, fallback: bool) -> bool:
	var v: Variant = from.get(key)
	if v is bool:
		return v
	if v != null:
		push_warning("VisualSpec: \"%s\" should be true or false, ignored: %s" % [key, v])
	return fallback


## A number held inside [lo, hi]: one wild fog density would white out the game.
static func number(from: Dictionary, key: String, fallback: float, lo: float, hi: float) -> float:
	var v: Variant = from.get(key)
	if v == null:
		return fallback
	if v is float or v is int:
		return clampf(v, lo, hi)
	push_warning("VisualSpec: \"%s\" is not a number, ignored: %s" % [key, v])
	return fallback


static func angle(from: Dictionary, key: String, fallback: Vector3) -> Vector3:
	var v: Variant = from.get(key)
	if v is Array and v.size() == 3 and v.all(func(n): return n is float or n is int):
		return Vector3(v[0], v[1], v[2])
	if v != null:
		push_warning("VisualSpec: \"%s\" should be [x, y, z] degrees, ignored" % key)
	return fallback


## A character's "primary" / "secondary" / "accent" / "emission" / "rim".
static func tint(who: String, key: String, fallback: Color) -> Color:
	return pick(character_spec(who), key, fallback)


static func has_asset(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


## The picture for a slot ("ui/store_banner", "skies/porcelain"), or null. The manifest may name its file;
## otherwise it is assets/<slot>.png (or webp, jpg).
static func texture(slot: String) -> Texture2D:
	_load()
	if _textures.has(slot):
		return _textures[slot]
	var paths: Array = []
	var named: Variant = _manifest.get(slot)
	if named is String:
		paths.append(named.replace("res://", _root()))
	for ext in EXTENSIONS:
		paths.append("%sassets/%s.%s" % [_root(), slot, ext])
	var found: Texture2D = null
	for path in paths:
		if not has_asset(path):
			continue
		if ResourceLoader.exists(path):  # imported (the only kind an exported game has)
			found = load(path) as Texture2D
		else:  # just dropped in, not imported yet
			var image := Image.load_from_file(path)
			if image:
				image.generate_mipmaps()
				found = ImageTexture.create_from_image(image)
		if found:
			break
		push_warning("VisualSpec: %s is not a picture, ignored" % path)
	_textures[slot] = found
	return found


## The colour drained land turns, if the spec names one.
static func set_drain_color(mat: ShaderMaterial, standard: Color) -> void:
	var c := color("combat.corruption_drain", color("shaders.drain_grey", standard))
	if c != standard:
		# only the hue counts: the shader already darkens drained land
		mat.set_shader_parameter("drain_tint", Vector3(c.r, c.g, c.b) * (1.25 / maxf(maxf(c.r, maxf(c.g, c.b)), 0.01)))
