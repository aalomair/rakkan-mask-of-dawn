extends SceneTree
## Headless sanity check: boots main, starts Stage 1, exercises the boss flow briefly.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var ps: PackedScene = load("res://scenes/main.tscn")
	var m: Node = ps.instantiate()
	root.add_child(m)
	for i in 5:
		await process_frame
	m.call("_start_stage")
	for i in 20:
		await process_frame
	var st: Node = m.get("stage")
	var foam: Node = st.find_child("ShoreFoam", true, false)
	if foam != null:
		print("FOAM_OK instances=", foam.multimesh.instance_count)
	print("STAGE_OK mode=", m.get("mode"), " crates=", st.get("crates").size(), " enemies=", st.get("enemies").size(), " clouds=", st.get("_clouds").size(), " banners=", st.get("_banners").size(), " islands=", st.get("_islands").size(), " birds=", st.get("_birds").size())
	st.call("debug_activate_switch")
	for i in 8:
		await process_frame
	print("BOSS_AFTER_SWITCH ", st.call("boss_state"))
	var b = st.get("boss")
	if b != null:
		b.set("hit_cd", 0.0)
		b.call("take_hit", st.get("player"))
	print("BOSS_AFTER_HIT ", st.call("boss_state"))
	st.call("debug_defeat_boss")
	for i in 6:
		await process_frame
	print("BOSS_AFTER_DEFEAT ", st.call("boss_state"), " portal_open=", st.call("is_portal_open"))
	quit(0)
