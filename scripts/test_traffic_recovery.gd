extends SceneTree
const Atlas = preload("res://scripts/atlas_data.gd")
class TestPlayer extends Node3D:
	var model := 0
const Traffic = preload("res://scripts/atlas_traffic.gd")
func _initialize() -> void:
	call_deferred("run_test")
func run_test() -> void:
	if not Traffic.vertical_overlap(2.6,3.3,1.5,0.25) or Traffic.vertical_overlap(6.0,3.3,1.5,0.25):
		push_error("Traffic clearance missed a tall vehicle or confused separate decks")
		quit(1)
		return
	if Traffic.following_speed(8.0,9.0,7.8,0.7)!=0.0 or Traffic.following_speed(8.0,3.6,4.8,0.7)<1.39:
		push_error("Following clearance must account for long vehicles")
		quit(1)
		return
	if Traffic.following_speed(14.0,4.5,4.5,0.70,9.0)<9.5 or Traffic.following_speed(6.0,4.5,4.5,0.70,9.0)!=0.0:
		push_error("Following controller failed to match a moving leader while maintaining a stop gap")
		quit(1)
		return
	var atlas = Atlas.new()
	atlas.graph.add_point(0,Vector2(0,100))
	atlas.graph.add_point(1,Vector2(0,-100))
	atlas.graph.connect_points(0,1,false)
	var player := TestPlayer.new()
	root.add_child(player)
	var traffic = Traffic.new()
	traffic.atlas = atlas
	traffic.player = player
	root.add_child(traffic)
	traffic.density = 2
	traffic.active_budget = 2
	traffic.detail_budget = 0
	for distance in [30.0,220.0]:
		player.position=Vector3(0,0.05,-distance)
		for i in range(2):
			var record: Dictionary=traffic.records[i]
			record["a"]=0
			record["b"]=1
			record["progress"]=100.0+i*6.0
			record["offset"]=0.0
			record["speed"]=0.0
			record["target_speed"]=10.0 if i==0 else 0.0
			record["blocked_seconds"]=0.0
			traffic.cars[i].visible=true
			traffic.cars[i].collision_layer=4
			traffic.place(i)
		for frame in range(249):traffic.tick(0.1)
		if not traffic.cars[0].visible:
			push_error("Blocked traffic recycled before timeout")
			quit(1)
			return
		traffic.tick(0.2)
		if (distance<180.0) != traffic.cars[0].visible:
			push_error("Blocked recovery distance rule failed")
			quit(1)
			return
	if traffic.recycled_blocked!=1 or traffic.cars[0].collision_layer!=0:
		push_error("Recycled traffic left a collider")
		quit(1)
		return
	traffic.queue_free()
	player.queue_free()
	await process_frame
	print("PASS: distant blocked traffic recycles after timeout; nearby queues stay solid")
	quit(0)
