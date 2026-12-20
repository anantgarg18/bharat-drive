extends SceneTree
# Offline fixed-step road traversal. The known pose lies on the mapped
# Delhi–Gurugram Expressway south of the Cyber City approach.
const START:=Vector2(-3993.25,763.6)
const DIRECTION:=Vector2(0.6435679,-0.7653890)
const ROAD:="Delhi-Gurugram Expressway"
const DT:=1.0/60.0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game=preload("res://atlas.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.loaded:
		await finish(game,"Offline expressway unavailable")
		return
	game.set_physics_process(false)
	game.quality=0
	game.apply_quality()
	var flags:=OS.get_cmdline_user_args()
	var live: bool="--live-traffic" in flags
	var capture: bool="--capture-500" in flags
	if capture:RenderingServer.render_loop_enabled=false
	game.traffic.set_density(12 if live else 0)
	game.traffic.reset_nearby()
	game.car.select_vehicle(0,3)
	game.car.set_driving_experience(true,500)
	game.car.teleport(START+DIRECTION*14.0,atan2(-DIRECTION.x,-DIRECTION.y))
	game.world.update_around(game.car.position,true)
	game.world.sample_stream_peak_ms=0.0
	var chunks_before: int=game.world.stream_count
	var prefetch_before: int=game.world.prefetch_count
	var peak_chunks:=0
	var speed:=0.0
	var guarded_frames:=0
	var fastest_distance:=0.0
	var total:=0.0
	var traffic_samples:=0
	for frame in range(1300):
		var before: Vector3=game.car.position
		game.car.drive(DT,true,false,false,false)
		game.world.update_around(game.car.position,false,game.car.velocity)
		if live:
			game.traffic.tick(DT)
			for npc in game.traffic.cars:
				if npc.visible:traffic_samples+=1
		await physics_frame
		var point:=Vector2(game.car.position.x,game.car.position.z)
		var travelled:=before.distance_to(game.car.position)
		total+=travelled
		if travelled/DT*3.6>speed:
			speed=travelled/DT*3.6
			fastest_distance=total
		if game.car.streaming_limited:guarded_frames+=1
		if frame%20==0 and not inside_corridor(game.atlas.tiles,point):
			await finish(game,"Vehicle left the mapped test carriageway")
			return
		if game.car.collision_events>0 or not game.world.chunks.has("%d,%d"%[floori(point.x/400.0),floori(point.y/400.0)]):
			await finish(game,"Expressway traversal collided or entered a missing chunk")
			return
		peak_chunks=maxi(peak_chunks,game.world.chunks.size())
		if total>=1450.0:break
	if live:print("EXPRESSWAY live traffic pose samples ",traffic_samples)
	print("EXPRESSWAY peak %.3f km/h at %.1f m | traversed %.1f m | peak resident %d | new chunks %d | prefetch %d | peak chunk %.3f ms | governed frames %d"%
		[speed,fastest_distance,total,peak_chunks,game.world.stream_count-chunks_before,
		game.world.prefetch_count-prefetch_before,game.world.sample_stream_peak_ms,guarded_frames])
	if speed<499.90 or total<1450.0 or peak_chunks>12 or (live and traffic_samples==0):
		await finish(game,"Expressway did not complete the test within its speed and chunk budget")
		return
	if capture:
		RenderingServer.render_loop_enabled=true
		if not await capture_speed(game,0,"atlas-featured-speed-chase.png") or not await capture_speed(game,1,"atlas-featured-speed-cockpit.png"):
			await finish(game,"Could not save the measured 500 km/h views")
			return
	await finish(game,"")

func capture_speed(game: Node,mode: int,filename: String) -> bool:
	game.camera_mode=mode
	game.car.set_cockpit(mode==1)
	game.update_camera(1.0)
	game.screen.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(filename)==OK

func inside_corridor(tiles: Dictionary, point: Vector2) -> bool:
	var x:=floori(point.x/400.0)
	var y:=floori(point.y/400.0)
	for col in range(x-1,x+2):
		for row in range(y-1,y+2):
			for road in tiles.get("%d,%d"%[col,row],{}).get("r",[]):
				if road[7]!=ROAD or int(road[14])!=0:continue
				var a:=Vector2(road[0],road[1])
				var b:=Vector2(road[2],road[3])
				if Geometry2D.get_closest_point_to_segment(point,a,b).distance_to(point)<float(road[4])*0.5:return true
	return false

func finish(game: Node,error: String) -> void:
	if is_instance_valid(game.car):game.car.stop_audio()
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	if not error.is_empty():push_error(error)
	quit(0 if error.is_empty() else 1)
