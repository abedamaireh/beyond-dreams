extends Node
## All sound goes through here: AudioManager.play_sfx("hit"), or Fx.sfx("hit") from anywhere.
## Every sound is made in code (filtered noise and soft tones, no beeps) when the game starts.
## To use a real recording, drop audio/<name>.ogg, .wav or .mp3 into the project: it replaces the made-up one.
## Or put it in audio/sfx/ under a name from FILES (several = one is picked at random each time).
## Voice clips (audio/voices/) and music (audio/music/) are optional: a missing file is just silence.

const RATE := 22050
const VOICES := 14
const REPEAT_MS := 35   # the same sound twice this close together is just louder, so skip it

## noise: how much hiss, low-passed from cut[0] to cut[1] (Hz). tone: sine from hz[0] to hz[1]. also: more partials.
## attack: share of the length spent fading in. curve: how fast it dies away. crackle: 0..1 broken-up static.
const SOUNDS := {
	"click": {"len": 0.06, "noise": 0.25, "cut": [2500, 900], "tone": 0.3, "hz": [420, 300], "attack": 0.05, "curve": 3.0},
	"chime": {"len": 1.1, "noise": 0.0, "cut": [800, 800], "tone": 0.22, "hz": [523, 523], "also": [1.5, 2.0, 3.01], "attack": 0.02, "curve": 3.5},
	"hover": {"len": 0.05, "noise": 0.1, "cut": [3000, 1500], "tone": 0.22, "hz": [620, 700], "attack": 0.1, "curve": 3.0},
	"confirm": {"len": 0.28, "noise": 0.05, "cut": [2500, 900], "tone": 0.35, "hz": [523, 784], "also": [2.0], "attack": 0.03, "curve": 2.5},
	"jump": {"len": 0.2, "noise": 0.4, "cut": [500, 1500], "tone": 0.25, "hz": [170, 330], "attack": 0.1, "curve": 2.2},
	"coin": {"len": 0.5, "noise": 0.0, "cut": [800, 800], "tone": 0.3, "hz": [1175, 1180], "also": [1.5, 2.0], "attack": 0.01, "curve": 4.0},
	"buy": {"len": 0.7, "noise": 0.0, "cut": [800, 800], "tone": 0.35, "hz": [523, 1047], "also": [1.25, 1.5], "attack": 0.02, "curve": 2.5},
	"heal": {"len": 0.9, "noise": 0.12, "cut": [900, 2400], "tone": 0.3, "hz": [392, 587], "also": [1.5], "attack": 0.3, "curve": 1.8},
	"swap": {"len": 0.35, "noise": 0.6, "cut": [700, 4200], "tone": 0.25, "hz": [260, 620], "attack": 0.25, "curve": 2.0, "crackle": 0.3},
	"down": {"len": 0.9, "noise": 0.45, "cut": [900, 90], "tone": 0.6, "hz": [190, 45], "attack": 0.01, "curve": 2.0},
	"shield_break": {"len": 0.45, "noise": 0.6, "cut": [6000, 900], "tone": 0.3, "hz": [980, 420], "also": [1.41, 2.7], "attack": 0.005, "curve": 3.5},
	"clang": {"len": 0.8, "noise": 0.4, "cut": [2600, 500], "tone": 0.5, "hz": [147, 140], "also": [2.4, 3.0], "attack": 0.01, "curve": 3.0},
	"footstep": {"len": 0.11, "noise": 0.5, "cut": [900, 250], "tone": 0.18, "hz": [95, 60], "attack": 0.05, "curve": 3.0},
	"whoosh": {"len": 0.24, "noise": 0.75, "cut": [500, 1700], "tone": 0.0, "hz": [100, 100], "attack": 0.45, "curve": 1.6},
	"sword": {"len": 0.28, "noise": 0.75, "cut": [1200, 3600], "tone": 0.03, "hz": [1900, 1500], "attack": 0.35, "curve": 2.0},
	"spear": {"len": 0.2, "noise": 0.75, "cut": [3800, 900], "tone": 0.0, "hz": [100, 100], "attack": 0.2, "curve": 2.2},
	"hit": {"len": 0.2, "noise": 0.7, "cut": [2600, 300], "tone": 0.75, "hz": [150, 48], "attack": 0.01, "curve": 3.0},
	"block": {"len": 0.22, "noise": 0.45, "cut": [1500, 400], "tone": 0.4, "hz": [230, 170], "also": [1.47, 2.3], "attack": 0.01, "curve": 4.0},
	"parry": {"len": 0.55, "noise": 0.25, "cut": [5000, 1500], "tone": 0.2, "hz": [880, 860], "also": [1.51, 2.76], "attack": 0.005, "curve": 5.0},
	"tell": {"len": 0.3, "noise": 0.3, "cut": [300, 900], "tone": 0.35, "hz": [120, 175], "attack": 0.6, "curve": 1.5},
	"static": {"len": 0.75, "noise": 0.9, "cut": [5200, 2400], "tone": 0.12, "hz": [110, 98], "attack": 0.02, "curve": 1.8, "crackle": 0.75},
	"thunderclap": {"len": 1.5, "noise": 1.0, "cut": [5500, 120], "tone": 0.6, "hz": [75, 32], "attack": 0.004, "curve": 3.2, "crackle": 0.3},
	"latch": {"len": 0.35, "noise": 0.6, "cut": [1200, 300], "tone": 0.4, "hz": [90, 150], "attack": 0.08, "curve": 2.2},
	"drain": {"len": 3.0, "noise": 0.45, "cut": [1400, 150], "tone": 0.3, "hz": [196, 92], "also": [1.5], "attack": 0.3, "curve": 1.2},
	"awaken": {"len": 1.9, "noise": 0.8, "cut": [350, 2800], "tone": 0.35, "hz": [98, 196], "also": [1.5, 2.0], "attack": 0.06, "curve": 2.2},
	"wind": {"len": 6.0, "noise": 0.5, "cut": [380, 380], "tone": 0.0, "hz": [100, 100], "loop": true},
	"room": {"len": 4.0, "noise": 0.3, "cut": [170, 170], "tone": 0.05, "hz": [60, 60], "loop": true},
}

## sound -> file names in audio/sfx/. A sound with no file uses the made-up one (or FALLBACK's).
const FILES := {
	"click": ["ui_click"], "confirm": ["ui_confirm"], "hover": ["ui_hover"],
	"footstep": ["footstep_dirt_1", "footstep_dirt_2", "footstep_dirt_3", "footstep_dirt_4"],
	"sword": ["sword_swing_1", "sword_swing_2", "sword_swing_3"], "sword_hit": ["sword_hit_1", "sword_hit_2", "sword_hit_3"],
	"spear": ["spear_swing_1", "spear_swing_2", "spear_swing_3"], "spear_hit": ["spear_hit_1", "spear_hit_2", "spear_hit_3"],
	"ignite": ["sword_ignite"], "hum": ["spear_static_hum"],
	"thunderclap": ["thunderclap"], "static": ["static_burst"], "latch": ["latch_jump"], "latch_throw": ["latch_throw"],
	"drain": ["greyout_drain"], "awaken": ["awakening_burst"], "wind": ["ambient_dream_wind"],
	"kettle": ["ambient_kettle"], "bell": ["bell_hum"], "scythe": ["boss_scythe"], "gas": ["boss_sleep_gas"],
	"bed_emberfall": ["bed_emberfall"], "bed_snooze": ["bed_snooze"], "bed_porcelain": ["bed_porcelain"], "bed_bell": ["bed_bell"], "bed_spire": ["bed_spire"],
	"sting_emberfall": ["sting_emberfall"], "sting_snooze": ["sting_snooze"], "sting_porcelain": ["sting_porcelain"], "sting_bell": ["sting_bell"], "sting_spire": ["sting_spire"],
	"detail_emberfall": ["detail_emberfall"], "detail_snooze": ["detail_snooze"], "detail_porcelain": ["detail_porcelain"], "detail_bell": ["detail_bell"], "detail_spire": ["detail_spire"],
}
const FALLBACK := {"sword_hit": "hit", "spear_hit": "hit", "latch_throw": "whoosh",
	"ignite": "awaken", "hum": "static", "scythe": "sword", "gas": "drain", "kettle": "detail_emberfall", "bell": "detail_bell",
	"bed_emberfall": "wind", "bed_snooze": "wind", "bed_porcelain": "wind", "bed_bell": "wind", "bed_spire": "wind",
	"sting_emberfall": "chime", "sting_snooze": "chime", "sting_porcelain": "chime", "sting_bell": "chime", "sting_spire": "chime"}
const LOOPED := ["wind", "room", "bed_emberfall", "bed_snooze", "bed_porcelain", "bed_bell", "bed_spire"]
## Each set's sound: the bed under it, its music, the sting (arriving, new objective), and a detail heard now and then.
const AREAS := {
	"real": {"bed": "room", "music": "prologue_real_world_theme"},
	"dream": {"bed": "wind", "music": "beyond_dreams_theme"},
	"emberfall": {"bed": "bed_emberfall", "music": "emberfall_snooze_theme", "sting": "sting_emberfall", "detail": "detail_emberfall"},
	"snooze_fields": {"bed": "bed_snooze", "music": "snooze_theme", "sting": "sting_snooze", "detail": "detail_snooze"},
	"porcelain": {"bed": "bed_porcelain", "music": "porcelain_theme", "sting": "sting_porcelain", "detail": "detail_porcelain"},
	"bell": {"bed": "bed_bell", "music": "bell_theme", "sting": "sting_bell", "detail": "detail_bell"},
	"spire": {"bed": "bed_spire", "music": "spire_theme", "sting": "sting_spire", "detail": "detail_spire"},
	"ending": {"bed": "room", "music": "finale_theme"},
}
## No file for a track: play this one instead. If that is missing too, a drone made in code.
const MUSIC_FALLBACK := {"fight_theme": "boss_theme", "boss_theme": "fight_theme", "snooze_theme": "emberfall_snooze_theme",
	"porcelain_theme": "emberfall_snooze_theme", "bell_theme": "emberfall_snooze_theme", "spire_theme": "beyond_dreams_theme"}
const DRONE := {"len": 4.0, "noise": 0.08, "cut": [200, 200], "tone": 0.4, "hz": [110, 110], "also": [1.5, 2.0], "loop": true}
## How people sound when a line has no recording: pitch (Hz), seconds per syllable, breath, crackle.
const SPEECH := {
	"Amoras": [172, 0.075, 0.05], "Momoras": [118, 0.105, 0.03], "The Collector": [92, 0.165, 0.35], "Pip": [335, 0.07, 0.05],
	"Auntie Antenna": [214, 0.09, 0.08], "Tallow": [262, 0.075, 0.04], "Sir Napsalot": [80, 0.15, 0.2], "Marrow": [106, 0.125, 0.12],
	"Drowseman": [62, 0.2, 0.4], "Juniper": [236, 0.085, 0.1, 0.6], "Chip": [430, 0.065, 0.02], "Lantern-Witch": [186, 0.125, 0.3],
	"Porcelain Queen": [248, 0.115, 0.1], "Hollow Keeper": [55, 0.22, 0.3], "Old Kettler": [97, 0.13, 0.18], "Wren": [203, 0.09, 0.06],
}
## How the computer's own voice (or the browser's) reads each speaker's lines: man / woman (m2: a second man,
## where there is one), pitch, speed.
const TALK := {
	"Amoras": ["m", 1.15, 1.15], "Momoras": ["m2", 0.95, 1.05], "The Collector": ["m", 0.55, 0.85], "Pip": ["f", 1.7, 1.2],
	"Auntie Antenna": ["f", 0.75, 0.95], "Tallow": ["f", 1.25, 1.2], "Sir Napsalot": ["m2", 0.7, 0.9], "Marrow": ["m", 0.8, 0.85],
	"Drowseman": ["m", 0.3, 0.6], "Juniper": ["f", 1.4, 1.0], "Chip": ["f", 2.0, 1.4], "Lantern-Witch": ["f", 0.6, 0.85],
	"Porcelain Queen": ["f", 1.0, 0.8], "Hollow Keeper": ["m", 0.2, 0.6], "Old Kettler": ["m2", 0.6, 0.8], "Wren": ["f", 1.1, 1.0],
}
const MEN := ["david", "mark", "guy", "george", "daniel", "james", "ryan", "alex", "fred", "male"]  # in voice names
const WOMEN := ["zira", "female", "hazel", "susan", "samantha", "aria", "jenny", "karen", "victoria", "eva"]
const LETTERS_PER_SECOND := 14.0  # roughly, at speed 1

const MUSIC_DB := -12.0
const DUCK_DB := -22.0  # music while somebody is talking

var streams := {}  # sound -> Array of takes
var voice: AudioStreamPlayer
var music: AudioStreamPlayer
var music_name := ""
var duck_tween: Tween
var volume := {"Music": 1.0, "SFX": 1.0, "Voice": 1.0}  # from the settings page
const BASE_DB := {"Music": MUSIC_DB, "SFX": -7.0, "Voice": 0.0}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var last_played := {}
var bed: AudioStreamPlayer   # the ambience under everything
var bed_name := ""
var area := ""
var detail_in := 20.0        # seconds until the area's detail is heard again
var babble: AudioStreamPlayer   # speech made in code
var read_aloud := true       # settings: real words, or only the made-up syllables
var talk_left := 0.0         # seconds the spoken line still needs, about
var talked := 0.0
var syllables := {}          # speaker -> [three vowels]
var saying := ""             # the line being babbled
var saying_who := ""
var said := 0.0              # seconds into it
var saying_for := 0.0        # how long it takes to type
var next_syllable := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the pause menu has sounds too
	for bus in ["SFX", "Ambience", "Music", "Voice"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())  # many hits at once never clip
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), BASE_DB["SFX"])
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), -15.0)
	for i in VOICES:
		var v := AudioStreamPlayer.new()
		v.bus = "SFX"
		add_child(v)
		voices.append(v)
	bed = AudioStreamPlayer.new()
	bed.bus = "Ambience"
	add_child(bed)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), MUSIC_DB)
	voice = AudioStreamPlayer.new()
	voice.bus = "Voice"
	voice.finished.connect(_duck.bind(false))
	add_child(voice)
	babble = AudioStreamPlayer.new()
	babble.bus = "Voice"
	babble.volume_db = -11.0
	add_child(babble)
	var names := SOUNDS.keys()
	names.append_array(FILES.keys().filter(func(n): return not SOUNDS.has(n)))
	for sound in names:  # one per frame, so the game's first frame isn't held up
		var takes := _load_takes(sound)
		if takes.is_empty():
			continue
		streams[sound] = takes
		if sound == bed_name:
			bed.stream = takes[0]
			bed.play()
		await get_tree().process_frame


func play_sfx(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var takes: Array = streams.get(sound, streams.get(FALLBACK.get(sound, ""), []))
	if takes.is_empty() or volume_db < -40.0 or DialogueManager.skipping:  # skipped beats don't all sound at once
		return
	var now := Time.get_ticks_msec()
	if now - last_played.get(sound, -1000) < REPEAT_MS:
		return
	last_played[sound] = now
	var v := voices[next_voice]
	next_voice = (next_voice + 1) % VOICES
	v.stream = takes.pick_random()
	v.volume_db = volume_db
	v.pitch_scale = pitch
	v.play()


func _process(delta: float) -> void:
	if talk_left > 0.0 and get_tree().paused != DisplayServer.tts_is_paused():
		if get_tree().paused:
			DisplayServer.tts_pause()
		else:
			DisplayServer.tts_resume()
	if get_tree().paused:
		return
	_speak(delta)
	if talk_left > 0.0:
		talked += delta
		talk_left = maxf(talk_left - delta, 0.05)
		if talked > 0.6 and not DisplayServer.tts_is_speaking():  # it needs a moment to begin
			talk_left = 0.0
			_duck(false)
	detail_in -= delta
	if detail_in <= 0.0:
		detail_in = randf_range(14.0, 30.0)
		if not DialogueManager.is_active() and AREAS.get(area, {}).has("detail"):
			play_sfx(AREAS[area]["detail"], -13.0, randf_range(0.94, 1.06))


## Entering a set: its bed, its music and its sting.
func enter_area(key: String) -> void:
	area = key
	detail_in = randf_range(8.0, 16.0)
	ambience(AREAS[key]["bed"])
	play_music(AREAS[key]["music"])
	if AREAS[key].has("sting"):
		play_sfx(AREAS[key]["sting"], -5.0)


## A new objective, in the area's own voice.
func objective_sting() -> void:
	play_sfx(AREAS.get(area, {}).get("sting", "chime"), -11.0)


## Back to exploring, after a fight.
func area_music(fade_time := 3.0) -> void:
	if AREAS.has(area):
		play_music(AREAS[area]["music"], fade_time)


## The quiet loop under a scene: "wind" in the dream, "room" in the real world.
func ambience(sound: String) -> void:
	if sound == bed_name:
		return
	bed_name = sound
	bed.stop()
	if not streams.has(sound):
		sound = FALLBACK.get(sound, "")
	if streams.has(sound):
		bed.stream = streams[sound][0]
		bed.play()


## One voice at a time: a new line cuts the last one off. Returns the clip's length, 0 if there is no clip.
func play_voice(clip_path: String) -> float:
	stop_voice()
	if clip_path == "" or not ResourceLoader.exists(clip_path):
		return 0.0
	voice.stream = load(clip_path)
	voice.play()
	_duck(true)
	return voice.stream.get_length()


## A line with no recording, read out by the system. False when that is off or there is no voice for it.
func read_line(who: String, line: String) -> bool:
	if Lang.arabic() or not read_aloud or who == "" or line == "" or DialogueManager.skipping or volume["Voice"] <= 0.0:
		return false
	var how: Array = TALK.get(who, ["m", 1.0, 1.0])
	var id := _system_voice(how[0])
	if id == "":
		return false
	DisplayServer.tts_speak(line, id, int(volume["Voice"] * 85.0), how[1], how[2], 0, true)
	talked = 0.0
	talk_left = line.length() / (LETTERS_PER_SECOND * how[2]) + 0.6
	_duck(true)
	return true


## Asked for every line (never in Arabic: the voices picked here read English): a browser only knows its voices a moment after the page has loaded.
func _system_voice(kind: String) -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var any := ""
	var men: Array[String] = []
	for v: Dictionary in DisplayServer.tts_get_voices():
		if not str(v["language"]).begins_with("en"):
			continue
		var called := str(v["name"]).to_lower()
		var woman := WOMEN.any(func(n): return n in called)
		if kind == "f" and woman:
			return v["id"]
		if kind != "f" and not woman and MEN.any(func(n): return n in called):
			men.append(v["id"])
		if any == "":
			any = v["id"]
	if not men.is_empty():
		return men[-1] if kind == "m2" else men[0]
	return any


## A line with no recording: soft syllables in the speaker's own pitch for as long as it takes to type.
func babble_line(who: String, line: String, seconds: float) -> void:
	hush()
	if who == "" or line == "" or DialogueManager.skipping:
		return
	saying_who = who
	saying = line
	said = 0.0
	saying_for = maxf(seconds, 0.01)
	next_syllable = 0.0
	_duck(true)


## The line is fully on screen: the made-up voice stops (a recording plays on).
func hush() -> void:
	if saying != "":
		saying = ""
		_duck(false)


func _speak(delta: float) -> void:
	if saying == "":
		return
	said += delta
	if said >= saying_for:
		hush()
		return
	if said < next_syllable:
		return
	var how := speech_of(saying_who)
	next_syllable = said + float(how[1])
	var letter := saying[mini(int(said / saying_for * saying.length()), saying.length() - 1)].to_lower()
	if letter in " .,!?-:;\"'()[]":
		return  # a breath between words
	if not syllables.has(saying_who):
		syllables[saying_who] = [_syllable(how, 750.0), _syllable(how, 480.0), _syllable(how, 1150.0)]
	babble.stream = syllables[saying_who][letter.unicode_at(0) % 3]
	babble.pitch_scale = 0.93 + 0.022 * (letter.unicode_at(0) % 7) + (0.12 if saying.ends_with("?") and said > saying_for * 0.75 else 0.0)
	babble.play()


## Anyone not in the list still gets a voice of their own, from their name.
func speech_of(who: String) -> Array:
	return SPEECH.get(who, [130 + absi(who.hash()) % 190, 0.09, 0.08])


## One vowel: a soft buzz whose overtones are loudest round `formant` Hz.
func _syllable(how: Array, formant: float) -> AudioStreamWAV:
	var hz: float = how[0]
	var n := int(clampf(float(how[1]) * 1.15, 0.08, 0.2) * RATE)
	var amps: Array[float] = []
	var total := 0.0
	for p in range(1, 9):
		amps.append((1.0 / p) * (0.35 + 2.0 * exp(-pow((p * hz - formant) / 320.0, 2.0))))
		total += amps[-1]
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var phase := 0.0
	var breath := 0.0
	var gate := 1.0
	for i in n:
		var t := float(i) / n
		phase += TAU * hz * (1.04 - 0.09 * t) / RATE
		var s := 0.0
		for p in amps.size():
			s += sin(phase * (p + 1)) * amps[p]
		breath += (randf_range(-1.0, 1.0) - breath) * 0.3
		if how.size() > 3 and i % 70 == 0:
			gate = 0.25 if randf() < how[3] else 1.0
		s = (s / total * 1.5 + breath * float(how[2])) * gate * minf(t * 7.0, 1.0) * pow(1.0 - t, 1.2)
		bytes.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 26000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


func stop_voice() -> void:
	hush()
	if talk_left > 0.0:
		talk_left = 0.0
		if DisplayServer.tts_is_paused():
			DisplayServer.tts_resume()
		DisplayServer.tts_stop()
		_duck(false)
	if voice.playing:
		voice.stop()
		_duck(false)


func voice_left() -> float:
	return maxf(voice.stream.get_length() - voice.get_playback_position(), 0.0) if voice.playing else talk_left


## Crossfades to audio/music/<track>.ogg|mp3|wav, looping. No such file: the old track just fades out.
func play_music(track: String, fade_time := 1.5) -> void:
	if track == music_name:
		return
	stop_music(fade_time)
	music_name = track
	var path := _find("res://audio/music/" + track)
	if path == "":
		path = _find("res://audio/music/" + MUSIC_FALLBACK.get(track, track))
	var made := path == "" and MUSIC_FALLBACK.has(track)
	if path == "" and not made:
		return
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	music.stream = _make(DRONE) if made else _looped(load(path))
	music.volume_db = -40.0
	add_child(music)
	music.play()
	music.create_tween().tween_property(music, "volume_db", 0.0, maxf(fade_time, 0.05))


func stop_music(fade_time := 1.5) -> void:
	music_name = ""
	if music == null:
		return
	var t := music.create_tween()
	t.tween_property(music, "volume_db", -60.0, maxf(fade_time, 0.05))
	t.tween_callback(music.queue_free)
	music = null


## The player's setting (0..1) on top of the mix's own level.
func set_volume(bus: String, v: float) -> void:
	volume[bus] = v
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), BASE_DB[bus] + _setting_db(bus))


func _setting_db(bus: String) -> float:
	return linear_to_db(maxf(volume[bus], 0.0001))


func _duck(on: bool) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if duck_tween:
		duck_tween.kill()
	duck_tween = create_tween()
	duck_tween.tween_method(func(db: float): AudioServer.set_bus_volume_db(bus, db),
		AudioServer.get_bus_volume_db(bus), (DUCK_DB if on else MUSIC_DB) + _setting_db("Music"), 0.15 if on else 0.6)


func _find(base: String) -> String:
	for ext in ["ogg", "wav", "mp3"]:
		if ResourceLoader.exists("%s.%s" % [base, ext]):
			return "%s.%s" % [base, ext]
	return ""


func _looped(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	else:
		stream.set("loop", true)  # ogg and mp3
	return stream


func _load_takes(sound: String) -> Array:
	var takes: Array = []
	for file in FILES.get(sound, []):
		var path := _find("res://audio/sfx/" + file)
		if path != "":
			takes.append(load(path))
	if takes.is_empty():
		var path := _find("res://audio/" + sound)
		if path != "":
			takes.append(load(path))
		elif SOUNDS.has(sound):
			takes.append(_make(SOUNDS[sound]))
	if sound in LOOPED:
		takes = takes.map(_looped)
	return takes


func _make(r: Dictionary) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var loop: bool = r.get("loop", false)
	var n := int(float(r["len"]) * RATE)
	var blend := RATE if loop else 0  # loops: the last second fades into the first
	var out := PackedFloat32Array()
	out.resize(n + blend)
	var partials: Array = [1.0] + r.get("also", [])
	var cut: Array = r["cut"]
	var hz: Array = r["hz"]
	var noise: float = r["noise"]
	var tone: float = float(r["tone"]) / partials.size()
	var crackle: float = r.get("crackle", 0.0)
	var attack: float = r.get("attack", 0.0)
	var curve: float = r.get("curve", 0.0)
	var low := 0.0
	var low2 := 0.0
	var phase := 0.0
	var gate := 1.0
	for i in n + blend:
		var t := float(i) / n
		var k := 1.0 - exp(-TAU * lerpf(cut[0], cut[1], minf(t, 1.0)) / RATE)
		low += (rng.randf_range(-1.0, 1.0) - low) * k
		low2 += (low - low2) * k
		if crackle > 0.0 and i % 90 == 0:
			gate = 1.0 if rng.randf() > crackle else 0.12
		var s := low2 * noise * gate / sqrt(k)  # / sqrt(k): the low-pass takes volume away, give it back
		if tone > 0.0:
			phase += TAU * lerpf(hz[0], hz[1], minf(t, 1.0)) / RATE
			for p in partials:
				s += sin(phase * p) * tone
		if not loop:
			s *= (t / attack if t < attack else pow(1.0 - (t - attack) / (1.0 - attack), curve)) * minf((1.0 - t) * 40.0, 1.0)
		out[i] = s
	for i in blend:
		var k := float(i) / blend
		out[i] = out[i] * sqrt(k) + out[n + i] * sqrt(1.0 - k)

	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(out[i], -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav
