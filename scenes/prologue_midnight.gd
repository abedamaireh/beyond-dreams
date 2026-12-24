extends "res://scenes/prologue_bedroom.gd"
## CS-S03: same bedroom at midnight. The console turns itself on and asks. Ends in white light (main.gd).


func _init() -> void:
	midnight = true
	exit_fade = Color.WHITE  # saying YES ends the prologue in white light


func _on_talk_over(id: String) -> void:
	super(id)
	Fx.sfx("awaken", -4.0, 0.8)
	create_tween().tween_property(self, "screen_energy", 30.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	move_camera(Vector3(0, 1.5, -1.2), Vector3(0, 1.35, -2.8), 1.2)  # the screen takes them
