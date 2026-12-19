extends SceneTree

const Fixture=preload("res://scripts/test_v38_junction_flow.gd")
const Traffic=preload("res://scripts/atlas_traffic.gd")

func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.screen.hide()
	var ok:=true
	for pair in [[Fixture.SIGNAL,"signal"],[Fixture.MERGE,"merge"]]:
		ok=await junction(game,pair[0],pair[1]) and ok
	if not ok:push_error("Could not save junction gameplay screenshots")
	await game.close_game()

func junction(game: Node,layout: Array[Vector2],name: String) -> bool:
	var center:=layout[0]
	var traffic: Node=game.traffic
	game.car.teleport(center+Vector2(26,-26),0.0)
	game.car.shell.hide()
	game.world.update_around(game.car.position,true)
	traffic.reset_nearby()
	traffic.refresh_lanes()
	traffic.set_density(10)
	traffic.detail_budget=0
	traffic.signal_time=0.0
	var node: int=game.atlas.nearest_level_node(center,0.0)
	var exit: int=game.atlas.nearest_level_node(layout[3],0.0)
	for i in range(4):
		var slot:=Fixture.SLOTS[i]
		var point:=layout[i%2+1]
		var entry: int=game.atlas.nearest_level_node(point,0.0)
		var approach:=center-point
		var r: Dictionary=traffic.records[slot]
		r["a"]=entry
		r["b"]=node
		r["progress"]=approach.length()-16.0-9.5*floori(i/2.0)
		r["speed"]=5.0
		r["target_speed"]=8.0
		r["offset"]=traffic.lane_offset(point,center)
		r["plan_a"]=entry
		r["plan_b"]=node
		r["next"]=exit
		r["edge_length"]=approach.length()
		r["corner_speed"]=Traffic.turn_speed(approach,layout[3]-center,r["size"].z)
		r["incarnation"]=int(r.get("incarnation",0))+1
		r["blocked_seconds"]=0.0
		traffic.cars[slot].visible=true
		traffic.cars[slot].collision_layer=4
		traffic.place(slot)
	game.weather=3
	game.cycle_weather()
	var position3d:=Vector3(center.x,0.0,center.y)
	game.camera.position=position3d+Vector3(20,18,17)
	game.camera.look_at(position3d+Vector3(0,0,1.5))
	var success:=true
	for phase in ["yield","clear"]:
		for frame in range(80):
			traffic.respawn_timer=0.0
			traffic.tick(1.0/30.0)
		await process_frame
		await RenderingServer.frame_post_draw
		var output:=OS.get_environment("BHARAT_CAPTURE_DIR")
		if output.is_empty():output=ProjectSettings.globalize_path("res://")
		success=root.get_texture().get_image().save_png(output.path_join("atlas-v38-%s-%s.png"%[name,phase]))==OK and success
	return success
