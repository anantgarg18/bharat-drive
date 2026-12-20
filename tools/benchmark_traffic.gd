extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
const Traffic = preload("res://scripts/atlas_traffic.gd")

class TestPlayer extends Node3D:
	var model:=0

func _initialize() -> void:
	call_deferred("run_benchmark")

func run_benchmark() -> void:
	var atlas=Atlas.new()
	if not atlas.load_map():
		push_error("Offline atlas required")
		quit(1)
		return
	var player:=TestPlayer.new()
	root.add_child(player)
	var hits: Array=atlas.search("Malviya Nagar Metro Station")
	var spawn: Dictionary=atlas.road_spawn(Vector2(hits[0][1],hits[0][2]),320.0,true)
	player.position=Vector3(spawn["position"].x,0.05,spawn["position"].y)
	for budget in [6,20]:
		var traffic=Traffic.new()
		traffic.atlas=atlas
		traffic.player=player
		root.add_child(traffic)
		traffic.active_budget=budget
		traffic.density=24
		traffic.detail_budget=0
		traffic.reset_nearby()
		for i in range(600):traffic.tick(1.0/60.0)
		var samples:=PackedFloat64Array()
		var total:=0.0
		for block in range(60):
			var start:=Time.get_ticks_usec()
			for i in range(200):traffic.tick(1.0/60.0)
			var elapsed:=float(Time.get_ticks_usec()-start)/200.0
			samples.append(elapsed)
			total+=elapsed
		samples.sort()
		print("TRAFFIC CPU budget=",budget," mean_us=",total/60.0," p95_block_us=",samples[56]," spawns=",traffic.populated," blocks=",traffic.avoidance_blocks)
		traffic.queue_free()
		await process_frame
	player.queue_free()
	await process_frame
	quit()
