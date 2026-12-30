extends Node
## Story flags, road points and the current objective. Everything that must survive a scene change lives here.

signal objective_changed(text: String)

var flags: Dictionary = {}
var retries := 0  # losses in the current area: each makes the next try a little gentler
var road_points := 0
var objective := ""

# --- sparks: the light enemies give back when they're beaten, and what the kettle sells for them ---------------

signal coins_changed(coins: int)
signal stats_changed(mend: bool)  # the brothers read their upgrades again (mend: and stand at full health)

## id: [name, what it does, price of each one in turn (the last price repeats for "mend" and "tea")]
const SHOP := {
	"mend": ["Warm up", "Health and shield back to full, both brothers.", [8]],
	"tea": ["Flask of tea", "Carry up to 3. Press [H] in a fight: half your health back.", [12]],
	"health": ["Bigger hearts", "+10 maximum health, both brothers. Up to 3.", [30, 45, 60]],
	"shield": ["Thicker coats", "+10 maximum shield, both brothers. Up to 3.", [25, 40, 55]],
}
const MAX_TEA := 3

var coins := 0:
	set(value):
		coins = value
		coins_changed.emit(value)
var tea := 0
var upgrades := {"health": 0, "shield": 0}


## What the next one costs, or -1 when there are no more to buy.
func price(id: String) -> int:
	var prices: Array = SHOP[id][2]
	if upgrades.has(id):
		return prices[upgrades[id]] if upgrades[id] < prices.size() else -1
	return -1 if id == "tea" and tea >= MAX_TEA else prices[0]


func buy(id: String) -> bool:
	var cost := price(id)
	if cost < 0 or cost > coins:
		return false
	coins -= cost
	if id == "tea":
		tea += 1
	elif upgrades.has(id):
		upgrades[id] += 1
	stats_changed.emit(id == "mend")
	return true


func set_objective(text: String) -> void:
	objective = text
	objective_changed.emit(text)


func reset() -> void:
	retries = 0
	flags = {}
	road_points = 0
	coins = 0
	tea = 0
	upgrades = {"health": 0, "shield": 0}
	set_objective("")


# --- the save file: which set you were in and what you had done when you entered it --------------------

var save_path := "user://save.json"  # the tests write somewhere else


var entry := {}    # how things stood when the current set was entered (Restart area goes back to it)
var pending := {}  # an entry the next main scene starts from, instead of showing the title


func snapshot(index: int) -> Dictionary:
	return {"index": index, "flags": flags.duplicate(true), "road_points": road_points, "objective": objective,
		"coins": coins, "tea": tea, "upgrades": upgrades.duplicate()}


## Takes over a snapshot or a saved game. JSON only knows floats, hence the int()s.
func restore(from: Dictionary) -> void:
	reset()
	flags = from.get("flags", {}).duplicate(true)
	road_points = int(from.get("road_points", 0))
	coins = maxi(int(from.get("coins", 0)), 0)
	tea = clampi(int(from.get("tea", 0)), 0, MAX_TEA)
	var bought: Variant = from.get("upgrades", {})
	for id in upgrades:
		upgrades[id] = clampi(int(bought.get(id, 0)) if bought is Dictionary else 0, 0, SHOP[id][2].size())
	set_objective(str(from.get("objective", "")))


func save(index: int) -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(snapshot(index)))


## The saved game, or {} if there is none (or it can't be read).
func saved() -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}
	var json := JSON.new()  # parse_string() would print an error for a damaged file
	json.parse(FileAccess.get_file_as_string(save_path))
	var data: Variant = json.data
	if not (data is Dictionary and data.get("flags") is Dictionary and data.get("index") is float):
		return {}
	data["index"] = int(data["index"])
	return data


func forget() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
